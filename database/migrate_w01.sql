-- Chỉ gọi từ setup.sql trong giao dịch nâng cấp tuần 1.
-- Không dùng CASCADE. Dừng và hoàn tác nếu có phụ thuộc ngoài dự kiến.
\if :{?upgrade_w01}
\else
    \echo Hãy chạy setup.sql
    \quit
\endif
LOCK TABLE users, muscle_groups, exercises, workout_templates, workout_sessions,
           workout_sets IN ACCESS EXCLUSIVE MODE;
DROP VIEW monthly_stats, exercise_progress;
DROP VIEW session_stats;
ALTER TABLE users ADD COLUMN health_note_encrypted text;
ALTER TABLE exercises DROP CONSTRAINT exercises_muscle_fkey;
ALTER TABLE muscle_groups DROP CONSTRAINT muscle_groups_pkey;
ALTER TABLE muscle_groups ADD UNIQUE (code);
ALTER TABLE muscle_groups ADD COLUMN id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY;
ALTER TABLE exercises ADD COLUMN muscle_group_id bigint REFERENCES muscle_groups(id) ON DELETE RESTRICT;
UPDATE exercises e SET muscle_group_id = m.id FROM muscle_groups m WHERE e.muscle = m.code;
ALTER TABLE exercises ALTER COLUMN muscle_group_id SET NOT NULL;
ALTER TABLE exercises DROP COLUMN muscle;

ALTER TABLE workout_templates RENAME TO workout_plans;
ALTER TABLE workout_sessions RENAME TO workout_logs;
ALTER TABLE workout_logs RENAME COLUMN template_id TO plan_id;
ALTER INDEX templates_items_gin_idx RENAME TO plans_items_gin_idx;
ALTER INDEX sessions_user_time_idx RENAME TO logs_user_time_idx;
ALTER INDEX sessions_template_idx RENAME TO logs_plan_idx;
ALTER TABLE workout_sets RENAME TO w01_sets_source;

\ir schema.sql
INSERT INTO workout_log_items (log_id, exercise_id, sets_detail)
SELECT session_id, exercise_id,
       jsonb_agg(jsonb_build_object('set_number', set_number, 'reps', reps,
                                   'weight_kg', weight_kg) ORDER BY set_number)
FROM w01_sets_source
GROUP BY session_id, exercise_id;
\ir statistics.sql

-- So sánh cả hai chiều sau khi tách lại JSONB. Không bỏ qua hiệp thiếu hoặc thừa.
DO $$
BEGIN
    IF EXISTS (SELECT * FROM w01_sets_source EXCEPT ALL SELECT * FROM workout_sets)
       OR EXISTS (SELECT * FROM workout_sets EXCEPT ALL SELECT * FROM w01_sets_source)
    THEN RAISE EXCEPTION 'Số liệu hiệp tập thay đổi khi nâng cấp'; END IF;
END;
$$;
DROP TABLE w01_sets_source;
