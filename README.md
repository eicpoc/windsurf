# 🏪 Retail Data Warehouse — Snowflake SQL Project

> A structured Snowflake data warehouse for a retail business, covering master data, transactional operations, customer ingestion pipelines, and analytics views.

---

## 📁 Repository Structure

```
├── Master Tables
│   ├── create_tbl_master_customers_base.sql
│   ├── create_tbl_master_customers_stg.sql
│   ├── create_tbl_master_products.sql
│   ├── create_tbl_master_product_categories.sql
│   ├── create_tbl_master_stores.sql
│   └── create_tbl_master_suppliers.sql
│
├── Transactional Tables
│   ├── create_tbl_transactional_orders.sql
│   ├── create_tbl_transactional_order_items.sql
│   ├── create_tbl_transactional_payments.sql
│   └── create_tbl_transactional_inventory.sql
│
├── Data Ingestion Pipeline
│   ├── insert_into_tbl_master_customers_stg.sql
│   └── merge_tbl_master_customers.sql
│
└── Analytics Layer
    └── create_view_analytics_customer_order_summary.sql
```

---

## 🗂️ Database Schemas

The project uses three logical schemas within Snowflake:

| Schema | Purpose |
|---|---|
| `MASTER` | Reference / dimension data (customers, products, stores, suppliers) |
| `TRANSACTIONAL` | Event-driven operational data (orders, payments, inventory) |
| `ANALYTICS` | Reporting views built on top of MASTER and TRANSACTIONAL |

---

## 📋 Tables & Views Inventory

### MASTER Schema

#### `MASTER.CUSTOMERS_BASE`
Persistent, deduplicated customer records. Serves as the **target** in the SCD/merge pipeline.

| Column | Type | Notes |
|---|---|---|
| CUSTOMER_ID | NUMBER | Primary key |
| FIRST_NAME | STRING | |
| LAST_NAME | STRING | |
| GENDER | STRING | |
| DATE_OF_BIRTH | DATE | |
| EMAIL | STRING | |
| PHONE | STRING | |
| CITY | STRING | |
| STATE | STRING | |
| COUNTRY | STRING | |
| PINCODE | STRING | |
| CUSTOMER_SEGMENT | STRING | e.g. Premium, Standard |
| REGISTERED_DATE | DATE | |
| IS_ACTIVE | BOOLEAN | Soft-delete flag |

#### `MASTER.CUSTOMERS` *(Staging)*
Temporary staging table loaded from S3 before merging into `CUSTOMERS_BASE`. Identical schema to `CUSTOMERS_BASE`.

> ⚠️ **Note:** The file `create_tbl_master_customers_stg.sql` creates a table named `MASTER.CUSTOMERS` (not `MASTER.CUSTOMERS_STG`). The ingestion script (`insert_into_tbl_master_customers_stg.sql`) references `MASTER.CUSTOMERS_STG` — this is a naming inconsistency to resolve (see [Known Issues](#-known-issues--todos)).

#### `MASTER.PRODUCTS`
Product catalog with pricing, stock, and supplier references.

| Column | Type | Notes |
|---|---|---|
| PRODUCT_ID | NUMBER | Primary key |
| PRODUCT_NAME | STRING | |
| CATEGORY_ID | NUMBER | FK → MASTER.PRODUCT_CATEGORIES |
| SUPPLIER_ID | NUMBER | FK → MASTER.SUPPLIERS |
| BRAND | STRING | |
| UNIT_PRICE | NUMBER(10,2) | Selling price |
| COST_PRICE | NUMBER(10,2) | Purchase/landed cost |
| STOCK_QUANTITY | NUMBER | Current stock |
| SKU | STRING | Unique product code |
| PRODUCT_STATUS | STRING | e.g. Active, Discontinued |
| CREATED_AT | TIMESTAMP | |

#### `MASTER.PRODUCT_CATEGORIES`
Lookup table for product categories.

| Column | Type |
|---|---|
| CATEGORY_ID | NUMBER |
| CATEGORY_NAME | STRING |
| CATEGORY_DESCRIPTION | STRING |

#### `MASTER.STORES`
Physical retail store locations.

| Column | Type |
|---|---|
| STORE_ID | NUMBER |
| STORE_NAME | STRING |
| CITY | STRING |
| STATE | STRING |
| COUNTRY | STRING |
| OPEN_DATE | DATE |

#### `MASTER.SUPPLIERS`
Supplier/vendor contact information.

| Column | Type |
|---|---|
| SUPPLIER_ID | NUMBER |
| SUPPLIER_NAME | STRING |
| CONTACT_PERSON | STRING |
| EMAIL | STRING |
| PHONE | STRING |
| CITY | STRING |
| COUNTRY | STRING |

---

### TRANSACTIONAL Schema

#### `TRANSACTIONAL.ORDERS`
Order header — one row per customer order.

| Column | Type | Notes |
|---|---|---|
| ORDER_ID | NUMBER | Primary key |
| CUSTOMER_ID | NUMBER | FK → MASTER.CUSTOMERS_BASE |
| STORE_ID | NUMBER | FK → MASTER.STORES |
| ORDER_DATE | TIMESTAMP | |
| ORDER_STATUS | STRING | e.g. Pending, Shipped, Delivered |
| PAYMENT_STATUS | STRING | e.g. Paid, Unpaid |
| SHIPPING_ADDRESS | STRING | |
| TOTAL_AMOUNT | NUMBER(10,2) | Pre-discount, pre-tax |
| DISCOUNT_AMOUNT | NUMBER(10,2) | |
| TAX_AMOUNT | NUMBER(10,2) | |
| FINAL_AMOUNT | NUMBER(10,2) | `TOTAL - DISCOUNT + TAX` |

#### `TRANSACTIONAL.ORDER_ITEMS`
Order line items — one row per product per order.

| Column | Type | Notes |
|---|---|---|
| ORDER_ITEM_ID | NUMBER | Primary key |
| ORDER_ID | NUMBER | FK → TRANSACTIONAL.ORDERS |
| PRODUCT_ID | NUMBER | FK → MASTER.PRODUCTS |
| QUANTITY | NUMBER | |
| UNIT_PRICE | NUMBER(10,2) | Price at time of order |
| TOTAL_PRICE | NUMBER(10,2) | `QUANTITY × UNIT_PRICE` |

#### `TRANSACTIONAL.PAYMENTS`
Payment records linked to orders.

| Column | Type | Notes |
|---|---|---|
| PAYMENT_ID | NUMBER | Primary key |
|ORDER_ID | NUMBER | FK → TRANSACTIONAL.ORDERS |
| PAYMENT_METHOD | STRING | e.g. Card, UPI, COD |
| PAYMENT_DATE | TIMESTAMP | |
| PAYMENT_AMOUNT | NUMBER(10,2) | |
| PAYMENT_STATUS | STRING | e.g. Success, Failed |
| TRANSACTION_REFERENCE | STRING | Gateway reference ID |

#### `TRANSACTIONAL.INVENTORY`
Store-level stock snapshot per product.

| Column | Type | Notes |
|---|---|---|
| INVENTORY_ID | NUMBER | Primary key |
| PRODUCT_ID | NUMBER | FK → MASTER.PRODUCTS |
| STORE_ID | NUMBER | FK → MASTER.STORES |
| AVAILABLE_QUANTITY | NUMBER | Ready to sell |
| RESERVED_QUANTITY | NUMBER | Held for pending orders |
| LAST_UPDATED | TIMESTAMP | |

---

### ANALYTICS Schema

#### `ANALYTICS.CUSTOMER_ORDER_SUMMARY` *(View)*
Aggregated customer purchase behaviour — used for reporting and CRM.

| Column | Description |
|---|---|
| CUSTOMER_ID | Customer identifier |
| FIRST_NAME | |
| LAST_NAME | |
| TOTAL_ORDERS | Count of all orders (including zero-order customers via LEFT JOIN) |
| TOTAL_SPEND | Sum of FINAL_AMOUNT across all orders |
| AVG_ORDER_VALUE | Average FINAL_AMOUNT per order |

> Built on: `MASTER.CUSTOMERS` LEFT JOIN `TRANSACTIONAL.ORDERS`

---

## 🔄 Data Lineage

```
S3 Bucket (customers/*.csv)
        │
        ▼  [COPY INTO — Snowflake Stage]
MASTER.CUSTOMERS_STG          ← Staging table (truncate-and-load each run)
        │
        ▼  [MERGE INTO — upsert logic]
MASTER.CUSTOMERS_BASE         ← Golden customer record (INSERT new / UPDATE existing)
        │
        ▼  [LEFT JOIN in view]
ANALYTICS.CUSTOMER_ORDER_SUMMARY  ◄── TRANSACTIONAL.ORDERS
```

```
MASTER.PRODUCT_CATEGORIES ──┐
MASTER.SUPPLIERS ───────────┼──► MASTER.PRODUCTS
                             │
MASTER.PRODUCTS ────────────┼──► TRANSACTIONAL.ORDER_ITEMS
TRANSACTIONAL.ORDERS ───────┘

MASTER.STORES ──────────────────► TRANSACTIONAL.INVENTORY
MASTER.STORES ──────────────────► TRANSACTIONAL.ORDERS
```

---

## 🚰 Customer Ingestion Pipeline

The customer data pipeline runs in two steps:

### Step 1 — Load Staging (`insert_into_tbl_master_customers_stg.sql`)
```sql
DELETE TABLE MASTER.CUSTOMERS_STG;          -- truncate staging

COPY INTO MASTER.CUSTOMERS_STG
FROM @my_s3_stage/customers/
FILE_FORMAT = (TYPE = 'CSV' SKIP_HEADER = 1 FIELD_OPTIONALLY_ENCLOSED_BY = '"')
ON_ERROR = 'CONTINUE';
```
- Source: S3 stage `@my_s3_stage/customers/`
- Format: CSV with header row, quote-enclosed fields
- Errors: skipped (non-blocking), allowing partial loads

### Step 2 — Merge into Base (`merge_tbl_master_customers.sql`)
```sql
MERGE INTO MASTER.CUSTOMERS_BASE AS tgt
USING MASTER.CUSTOMERS_STG AS src
   ON tgt.CUSTOMER_ID = src.CUSTOMER_ID
WHEN MATCHED     → UPDATE all columns
WHEN NOT MATCHED → INSERT new customer
```
- Match key: `CUSTOMER_ID`
- On match: full row update (all 13 columns)
- On no match: full row insert
- Effectively implements **Type 1 SCD** (overwrite history)

---

## 🔗 Entity Relationship Overview

```
MASTER.SUPPLIERS ──────────────── MASTER.PRODUCTS
MASTER.PRODUCT_CATEGORIES ─────── MASTER.PRODUCTS
                                        │
                                        ▼
                              TRANSACTIONAL.ORDER_ITEMS
                                        │
MASTER.CUSTOMERS_BASE ─────────── TRANSACTIONAL.ORDERS ──── TRANSACTIONAL.PAYMENTS
                                        │
MASTER.STORES ─────────────────── TRANSACTIONAL.ORDERS
MASTER.STORES ─────────────────── TRANSACTIONAL.INVENTORY
MASTER.PRODUCTS ───────────────── TRANSACTIONAL.INVENTORY
```

---

## ⚠️ Known Issues & TODOs

| # | Issue | File | Recommendation |
|---|---|---|---|
| 1 | Staging table name mismatch | `create_tbl_master_customers_stg.sql` creates `MASTER.CUSTOMERS`; ingestion script refers to `MASTER.CUSTOMERS_STG` | Rename table in DDL to `MASTER.CUSTOMERS_STG` |
| 2 | `DELETE TABLE` is invalid Snowflake syntax | `insert_into_tbl_master_customers_stg.sql` | Replace with `TRUNCATE TABLE MASTER.CUSTOMERS_STG` |
| 3 | No primary key constraints | All tables | Add `PRIMARY KEY` constraints for data integrity |
| 4 | No foreign key constraints | All tables | Add `FOREIGN KEY` references where applicable |
| 5 | `ANALYTICS.CUSTOMER_ORDER_SUMMARY` joins `MASTER.CUSTOMERS`, not `MASTER.CUSTOMERS_BASE` | View DDL | Align view to join the correct base/staging table |
| 6 | No `CREATED_AT` / `UPDATED_AT` audit columns | Most tables | Add audit timestamps for traceability |

---

## 🚀 Deployment Order

Run scripts in this order to avoid dependency failures:

```
1.  create_tbl_master_product_categories.sql
2.  create_tbl_master_suppliers.sql
3.  create_tbl_master_stores.sql
4.  create_tbl_master_products.sql
5.  create_tbl_master_customers_base.sql
6.  create_tbl_master_customers_stg.sql       ← fix table name first (see Known Issues)
7.  create_tbl_transactional_orders.sql
8.  create_tbl_transactional_order_items.sql
9.  create_tbl_transactional_payments.sql
10. create_tbl_transactional_inventory.sql
11. create_view_analytics_customer_order_summary.sql
```

**Pipeline (run on schedule):**
```
12. insert_into_tbl_master_customers_stg.sql  ← load from S3
13. merge_tbl_master_customers.sql            ← upsert into base
```

---

## 🛠️ Tech Stack

- **Warehouse:** Snowflake
- **Source format:** CSV via S3 external stage
- **Ingestion pattern:** Truncate-and-load staging → MERGE into base (Type 1 SCD)
- **Analytics layer:** SQL views
- **IDE:** Windsurf

---

## 📌 Conventions

- All object names are **UPPER_CASE**
- Schema prefixes are always explicit (e.g. `MASTER.`, `TRANSACTIONAL.`, `ANALYTICS.`)
- All DDL uses `CREATE OR REPLACE` for idempotent deployments
- Monetary columns use `NUMBER(10,2)` precision
- Timestamps use Snowflake `TIMESTAMP` (defaults to `TIMESTAMP_NTZ`)
