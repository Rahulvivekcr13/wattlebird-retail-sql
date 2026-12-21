-- Q23. Create a table for customers who book gardening workshops.
-- Why: stores take bookings on paper, so seats get double-booked.

CREATE TABLE workshop_bookings (
    booking_id    INT          AUTO_INCREMENT PRIMARY KEY,
    booking_code  VARCHAR(10)  NOT NULL UNIQUE,
    store_id      INT          NOT NULL,
    customer_id   INT          NOT NULL,
    workshop_name VARCHAR(60)  NOT NULL,
    workshop_date DATE         NOT NULL,
    seats         INT          NOT NULL DEFAULT 1 CHECK (seats BETWEEN 1 AND 6),
    price         DECIMAL(8,2) NOT NULL,
    CONSTRAINT fk_bookings_store    FOREIGN KEY (store_id)    REFERENCES stores (store_id),
    CONSTRAINT fk_bookings_customer FOREIGN KEY (customer_id) REFERENCES customers (customer_id)
);

SELECT * FROM workshop_bookings;

INSERT INTO workshop_bookings
    (booking_code, store_id, customer_id, workshop_name, workshop_date, seats, price)
VALUES
    ('WS-0001', 1, 93,   'Grow Your Own Herbs',      '2026-08-08', 2, 30.00),
    ('WS-0002', 1, 861,  'Grow Your Own Herbs',      '2026-08-08', 1, 15.00),
    ('WS-0003', 2, 1580, 'Pruning Roses for Winter', '2026-07-18', 3, 60.00);

INSERT INTO workshop_bookings
    (booking_code, store_id, customer_id, workshop_name, workshop_date, price)
VALUES
    ('WS-0004', 5, 93, 'Native Garden Basics', '2026-09-05', 20.00);


