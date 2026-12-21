# Wattlebird Home & Garden: Retail Sales Analysis in MySQL

SQL analysis of three financial years (July 2023 to June 2026) for a fictional Australian home and garden retailer with 18 stores, an online shop and click and collect. The database has 12 linked tables and about 18,000 orders.

> All data is synthetic. Wattlebird is not a real company, and every name, email, phone number and sale was generated for this project.

## Key findings

| # | Question | Finding | Recommendation |
|---|---|---|---|
| 1 | Is the business growing profitably? | Sales grew **26% in two years** to $1.16M (ex GST), but gross margin slipped from **40.2% to 38.7%**, so profit grew more slowly each year. | Find what is eating margin (see 2 and 4). |
| 2 | Do the big sales events make money? | The **Boxing Day sale doubles daily sales but makes less profit per day than a normal day** ($1,053 vs $1,113), because 30% off cuts the margin to 19%. Black Friday and EOFY make 66% and 19% more profit per day. | Trial Boxing Day at 20% off, like EOFY. |
| 3 | Which stores are falling behind? | **Geelong shrank 26%** in two years while the company grew 26.5% (19.9% like for like). Its in-store orders fell 41%. | Visit Geelong to find the cause before spending on marketing. |
| 4 | Which suppliers cause the most returns? | **Redgum Outdoor Imports** sells about 2% of item lines but caused **36% of all refunds** ($78K). 65% of its returns are "Faulty", against about 25% for other suppliers. | Raise a quality claim, and move best sellers to Banksia Bay if it does not improve. |
| 5 | Who are our most valuable customers? | A Gold member spends **3.2 times** a non-member. But **62 Gold customers (23.5%) have not ordered in 2026**, and 29.5% of accounts have never ordered. | Win-back call list for lapsed Gold and Silver customers. |
| 6 | How is the shift to online changing things? | Online and click and collect grew from **27% to 43% of sales**. Online orders are returned twice as often as in-store, and **43% of WA and 65% of NT deliveries break the 7-day promise**. | Promote click and collect; promise 10 days for WA, NT and Tasmania. |

The full analysis for each finding is in [`08_business_case`](08_business_case).

## Database

```mermaid
erDiagram
    stores ||--o{ employees : employs
    employees ||--o{ employees : manages
    stores ||--o{ orders : sells
    customers ||--o{ orders : places
    employees ||--o{ orders : serves
    promotions ||--o{ orders : "applies to"
    orders ||--|{ order_items : contains
    products ||--o{ order_items : "sold as"
    categories ||--o{ products : groups
    suppliers ||--o{ products : supplies
    orders ||--|{ payments : "paid by"
    order_items ||--o{ returns : "returned as"
    stores ||--o{ inventory : stocks
    products ||--o{ inventory : "held in"
```

Australian details: states and postcodes, prices including 10% GST (costs exclude it), the July to June financial year, and EOFY, Boxing Day, Black Friday and seasonal sales.

## SQL skills shown

| Area | Topics | Folder |
|---|---|---|
| Querying | SELECT, filtering, grouping, HAVING | [`01_foundations`](01_foundations) |
| Functions | Text and date functions, CASE WHEN, COALESCE, CAST | [`02_functions`](02_functions) |
| Combining data | Inner, left, right, self, cross joins; FULL OUTER JOIN the MySQL way; UNION; correlated subqueries | [`03_joins_and_subqueries`](03_joins_and_subqueries) |
| Building | CREATE TABLE with all constraints, ALTER TABLE, UPDATE, DELETE, CREATE TABLE AS, temporary tables, CSV import and export, views | [`04_tables_and_data`](04_tables_and_data) |
| Analysis | Window functions (running totals, RANK, LAG, LEAD, FIRST_VALUE), single, multiple and recursive CTEs | [`05_advanced_analysis`](05_advanced_analysis) |
| Programming and security | User-defined function, stored procedures with IN and OUT parameters, a materialized view, transactions with SAVEPOINT, users and roles | [`06_programming_and_security`](06_programming_and_security) |
| Performance | B-tree and composite indexes, partitioning by financial year, EXPLAIN and EXPLAIN ANALYZE before and after an index | [`07_performance`](07_performance) |

Each question in the topic files has a business reason above the query and the finding below it.

## How to run it

1. Install MySQL 8.0 and MySQL Workbench.
2. Open [`00_setup/00_create_and_load_wattlebird.sql`](00_setup) in Workbench and run it. It creates the `wattlebird_analytics` database and loads all the data. The last result should show `OK` for all 12 tables.
3. Run the other files in folder order. Some later files use objects created earlier (for example, the business case uses the `v_orders_enriched` view from Topic 11).

## MySQL compared with PostgreSQL

| PostgreSQL | MySQL equivalent used here |
|---|---|
| `FULL OUTER JOIN` | `LEFT JOIN` + `UNION` + `RIGHT JOIN` |
| `TO_CHAR` | `DATE_FORMAT` |
| `CREATE MATERIALIZED VIEW` | Summary table refreshed by a stored procedure |
| `SERIAL` | `AUTO_INCREMENT` |
| Bitmap indexes (Oracle) | Not available; the idea is explained in Topic 16 |
| Partitioned tables with foreign keys | Not allowed, so a copy of `orders` is partitioned |
| `ALTER TABLE ... DROP CONSTRAINT` | `DROP CHECK`, `DROP FOREIGN KEY` or `DROP INDEX` |

## Tools

MySQL 8.0, MySQL Workbench, GitHub Desktop.
