-- From Supabase's docker/volumes/db/roles.sql: the service roles log in
-- with POSTGRES_PASSWORD. (No supabase_functions_admin: no edge functions here.)
\set pgpass `echo "$POSTGRES_PASSWORD"`

ALTER USER authenticator WITH PASSWORD :'pgpass';
ALTER USER pgbouncer WITH PASSWORD :'pgpass';
ALTER USER supabase_auth_admin WITH PASSWORD :'pgpass';
ALTER USER supabase_storage_admin WITH PASSWORD :'pgpass';
