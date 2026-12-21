-- ============================================================
-- Wattlebird Home & Garden | Topic 9: ALTER TABLE
-- Add, drop and rename columns, change data types, constraints
-- ============================================================
-- Q25. Update the workshop_bookings table for the new booking form.
-- Why: the form now asks for the instructor, needs longer workshop
-- names, and shows the price as a total.
USE wattlebird_analytics;

ALTER TABLE workshop_bookings
ADD COLUMN instructor_name VARCHAR(50) AFTER workshop_date, 
ADD COLUMN notes VARCHAR(100),
MODIFY COLUMN workshop_name VARCHAR(100) NOT NULL;


SELECT * FROM workshop_bookings;

ALTER TABLE workshop_bookings
RENAME COLUMN price TO total_price;

ALTER TABLE workshop_bookings
DROP COLUMN notes;

-- Q26. Change the rules on the workshop_bookings table.
-- Why: stores now take groups of up to 8, prices can never be negative,
-- and a customer must not book the same workshop twice.

-- 1. Drop the old seats rule
ALTER TABLE workshop_bookings
    DROP CHECK chk_seats;

-- 2. Add it back, now allowing 1 to 8 seats
ALTER TABLE workshop_bookings
    ADD CONSTRAINT chk_seats CHECK (seats BETWEEN 1 AND 8);

-- 3. The total price can never be negative
ALTER TABLE workshop_bookings
    ADD CONSTRAINT chk_total_price CHECK (total_price >= 0);

-- 4. One customer cannot book the same workshop on the same date twice
ALTER TABLE workshop_bookings
    ADD CONSTRAINT uq_customer_workshop UNIQUE (customer_id, workshop_name, workshop_date);

-- 5. New bookings get this instructor until one is assigned
ALTER TABLE workshop_bookings
    ALTER COLUMN instructor_name SET DEFAULT 'To be confirmed';

-- 6. Drop the store foreign key, then add it back
ALTER TABLE workshop_bookings
    DROP FOREIGN KEY fk_bookings_store;

ALTER TABLE workshop_bookings
    ADD CONSTRAINT fk_bookings_store FOREIGN KEY (store_id) REFERENCES stores (store_id);

-- Check: list every rule on the table
SELECT constraint_name, constraint_type
FROM information_schema.table_constraints
WHERE table_schema = 'wattlebird_analytics'
  AND table_name = 'workshop_bookings'
ORDER BY constraint_type, constraint_name;

-- Result: the table has 7 named constraints, including two new CHECK
-- rules and a UNIQUE rule across three columns.
-- Why it matters: rules can change as the business changes, without
-- rebuilding the table or losing bookings.
