\set ON_ERROR_STOP on
\encoding UTF8
-- Chạy bằng psql. Chỉ nâng cấp khi workout_sets là bảng của tuần 1.
BEGIN;
SET LOCAL search_path = public, pg_catalog;
SELECT EXISTS (SELECT FROM pg_class WHERE oid = to_regclass('public.workout_sets')
               AND relkind = 'r') AS upgrade_w01 \gset
\if :upgrade_w01
    \ir migrate_w01.sql
\else
    \ir schema.sql
    \ir statistics.sql
    \ir seed.sql
\endif
\ir indexes.sql
\ir operations.sql
COMMIT;
