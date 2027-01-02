-- Giữ tên cũ cho các truy vấn đọc của tuần 1.
CREATE OR REPLACE VIEW workout_sessions AS
SELECT id, user_id, plan_id AS template_id, started_at, ended_at, notes FROM workout_logs;

CREATE OR REPLACE VIEW workout_templates AS
SELECT id, code, name, items FROM workout_plans;

CREATE OR REPLACE VIEW workout_sets AS
SELECT i.log_id AS session_id, i.exercise_id, s.set_number, s.reps, s.weight_kg
FROM workout_log_items i
CROSS JOIN LATERAL jsonb_to_recordset(i.sets_detail)
    AS s(set_number integer, reps integer, weight_kg numeric(7,2));

-- Chỉ tính những buổi đã kết thúc. Hiệp không dùng tạ vẫn được tính số lần.
CREATE OR REPLACE VIEW session_stats AS
SELECT s.user_id, s.id AS session_id, s.started_at, s.ended_at,
       count(w.set_number) AS total_sets,
       coalesce(sum(w.reps), 0) AS total_reps,
       coalesce(sum(w.reps * w.weight_kg), 0) AS volume_kg
FROM workout_logs s
LEFT JOIN workout_sets w ON w.session_id = s.id
WHERE s.ended_at IS NOT NULL
GROUP BY s.id;

-- Thứ Hai theo giờ Việt Nam. Gom sau khi đã tính xong mỗi buổi.
CREATE OR REPLACE VIEW weekly_stats AS
SELECT user_id,
       date_trunc('week', started_at AT TIME ZONE 'Asia/Ho_Chi_Minh')::date AS week_start,
       count(*) AS total_sessions, sum(total_sets) AS total_sets,
       sum(total_reps) AS total_reps, sum(volume_kg) AS volume_kg
FROM session_stats
GROUP BY user_id, week_start;

-- Mỗi buổi chỉ được đếm một lần, theo tháng bắt đầu ở giờ Việt Nam.
CREATE OR REPLACE VIEW monthly_stats AS
SELECT user_id,
       date_trunc('month', started_at AT TIME ZONE 'Asia/Ho_Chi_Minh')::date AS month_start,
       count(*) AS total_sessions,
       sum(total_sets) AS total_sets, sum(total_reps) AS total_reps,
       sum(volume_kg) AS volume_kg
FROM session_stats
GROUP BY user_id, month_start;

-- Mức tạ cao nhất và khối lượng mỗi bài theo từng buổi để vẽ biểu đồ.
CREATE OR REPLACE VIEW exercise_progress AS
SELECT s.user_id, w.exercise_id, s.id AS session_id, s.started_at,
       max(w.weight_kg) AS max_weight_kg,
       sum(w.reps * w.weight_kg) AS volume_kg
FROM workout_logs s
JOIN workout_sets w ON w.session_id = s.id
WHERE s.ended_at IS NOT NULL
GROUP BY s.id, w.exercise_id;
