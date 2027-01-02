-- Truy vấn minh chứng, chỉ đọc. Có thể chạy trong Query Tool của pgAdmin.
SELECT current_database() AS database, current_setting('server_version') AS postgresql;

SELECT table_name, count(*) AS columns
FROM information_schema.columns
JOIN information_schema.tables USING (table_schema, table_name, table_catalog)
WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
GROUP BY table_name ORDER BY table_name;

SELECT count(*) AS videos, count(*) FILTER (WHERE is_active) AS visible,
       (SELECT count(*) FROM muscle_groups) AS muscle_groups,
       (SELECT count(*) FROM workout_plans) AS plans
FROM exercises;

SELECT id, name, muscle, level, video_url
FROM exercise_catalog WHERE is_active ORDER BY id LIMIT 3;

SELECT code, jsonb_array_length(items) AS exercises
FROM workout_plans ORDER BY code;

SELECT count(*) AS users,
       (SELECT count(*) FROM workout_logs) AS sessions,
       (SELECT count(*) FROM workout_log_items) AS items,
       (SELECT count(*) FROM workout_sets) AS sets
FROM users;
