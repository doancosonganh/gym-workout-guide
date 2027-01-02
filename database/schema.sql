-- Gym Workout Guide | PostgreSQL
-- Lần khởi tạo đầu dùng CSDL trống. Không xóa hoặc ghi đè dữ liệu đã có.

CREATE TABLE IF NOT EXISTS users (
    id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    email         text NOT NULL CHECK (email = btrim(email) AND email <> ''),
    password_hash text NOT NULL CHECK (btrim(password_hash) <> ''),
    display_name  text,
    health_note_encrypted text,  -- Backend mã hóa trước khi ghi.
    role          text NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin')),
    created_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS muscle_groups (
    id   bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code text NOT NULL UNIQUE CHECK (code ~ '^[a-z][a-z0-9_]*$'),
    name text NOT NULL UNIQUE CHECK (btrim(name) <> '')
);

-- View exercise_catalog trả về mã nhóm cơ dưới tên muscle cho API.
CREATE TABLE IF NOT EXISTS exercises (
    id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code        text NOT NULL UNIQUE CHECK (code ~ '^[a-z][a-z0-9_]*$'),
    name        text NOT NULL CHECK (btrim(name) <> ''),
    muscle_group_id bigint NOT NULL REFERENCES muscle_groups(id) ON DELETE RESTRICT,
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

CREATE TABLE IF NOT EXISTS workout_plans (
    id    bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code  text NOT NULL UNIQUE CHECK (code ~ '^[a-z][a-z0-9_]*$'),
    name  text NOT NULL CHECK (btrim(name) <> ''),
    items jsonb NOT NULL CHECK (valid_template_items(items))
);

CREATE TABLE IF NOT EXISTS workout_logs (
    id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id     bigint NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    plan_id     bigint REFERENCES workout_plans(id) ON DELETE SET NULL,
    started_at  timestamptz NOT NULL DEFAULT now(),
    ended_at    timestamptz,
    notes       text,
    CHECK (ended_at IS NULL OR ended_at >= started_at)
);


-- Một dòng gồm toàn bộ hiệp của một bài trong một buổi.
-- Giữ số thứ tự hiệp tường minh để chuyển cả các nhật ký bị khuyết số.
CREATE OR REPLACE FUNCTION valid_sets_detail(details jsonb)
RETURNS boolean LANGUAGE plpgsql IMMUTABLE STRICT AS $$
DECLARE
    part jsonb;
    kg numeric;
BEGIN
    IF jsonb_typeof(details) <> 'array' OR details = '[]'::jsonb THEN
        RETURN false;
    END IF;
    FOR part IN SELECT value FROM jsonb_array_elements(details) LOOP
        IF (jsonb_typeof(part->'set_number') = 'number'
            AND jsonb_typeof(part->'reps') = 'number'
            AND jsonb_typeof(part->'weight_kg') = 'number'
            AND part->>'set_number' ~ '^[1-9][0-9]{0,9}$'
            AND part->>'reps' ~ '^[1-9][0-9]{0,9}$') IS NOT TRUE THEN
            RETURN false;
        END IF;
        kg := (part->>'weight_kg')::numeric;
        IF kg NOT BETWEEN 0 AND 99999.99 OR kg <> round(kg, 2)
           OR (part->>'reps')::bigint > 2147483647
           OR (part->>'set_number')::bigint > 2147483647 THEN
            RETURN false;
        END IF;
    END LOOP;
    RETURN (SELECT count(DISTINCT value->>'set_number') = count(*)
            FROM jsonb_array_elements(details));
END;
$$;

CREATE TABLE IF NOT EXISTS workout_log_items (
    log_id       bigint NOT NULL REFERENCES workout_logs(id) ON DELETE CASCADE,
    exercise_id  bigint NOT NULL REFERENCES exercises(id) ON DELETE RESTRICT,
    sets_detail  jsonb NOT NULL CHECK (valid_sets_detail(sets_detail)),
    PRIMARY KEY (log_id, exercise_id)
);
