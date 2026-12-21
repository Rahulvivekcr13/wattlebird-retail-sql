-- ============================================================
-- Wattlebird Home & Garden | Topic 15: Users and roles
-- CREATE USER, CREATE ROLE, GRANT, REVOKE, SHOW GRANTS
-- Run this as root (or another admin user).
-- ============================================================
USE wattlebird_analytics;

-- A role is a named bundle of permissions. You give permissions to the
-- role once, then give the role to people. When someone changes job,
-- you swap their role instead of editing many permissions.


-- Q40. Set up read-only access for analysts and limited access for
-- store managers.
-- Why: analysts should never change data by accident, and store
-- managers only need the reports, not customer emails or salaries.

-- 1. Roles
CREATE ROLE IF NOT EXISTS 'wb_read_only', 'wb_store_manager';

-- Analysts can read every table and view in the database
GRANT SELECT ON wattlebird_analytics.* TO 'wb_read_only';

-- Store managers can only read the summary table and the order view,
-- and can run the store sales procedure
GRANT SELECT  ON wattlebird_analytics.mv_store_monthly_sales TO 'wb_store_manager';
GRANT SELECT  ON wattlebird_analytics.v_orders_enriched      TO 'wb_store_manager';
GRANT EXECUTE ON PROCEDURE wattlebird_analytics.sp_store_sales TO 'wb_store_manager';

-- 2. Users. These passwords are placeholders for a local practice
-- database only. Never put real passwords in a file on GitHub.
CREATE USER IF NOT EXISTS 'wb_analyst'@'localhost' IDENTIFIED BY 'Practice_Only_2026!';
CREATE USER IF NOT EXISTS 'wb_manager'@'localhost' IDENTIFIED BY 'Practice_Only_2026!';

-- 3. Give each user a role, and switch it on when they log in
GRANT 'wb_read_only'     TO 'wb_analyst'@'localhost';
GRANT 'wb_store_manager' TO 'wb_manager'@'localhost';

SET DEFAULT ROLE 'wb_read_only'     TO 'wb_analyst'@'localhost';
SET DEFAULT ROLE 'wb_store_manager' TO 'wb_manager'@'localhost';

-- 4. Check what each user and role can do
SHOW GRANTS FOR 'wb_analyst'@'localhost';
SHOW GRANTS FOR 'wb_store_manager';

-- 5. REVOKE takes a permission away. Managers no longer need the view,
--    because the summary table covers their reports.
REVOKE SELECT ON wattlebird_analytics.v_orders_enriched FROM 'wb_store_manager';

SHOW GRANTS FOR 'wb_store_manager';

-- Result: analysts can read everything but change nothing. Store
-- managers can read the summary table and run their sales report,
-- but cannot see customers, salaries or the raw order tables. The
-- procedure still works for them, because by default it runs with the
-- rights of the person who created it (SQL SECURITY DEFINER).
-- Why it matters: this is the "least privilege" rule. Each person gets
-- only the access their job needs, which protects customer data.
-- Try it: in Workbench, add a connection that logs in as wb_analyst,
-- then run an UPDATE. MySQL refuses it with "command denied".

-- To remove everything from this topic:
-- DROP USER IF EXISTS 'wb_analyst'@'localhost', 'wb_manager'@'localhost';
-- DROP ROLE IF EXISTS 'wb_read_only', 'wb_store_manager';
