-- ============================================================
-- Wattlebird Home & Garden | Topic 8: Creating tables
-- Data types, constraints, INSERT, TRUNCATE, DROP
-- ============================================================
USE wattlebird_analytics;


-- Q23. Create a table for customers who book gardening workshops.
-- Why: stores take bookings on paper, so seats get double-booked.

DROP TABLE IF EXISTS workshop_bookings;

CREATE TABLE workshop_bookings (
    booking_id    INT           AUTO_INCREMENT,
    booking_code  VARCHAR(10)   NOT NULL,
    store_id      INT           NOT NULL,
    customer_id   INT           NOT NULL,
    workshop_name VARCHAR(60)   NOT NULL,
    workshop_date DATE          NOT NULL,
    seats         INT           NOT NULL DEFAULT 1,
    price         DECIMAL(8,2)  NOT NULL,
    CONSTRAINT pk_workshop_bookings PRIMARY KEY (booking_id),
    CONSTRAINT uq_booking_code      UNIQUE (booking_code),
    CONSTRAINT fk_bookings_store    FOREIGN KEY (store_id)    REFERENCES stores (store_id),
    CONSTRAINT fk_bookings_customer FOREIGN KEY (customer_id) REFERENCES customers (customer_id),
    CONSTRAINT chk_seats            CHECK (seats BETWEEN 1 AND 6)
);

DESCRIBE workshop_bookings;

-- Note: MySQL 8.0 silently ignores a FOREIGN KEY written next to the
-- column (store_id INT REFERENCES stores ...). It must be written as
-- its own CONSTRAINT line, as above. Naming every constraint also makes
-- them easy to drop or change later (Topic 9).
-- Result: the table only accepts bookings for a real store and a real
-- customer, with 1 to 6 seats and a booking code that is never repeated.
-- Why it matters: the database stops bad data at the door, so nobody
-- has to clean it up later.


-- Q24. Add the first workshop bookings, then test that the table
-- blocks bad data.
-- Why: before staff use the table, we need proof that each rule works.

INSERT INTO workshop_bookings
    (booking_code, store_id, customer_id, workshop_name, workshop_date, seats, price)
VALUES
    ('WS-0001', 1, 93,   'Grow Your Own Herbs',      '2026-08-08', 2, 30.00),
    ('WS-0002', 1, 861,  'Grow Your Own Herbs',      '2026-08-08', 1, 15.00),
    ('WS-0003', 2, 1580, 'Pruning Roses for Winter', '2026-07-18', 3, 60.00);

-- seats is left out, so DEFAULT fills in 1
INSERT INTO workshop_bookings
    (booking_code, store_id, customer_id, workshop_name, workshop_date, price)
VALUES
    ('WS-0004', 5, 93, 'Native Garden Basics', '2026-09-05', 20.00);

SELECT * FROM workshop_bookings;

-- Each of these is blocked by a rule. They are commented out so the
-- file runs in one go; run one on its own to see its error.
-- UNIQUE:      ('WS-0001', 1, 861, ...)          Duplicate entry 'WS-0001'
-- FOREIGN KEY: store_id 99                        a foreign key constraint fails
-- CHECK:       seats 9                            Check constraint 'chk_seats' is violated
-- NOT NULL:    workshop_name NULL                 Column 'workshop_name' cannot be null
--
-- INSERT INTO workshop_bookings
--     (booking_code, store_id, customer_id, workshop_name, workshop_date, seats, price)
-- VALUES ('WS-0006', 1, 861, 'Grow Your Own Herbs', '2026-08-08', 9, 135.00);

-- Result: 4 bookings went in, and repeated codes, unknown stores, more
-- than 6 seats and missing workshop names are all blocked.
-- Why it matters: mistakes are stopped by the database, not found later
-- by a person.


-- ------------------------------------------------------------
-- TRUNCATE vs DROP, on a throwaway test table
-- ------------------------------------------------------------
DROP TABLE IF EXISTS workshop_test;

CREATE TABLE workshop_test (
    id   INT AUTO_INCREMENT PRIMARY KEY,
    note VARCHAR(20)
);
INSERT INTO workshop_test (note) VALUES ('a'), ('b'), ('c');

-- TRUNCATE empties the table and keeps its structure.
-- It also resets the numbering, so the next row gets id 1 again.
TRUNCATE TABLE workshop_test;
INSERT INTO workshop_test (note) VALUES ('d');
SELECT * FROM workshop_test;

-- DROP removes the whole table, structure and all
DROP TABLE workshop_test;
