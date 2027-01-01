-- A login for the dashboard that can only READ the Gold tables.
-- It can't change anything, and it can't see Bronze or Silver.
-- Run as the postgres admin user. Safe to run again.
\set ON_ERROR_STOP on

SELECT 'CREATE ROLE dashboard LOGIN'
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'dashboard') \gexec

ALTER ROLE dashboard PASSWORD :'dashboard_password';

GRANT CONNECT ON DATABASE :"DBNAME" TO dashboard;
GRANT USAGE ON SCHEMA gold TO dashboard;
GRANT SELECT ON ALL TABLES IN SCHEMA gold TO dashboard;

-- dbt deletes and recreates the tables on every build. This gives the
-- dashboard access to the new ones too.
SELECT tableowner AS dbt_user
FROM pg_tables
WHERE schemaname = 'gold' AND tablename = 'fact_sales' \gset

ALTER DEFAULT PRIVILEGES FOR ROLE :"dbt_user" IN SCHEMA gold
    GRANT SELECT ON TABLES TO dashboard;