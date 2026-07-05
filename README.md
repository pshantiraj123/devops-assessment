# Hotel Bookings — Terraform + Database Reliability

Repo structure:

```
infra/
  modules/{network,ecs,rds}   # reusable Terraform building blocks
  envs/{dev,prod}             # per-environment sizing, backend, tfvars
db/
  init/                       # what Postgres actually runs on first boot (001, 002, 003 in order)
  migrations/                 # source-of-truth copies of the schema/index SQL
  seed/                       # source-of-truth copy of the seed SQL
scripts/
  backup.sh / restore.sh
docker-compose.yml
.github/workflows/terraform.yml
```

## Part 1–3: Terraform

Architecture: `Internet → ALB (public subnets) → ECS/Fargate (private subnets) → RDS (private subnets, no public access)`.

- `modules/network` — VPC, 2 public + 2 private subnets across 2 AZs, IGW, NAT (single shared NAT in dev, one NAT per AZ in prod).
- `modules/ecs` — ALB + its security group (80/443 open to internet), ECS security group (only accepts traffic from the ALB's security group), Fargate cluster/task/service.
- `modules/rds` — RDS security group (only accepts traffic from the ECS security group — no CIDR-based access at all, so RDS is unreachable from the internet or from anything except the app tasks), DB subnet group in private subnets, `aws_db_instance`.

**dev vs prod**, each with its own `variables.tf`, `.tfvars`, and `backend.tf`:

| | dev | prod |
|---|---|---|
| instance class | `db.t4g.micro` | `db.r6g.large` |
| backup retention | 1 day | 14 days |
| deletion protection | `false` | `true` |
| multi-AZ | `false` | `true` |
| NAT gateways | 1 shared | 1 per AZ |

### Run it (validate only — no AWS account needed)

```bash
cd infra/envs/dev        # or infra/envs/prod
terraform fmt -check -recursive ../../..
terraform init -backend=false
terraform validate
terraform plan -refresh=false -var-file=dev.tfvars     # or prod.tfvars in the prod dir
```

The provider block sets `skip_credentials_validation`, `skip_requesting_account_id`, and
`skip_region_validation` to `true` specifically so `plan` succeeds without real AWS
credentials, since actual deployment isn't required. **Remove those three lines before
running a real `apply`.** State is local (`dev.tfstate` / `prod.tfstate`) for the same
reason — a real team setup would swap the `backend "local"` block for the commented-out
`backend "s3"` block in each `backend.tf`.

To actually deploy for real: delete the `skip_*` lines, configure AWS credentials, point
`backend.tf` at a real S3 bucket + DynamoDB lock table, set a real `db_password` via
`export TF_VAR_db_password="..."` (never commit it), then `terraform apply`.

### CI (`.github/workflows/terraform.yml`, optional Part 3)

On every PR touching `infra/**`, runs `fmt`, `init -backend=false`, `validate`, and `plan`
for both `dev` and `prod`, then posts the plan as a PR comment (collapsed `<details>`
block) and also uploads it as a workflow artifact.

## Part 4–5: Local database + query optimization

```bash
docker compose up -d
```

This starts Postgres 15 and, on first boot only, runs everything in `db/init/` in order:
1. `001_create_tables.sql` — creates `hotel_bookings` and `booking_events`
2. `002_indexes.sql` — adds the optimizing index (see below)
3. `003_seed.sql` — inserts 200 bookings across 5 cities / 6 orgs / 4 statuses, plus
   lifecycle events for ~40% of bookings

(Note: Postgres's docker image only auto-runs files directly in
`/docker-entrypoint-initdb.d`, not subfolders — that's why `db/init` is flat while
`db/migrations` and `db/seed` keep organized copies of the same files for readability.)

### The query and its index

```sql
SELECT org_id, status, COUNT(*), SUM(amount)
FROM hotel_bookings
WHERE city = 'delhi'
  AND created_at >= NOW() - INTERVAL '30 days'
GROUP BY org_id, status;
```

```sql
CREATE INDEX idx_hotel_bookings_city_created_at
    ON hotel_bookings (city, created_at)
    INCLUDE (org_id, status, amount);
```

- `city` leads the index because it's an equality filter; `created_at` comes second
  because it's a range filter (standard "equality columns before range columns" rule
  for B-tree column order).
- `org_id`, `status`, `amount` are only ever read, never filtered or sorted on, so they're
  carried as `INCLUDE` columns rather than index key columns. That keeps the index
  smaller than putting them in the key, while still letting Postgres answer the whole
  query straight from the index (an index-only scan) without touching the table itself,
  as long as the table's visibility map is current (i.e., it's been vacuumed).

Verify the plan is actually using it:

```bash
docker exec -it hotelbookings-db psql -U app_admin -d appdb -c \
  "EXPLAIN ANALYZE SELECT org_id, status, COUNT(*), SUM(amount) FROM hotel_bookings WHERE city = 'delhi' AND created_at >= NOW() - INTERVAL '30 days' GROUP BY org_id, status;"
```

You should see `Index Only Scan using idx_hotel_bookings_city_created_at` in the plan.

## Part 6: Backup & restore

```bash
./scripts/backup.sh
```
Dumps the running `appdb` database in Postgres custom format to
`backups/appdb_<timestamp>.dump`.

```bash
./scripts/restore.sh                              # restores the latest backup
./scripts/restore.sh backups/appdb_20260705_1200.dump   # or a specific one
```
Restores into a brand-new database, `appdb_restore_test`, on the same running container
(original data is never touched). Verify it worked:

```bash
docker exec -it hotelbookings-db psql -U app_admin -d appdb_restore_test -c "SELECT COUNT(*) FROM hotel_bookings;"
docker exec -it hotelbookings-db psql -U app_admin -d appdb_restore_test -c "SELECT COUNT(*) FROM booking_events;"
```
Row counts should match the source database (200 bookings; event count varies since it's
randomly generated per seed run).

## Full local verification, start to finish

```bash
# Terraform (both envs)
cd infra/envs/dev  && terraform fmt -check -recursive ../../.. && terraform init -backend=false && terraform validate && terraform plan -refresh=false -var-file=dev.tfvars
cd ../prod          && terraform init -backend=false && terraform validate && terraform plan -refresh=false -var-file=prod.tfvars
cd ../../..

# Database
docker compose up -d
sleep 5
docker exec -it hotelbookings-db psql -U app_admin -d appdb -c "SELECT COUNT(*) FROM hotel_bookings;"

# Backup / restore
./scripts/backup.sh
./scripts/restore.sh
```
