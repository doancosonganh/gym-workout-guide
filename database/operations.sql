-- Đối chiếu muscle_group_id với mã muscle mà router bài tập đang dùng.
CREATE OR REPLACE VIEW exercise_catalog AS
SELECT e.id, e.code, e.name, g.code AS muscle, g.name AS muscle_name,
       e.level, e.video_url, e.is_active
FROM exercises e INNER JOIN muscle_groups g ON g.id = e.muscle_group_id;

CREATE OR REPLACE FUNCTION list_exercises(
    p_muscle text DEFAULT NULL, p_level text DEFAULT NULL,
    p_limit integer DEFAULT 20, p_offset integer DEFAULT 0
) RETURNS TABLE (id bigint, name text, muscle text, level text, video_url text)
LANGUAGE plpgsql STABLE SET search_path = pg_catalog, public AS $$
BEGIN
    IF p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 100
       OR p_offset IS NULL OR p_offset < 0
       OR p_level NOT IN ('beginner', 'intermediate', 'advanced') THEN
        RAISE EXCEPTION 'Tham số phân trang hoặc độ khó không hợp lệ' USING ERRCODE = '22023';
    END IF;
    RETURN QUERY
    SELECT e.id, e.name, e.muscle, e.level, e.video_url
    FROM exercise_catalog e
    WHERE e.is_active AND (p_muscle IS NULL OR e.muscle = p_muscle)
      AND (p_level IS NULL OR e.level = p_level)
    ORDER BY e.id LIMIT p_limit OFFSET p_offset;
END;
$$;

-- Mỗi phần tử là một bài, kèm mảng sets_detail. Một lệnh gọi là một thao tác nguyên tử.
-- Lấy p_user_id từ phiên đăng nhập. Chỉ truyền JSON và giá trị qua tham số SQL.
CREATE OR REPLACE FUNCTION save_workout_log(
    p_user_id bigint, p_started_at timestamptz, p_ended_at timestamptz,
    p_items jsonb, p_plan_id bigint DEFAULT NULL, p_notes text DEFAULT NULL
) RETURNS bigint LANGUAGE plpgsql SET search_path = pg_catalog, public AS $$
DECLARE
    new_id bigint;
    entry jsonb;
    ex_id bigint;
BEGIN
    IF jsonb_typeof(p_items) IS DISTINCT FROM 'array' OR p_items = '[]'::jsonb THEN
        RAISE EXCEPTION 'Buổi tập cần ít nhất một bài' USING ERRCODE = '22023';
    END IF;
    INSERT INTO workout_logs(user_id, plan_id, started_at, ended_at, notes)
    VALUES (p_user_id, p_plan_id, p_started_at, p_ended_at, p_notes) RETURNING id INTO new_id;

    FOR entry IN SELECT value FROM jsonb_array_elements(p_items) LOOP
        IF (jsonb_typeof(entry->'exercise_id') = 'number'
            AND entry->>'exercise_id' ~ '^[1-9][0-9]*$') IS NOT TRUE THEN
            RAISE EXCEPTION 'Mã bài tập không hợp lệ' USING ERRCODE = '22023';
        END IF;
        ex_id := (entry->>'exercise_id')::bigint;
        PERFORM 1 FROM exercises WHERE id = ex_id AND is_active FOR SHARE;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Bài tập không có trong thư viện đang hoạt động' USING ERRCODE = '22023';
        END IF;
        INSERT INTO workout_log_items(log_id, exercise_id, sets_detail)
        VALUES (new_id, ex_id, entry->'sets_detail');
    END LOOP;
    RETURN new_id;
END;
$$;
