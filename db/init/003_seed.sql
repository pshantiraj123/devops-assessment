-- 003_seed.sql
-- Generates 200 hotel_bookings across 5 cities, 6 orgs, 4 statuses,
-- with created_at spread over the last 60 days, plus events for ~40% of bookings.

DO $$
DECLARE
    v_cities   TEXT[] := ARRAY['delhi', 'mumbai', 'bengaluru', 'chennai', 'hyderabad'];
    v_orgs     UUID[] := ARRAY[
        gen_random_uuid(), gen_random_uuid(), gen_random_uuid(),
        gen_random_uuid(), gen_random_uuid(), gen_random_uuid()
    ];
    v_statuses TEXT[] := ARRAY['confirmed', 'cancelled', 'completed', 'pending'];
    v_events   TEXT[] := ARRAY['created', 'payment_received', 'checked_in', 'checked_out', 'cancelled'];
    v_booking_id UUID;
    v_created  TIMESTAMP;
    i INT;
BEGIN
    FOR i IN 1..200 LOOP
        v_booking_id := gen_random_uuid();
        v_created    := now() - (random() * interval '60 days');

        INSERT INTO hotel_bookings (
            id, org_id, hotel_id, city, checkin_date, checkout_date, amount, status, created_at
        ) VALUES (
            v_booking_id,
            v_orgs[1 + floor(random() * array_length(v_orgs, 1))::int],
            'HTL-' || lpad((1 + floor(random() * 50))::text, 4, '0'),
            v_cities[1 + floor(random() * array_length(v_cities, 1))::int],
            (v_created + interval '1 day')::date,
            (v_created + interval '3 days')::date,
            round((random() * 45000 + 1500)::numeric, 2),
            v_statuses[1 + floor(random() * array_length(v_statuses, 1))::int],
            v_created
        );

        -- ~40% of bookings get 1-3 lifecycle events
        IF random() < 0.4 THEN
            INSERT INTO booking_events (booking_id, event_type, payload, created_at)
            SELECT
                v_booking_id,
                v_events[1 + floor(random() * array_length(v_events, 1))::int],
                jsonb_build_object('note', 'auto-generated seed event', 'seq', gs),
                v_created + (gs || ' hours')::interval
            FROM generate_series(1, 1 + floor(random() * 3)::int) AS gs;
        END IF;
    END LOOP;
END $$;
