-- Chạy trên CSDL phát triển sau setup.sql. Lỗi bất kỳ sẽ làm psql dừng.
\set ON_ERROR_STOP on
\encoding UTF8
BEGIN;
SET LOCAL search_path = public, pg_catalog;
SET LOCAL TIME ZONE 'UTC';

DO $test$
DECLARE
    a bigint;
    b bigint;
    first_session bigint;
    second_session bigint;
    other_session bigint;
    open_session bigint;
    bench bigint;
    pushup bigint;
    plan bigint;
    sample_email text := 'qa-' || txid_current() || '@example.invalid';
BEGIN
    SELECT id INTO STRICT bench FROM exercises WHERE code = 'bench_press' AND is_active;
    SELECT id INTO STRICT pushup FROM exercises WHERE code = 'push_up' AND is_active;
    SELECT id INTO STRICT plan FROM workout_templates
        WHERE code = 'demo_upper' AND items @> '[{"exercise_code":"bench_press"}]';

    IF EXISTS (
        SELECT 1 FROM workout_templates t
        CROSS JOIN LATERAL jsonb_array_elements(t.items) AS item
        LEFT JOIN exercises e ON e.code = item->>'exercise_code' AND e.is_active
        WHERE t.code IN ('demo_upper','demo_full') AND e.id IS NULL
    ) THEN RAISE EXCEPTION 'Lịch mẫu tham chiếu bài không có trong thư viện'; END IF;

    BEGIN
        UPDATE workout_templates SET items = '[{"exercise_code":"squat","sets":0}]' WHERE id = plan;
        RAISE EXCEPTION 'JSONB thiếu reps hoặc sets không hợp lệ vẫn được nhận';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    RAISE NOTICE 'OK 01 | JSONB, mã bài tập và dữ liệu lịch mẫu';

    INSERT INTO users (email, password_hash) VALUES (sample_email, 'test-only') RETURNING id INTO a;
    INSERT INTO users (email, password_hash) VALUES ('b-' || sample_email, 'test-only') RETURNING id INTO b;
    BEGIN
        INSERT INTO users (email, password_hash) VALUES (upper(sample_email), 'test-only');
        RAISE EXCEPTION 'Email trùng được chấp nhận';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        UPDATE users SET role = 'unknown' WHERE id = a;
        RAISE EXCEPTION 'Vai trò không hợp lệ được chấp nhận';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    RAISE NOTICE 'OK 02 | Email không phân biệt hoa thường và vai trò tài khoản';

    -- 17:30 UTC ngày 30/06 là 00:30 ngày 01/07 ở Việt Nam.
    INSERT INTO workout_sessions (user_id, template_id, started_at, ended_at)
    VALUES (a, plan, '2026-06-30 17:30+00', '2026-06-30 18:00+00') RETURNING id INTO first_session;
    INSERT INTO workout_sessions (user_id, started_at, ended_at)
    VALUES (a, '2026-07-04 09:00+07', '2026-07-04 09:30+07') RETURNING id INTO second_session;
    INSERT INTO workout_sessions (user_id, started_at, ended_at)
    VALUES (b, '2026-07-04 09:00+07', '2026-07-04 09:30+07') RETURNING id INTO other_session;
    INSERT INTO workout_sessions (user_id, started_at)
    VALUES (a, '2026-07-10 09:00+07') RETURNING id INTO open_session;

    INSERT INTO workout_sets (session_id, exercise_id, set_number, reps, weight_kg) VALUES
        (first_session, bench,  1, 10, 20),
        (first_session, bench,  2,  8, 22.50),
        (first_session, pushup, 1, 12,  0),
        (second_session, bench, 1,  5, 30),
        (other_session, bench,  1,  6, 25),
        (open_session, bench,   1, 20, 55);

    BEGIN
        INSERT INTO workout_sets VALUES (first_session, bench, 1, 4, 20);
        RAISE EXCEPTION 'Số thứ tự hiệp bị trùng';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO workout_sets VALUES (first_session, bench, 3, 0, 20);
        RAISE EXCEPTION 'Số lần tập bằng 0';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        UPDATE workout_sets SET weight_kg = -1 WHERE session_id = first_session;
        RAISE EXCEPTION 'Mức tạ âm';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        UPDATE workout_sessions SET ended_at = started_at - interval '1 minute' WHERE id = first_session;
        RAISE EXCEPTION 'Thời gian kết thúc sớm hơn thời gian bắt đầu';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        DELETE FROM exercises WHERE id = bench;
        RAISE EXCEPTION 'Bài đã dùng trong nhật ký bị xóa';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    RAISE NOTICE 'OK 03 | Khóa ngoại, số hiệp, số lần, mức tạ và thứ tự thời gian';

    IF NOT EXISTS (SELECT FROM session_stats WHERE session_id = first_session
        AND total_sets = 3 AND total_reps = 30 AND volume_kg = 380)
        OR EXISTS (SELECT FROM session_stats WHERE session_id = open_session)
    THEN RAISE EXCEPTION 'Sai thống kê theo buổi'; END IF;
    RAISE NOTICE 'OK 04 | Buổi 1 có 3 hiệp, 30 lần, 380 kg. Loại buổi đang tập';

    IF NOT EXISTS (SELECT FROM monthly_stats WHERE user_id = a AND month_start = DATE '2026-07-01'
        AND total_sessions = 2 AND total_sets = 4 AND total_reps = 35 AND volume_kg = 530)
        OR NOT EXISTS (SELECT FROM monthly_stats WHERE user_id = b AND total_sessions = 1 AND volume_kg = 150)
    THEN RAISE EXCEPTION 'Sai tổng tháng hoặc gộp nhầm người dùng'; END IF;
    RAISE NOTICE 'OK 05 | Tháng 07 theo giờ Việt Nam. Người A 530 kg, người B 150 kg';

    IF NOT EXISTS (SELECT FROM exercise_progress WHERE user_id = a AND session_id = first_session
        AND exercise_id = bench AND max_weight_kg = 22.50 AND volume_kg = 380)
        OR NOT EXISTS (SELECT FROM exercise_progress WHERE user_id = a AND session_id = second_session
        AND exercise_id = bench AND max_weight_kg = 30)
    THEN RAISE EXCEPTION 'Sai tiến độ theo bài tập'; END IF;
    RAISE NOTICE 'OK 06 | Bench Press tăng từ 22,50 kg lên 30 kg';

    DELETE FROM workout_templates WHERE id = plan;
    IF NOT EXISTS (SELECT FROM workout_sessions WHERE id = first_session AND template_id IS NULL)
    THEN RAISE EXCEPTION 'Xóa mẫu làm mất buổi tập'; END IF;
    DELETE FROM workout_sessions WHERE id = first_session;
    IF EXISTS (SELECT FROM workout_sets WHERE session_id = first_session)
    THEN RAISE EXCEPTION 'Hiệp mồ côi'; END IF;
    RAISE NOTICE 'OK 07 | Xóa mẫu giữ lịch sử. Xóa buổi xóa các hiệp thuộc buổi đó';
END;
$test$;
ROLLBACK;
