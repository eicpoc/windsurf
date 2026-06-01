-- JIRA: Add new customer detail
-- Inserts a new customer with latest CUSTOMER_ID + 1
BEGIN;

WITH max_id AS (
  SELECT COALESCE(MAX(CUSTOMER_ID), 0) AS max_id
  FROM CUSTOMER_DETAILS
)
INSERT INTO CUSTOMER_DETAILS (
  CUSTOMER_ID,
  FIRST_NAME,
  LAST_NAME,
  GENDER,
  DATE_OF_BIRTH,
  EMAIL,
  PHONE,
  CITY,
  STATE,
  COUNTRY,
  PINCODE,
  CUSTOMER_SEGMENT,
  REGISTERED_DATE,
  IS_ACTIVE
)
SELECT
  max_id + 1,
  'Ketan',
  'Patel',
  'Male',
  TO_DATE('1993-02-12'),
  'ketan.patel@gmail.com',
  '9982830293',
  'Vadodara',
  'Gujarat',
  'India',
  '390018',
  'PREMIUM',
  TO_DATE('2025-01-01'),
  TRUE
FROM max_id;

COMMIT;