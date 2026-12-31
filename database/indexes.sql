-- Đăng nhập bằng WHERE lower(email) = lower($1).
CREATE UNIQUE INDEX IF NOT EXISTS users_email_lower_uq ON users (lower(email));

-- Danh mục công khai theo nhóm cơ và độ khó.
CREATE INDEX IF NOT EXISTS exercises_active_filter_idx
    ON exercises (muscle, level, id) WHERE is_active;

-- Lịch sử tập theo người dùng, từ mới đến cũ.
CREATE INDEX IF NOT EXISTS sessions_user_time_idx
    ON workout_sessions (user_id, started_at DESC);

CREATE INDEX IF NOT EXISTS sessions_template_idx
    ON workout_sessions (template_id) WHERE template_id IS NOT NULL;

-- PK của workout_sets đã hỗ trợ tra cứu theo session_id.
CREATE INDEX IF NOT EXISTS sets_exercise_session_idx
    ON workout_sets (exercise_id, session_id);

-- Tìm lịch mẫu chứa bài cụ thể với toán tử @>.
CREATE INDEX IF NOT EXISTS templates_items_gin_idx
    ON workout_templates USING gin (items jsonb_path_ops);
