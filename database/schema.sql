-- Gym Workout Guide | PostgreSQL
-- Lần khởi tạo đầu dùng CSDL trống. Không xóa hoặc ghi đè dữ liệu đã có.

CREATE TABLE IF NOT EXISTS users (
    id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    email         text NOT NULL CHECK (email = btrim(email) AND email <> ''),
    password_hash text NOT NULL CHECK (btrim(password_hash) <> ''),
    display_name  text,
    role          text NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin')),
    created_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS muscle_groups (
    code text PRIMARY KEY CHECK (code ~ '^[a-z][a-z0-9_]*$'),
    name text NOT NULL UNIQUE CHECK (btrim(name) <> '')
);

-- muscle dùng thẳng mã nhóm cơ để khớp API mẫu.
CREATE TABLE IF NOT EXISTS exercises (
    id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code        text NOT NULL UNIQUE CHECK (code ~ '^[a-z][a-z0-9_]*$'),
    name        text NOT NULL CHECK (btrim(name) <> ''),
    muscle      text NOT NULL REFERENCES muscle_groups(code) ON DELETE RESTRICT,
    level       text NOT NULL CHECK (level IN ('beginner', 'intermediate', 'advanced')),
    video_url   text NOT NULL UNIQUE CHECK (video_url ~ '^assets/videos/[A-Za-z0-9_-]+\.mp4$'),
    is_active   boolean NOT NULL DEFAULT true
);

-- Mỗi phần tử JSON mô tả một bài trong buổi mẫu, theo đúng thứ tự tập.
CREATE OR REPLACE FUNCTION valid_template_items(items jsonb)
RETURNS boolean LANGUAGE sql IMMUTABLE STRICT AS $$
    SELECT CASE WHEN jsonb_typeof(items) <> 'array' THEN false
        ELSE jsonb_array_length(items) > 0 AND NOT EXISTS (
            SELECT 1 FROM jsonb_array_elements(items) AS item
            WHERE (
                jsonb_typeof(item->'exercise_code') = 'string'
                AND item->>'exercise_code' ~ '^[a-z][a-z0-9_]*$'
                AND jsonb_typeof(item->'sets') = 'number'
                AND item->>'sets' ~ '^[1-9][0-9]{0,2}$'
                AND jsonb_typeof(item->'reps') = 'number'
                AND item->>'reps' ~ '^[1-9][0-9]{0,3}$'
            ) IS NOT TRUE
        )
    END;
$$;

CREATE TABLE IF NOT EXISTS workout_templates (
    id    bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code  text NOT NULL UNIQUE CHECK (code ~ '^[a-z][a-z0-9_]*$'),
    name  text NOT NULL CHECK (btrim(name) <> ''),
    items jsonb NOT NULL CHECK (valid_template_items(items))
);

CREATE TABLE IF NOT EXISTS workout_sessions (
    id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id     bigint NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    template_id bigint REFERENCES workout_templates(id) ON DELETE SET NULL,
    started_at  timestamptz NOT NULL DEFAULT now(),
    ended_at    timestamptz,
    notes       text,
    CHECK (ended_at IS NULL OR ended_at >= started_at)
);

-- Một dòng là một hiệp. Mỗi bài bắt đầu đánh số hiệp từ 1 trong từng buổi.
CREATE TABLE IF NOT EXISTS workout_sets (
    session_id  bigint NOT NULL REFERENCES workout_sessions(id) ON DELETE CASCADE,
    exercise_id bigint NOT NULL REFERENCES exercises(id) ON DELETE RESTRICT,
    set_number  integer NOT NULL CHECK (set_number > 0),
    reps        integer NOT NULL CHECK (reps > 0),
    weight_kg   numeric(7,2) NOT NULL CHECK (weight_kg BETWEEN 0 AND 99999.99),
    PRIMARY KEY (session_id, exercise_id, set_number)
);
