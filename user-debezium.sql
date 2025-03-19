-- First, connect to PostgreSQL with superuser permissions
-- Example: psql -U postgres

-- Then, connect to the database
\c "indexer-mainnet-v2"

-- Check if the database exists
SELECT datname FROM pg_database WHERE datname = 'indexer-mainnet-v2';

-- If the database exists, continue to create the user
CREATE USER debezium WITH PASSWORD 'dK9#mP2$vL5nX8@jR4';

-- Check if the user has been created
SELECT rolname FROM pg_roles WHERE rolname = 'debezium';

-- If the user has been created, continue to grant permissions
GRANT CONNECT ON DATABASE "indexer-mainnet-v2" TO debezium;
GRANT USAGE ON SCHEMA public TO debezium;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO debezium;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO debezium;
ALTER USER debezium WITH REPLICATION;

-- Finally, create the publication
CREATE PUBLICATION debezium_publication FOR TABLE public.events;
