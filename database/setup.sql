\set ON_ERROR_STOP on
\encoding UTF8
-- Dùng psql. Mọi thay đổi cùng thành công hoặc cùng được hủy.
BEGIN;
SET LOCAL search_path = public, pg_catalog;
\ir schema.sql
\ir indexes.sql
\ir seed.sql
\ir statistics.sql
COMMIT;
