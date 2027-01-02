\set ON_ERROR_STOP on
\encoding UTF8
-- Dùng trên máy phát triển. Hoàn tác cả tài khoản và buổi tập ở cuối ví dụ.
BEGIN;
SELECT id, name, muscle, level FROM list_exercises('chest', 'beginner', 3, 0);
SELECT id, name, muscle, level FROM list_exercises('chest', 'beginner', 3, 3);

INSERT INTO users(email, password_hash)
VALUES ('example-' || txid_current() || '@example.invalid','test-only') RETURNING id AS uid \gset
SELECT id AS bench FROM exercises WHERE code='bench_press' \gset
SELECT id AS pushup FROM exercises WHERE code='push_up' \gset

SELECT save_workout_log(
    :uid, '2026-07-01 07:00+07', '2026-07-01 07:45+07',
    jsonb_build_array(
        jsonb_build_object('exercise_id', :bench, 'sets_detail',
            '[{"set_number":1,"reps":10,"weight_kg":20},
              {"set_number":2,"reps":8,"weight_kg":22.5}]'::jsonb),
        jsonb_build_object('exercise_id', :pushup, 'sets_detail',
            '[{"set_number":1,"reps":12,"weight_kg":0}]'::jsonb)
    )
) AS saved_id \gset

SELECT e.name, w.set_number, w.reps, w.weight_kg, w.reps * w.weight_kg AS volume_kg
FROM workout_sets w INNER JOIN exercises e ON e.id = w.exercise_id
WHERE w.session_id = :saved_id ORDER BY w.exercise_id, w.set_number;

SELECT week_start, total_sessions, total_sets, total_reps, volume_kg
FROM weekly_stats WHERE user_id = :uid ORDER BY week_start DESC;
SELECT month_start, total_sessions, total_sets, total_reps, volume_kg
FROM monthly_stats WHERE user_id = :uid ORDER BY month_start DESC;
ROLLBACK;
