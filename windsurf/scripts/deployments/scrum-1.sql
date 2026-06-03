BEGIN;

-- Determine the latest CUSTOMER_ID and generate a new one (latest + 1)
SET latest_customer_id = (SELECT COALESCE(MAX(CUSTOMER_ID), 0) FROM "WINDSURF"."PUBLIC"."CUSTOMERS");
SET new_customer_id = (SELECT $latest_customer_id + 1);

-- Insert the new customer record
INSERT INTO "WINDSURF"."PUBLIC"."CUSTOMERS" (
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
  IS_ACTIVE,
  CREATED_AT
)
VALUES (
  $new_customer_id,
  'Ketan',
  'Patel',
  'Male',
  '1993-02-12'::DATE,
  'ketan.patel@gmail.com',
  '9982830293',
  'Vadodara',
  'Gujarat',
  'India',
  '390018',
  'PREMIUM',
  '2025-01-01'::DATE,
  TRUE,
  CURRENT_TIMESTAMP()
);

COMMIT;