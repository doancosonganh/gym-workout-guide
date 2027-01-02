-- Đăng nhập bằng WHERE lower(email) = lower($1).
CREATE UNIQUE INDEX IF NOT EXISTS users_email_lower_uq ON users (lower(email));

-- Danh mục công khai theo nhóm cơ và độ khó.
CREATE INDEX IF NOT EXISTS exercises_active_filter_idx
    ON exercises (muscle_group_id, level) WHERE is_active;

-- Lịch sử tập theo người dùng, từ mới đến cũ.
CREATE INDEX IF NOT EXISTS logs_user_time_idx
    ON workout_logs (user_id, started_at DESC);

CREATE INDEX IF NOT EXISTS logs_plan_idx
    ON workout_logs (plan_id) WHERE plan_id IS NOT NULL;

-- PK của workout_log_items đã hỗ trợ tra cứu theo log_id.
CREATE INDEX IF NOT EXISTS items_exercise_log_idx
    ON workout_log_items (exercise_id, log_id);

-- Tìm lịch mẫu chứa bài cụ thể với toán tử @>.
CREATE INDEX IF NOT EXISTS plans_items_gin_idx
    ON workout_plans USING gin (items jsonb_path_ops);
