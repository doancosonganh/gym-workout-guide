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
    saved bigint;
    invalid_detail jsonb;
    valid_detail jsonb := '[{"set_number":1,"reps":5,"weight_kg":30}]';
    first_page bigint[];
    next_page bigint[];
    sample_email text := 'qa-' || txid_current() || '@example.invalid';
BEGIN
    SELECT id INTO STRICT bench FROM exercises WHERE code = 'bench_press' AND is_active;
    SELECT id INTO STRICT pushup FROM exercises WHERE code = 'push_up' AND is_active;
    SELECT id INTO STRICT plan FROM workout_plans
        WHERE code = 'demo_upper' AND items @> '[{"exercise_code":"bench_press"}]';

    IF EXISTS (
        SELECT 1 FROM workout_plans t
        CROSS JOIN LATERAL jsonb_array_elements(t.items) AS item
        LEFT JOIN exercises e ON e.code = item->>'exercise_code' AND e.is_active
        WHERE t.code IN ('demo_upper','demo_full') AND e.id IS NULL
    ) THEN RAISE EXCEPTION 'Lịch mẫu tham chiếu bài không có trong thư viện'; END IF;

    BEGIN
        UPDATE workout_plans SET items = '[{"exercise_code":"squat","sets":0}]' WHERE id = plan;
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
    INSERT INTO workout_logs (user_id, plan_id, started_at, ended_at)
    VALUES (a, plan, '2026-06-30 17:30+00', '2026-06-30 18:00+00') RETURNING id INTO first_session;
    INSERT INTO workout_logs (user_id, started_at, ended_at)
    VALUES (a, '2026-07-04 09:00+07', '2026-07-04 09:30+07') RETURNING id INTO second_session;
    INSERT INTO workout_logs (user_id, started_at, ended_at)
    VALUES (b, '2026-07-04 09:00+07', '2026-07-04 09:30+07') RETURNING id INTO other_session;
    INSERT INTO workout_logs (user_id, started_at)
    VALUES (a, '2026-07-10 09:00+07') RETURNING id INTO open_session;


    INSERT INTO workout_log_items (log_id, exercise_id, sets_detail) VALUES
        (first_session, bench, '[{"set_number":1,"reps":10,"weight_kg":20},
                                 {"set_number":2,"reps":8,"weight_kg":22.50}]'),
        (first_session, pushup, '[{"set_number":1,"reps":12,"weight_kg":0}]'),
        (second_session, bench, valid_detail),
        (other_session, bench, '[{"set_number":1,"reps":6,"weight_kg":25}]'),
        (open_session, bench, '[{"set_number":1,"reps":20,"weight_kg":55}]');

    BEGIN
        INSERT INTO workout_log_items VALUES (first_session, bench, valid_detail);
        RAISE EXCEPTION 'Bài bị trùng trong buổi';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        UPDATE workout_logs SET ended_at = started_at - interval '1 minute' WHERE id = first_session;
        RAISE EXCEPTION 'Thời gian kết thúc sớm hơn thời gian bắt đầu';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        DELETE FROM exercises WHERE id = bench;
        RAISE EXCEPTION 'Bài đã dùng trong nhật ký bị xóa';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    RAISE NOTICE 'OK 03 | Khóa ghép, khóa ngoại và thứ tự thời gian';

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

    DELETE FROM workout_plans WHERE id = plan;
    IF NOT EXISTS (SELECT FROM workout_logs WHERE id = first_session AND plan_id IS NULL)
    THEN RAISE EXCEPTION 'Xóa mẫu làm mất buổi tập'; END IF;
    DELETE FROM workout_logs WHERE id = first_session;
    IF EXISTS (SELECT FROM workout_sets WHERE session_id = first_session)
    THEN RAISE EXCEPTION 'Hiệp mồ côi'; END IF;
    RAISE NOTICE 'OK 07 | Xóa mẫu giữ lịch sử. Xóa buổi xóa các hiệp thuộc buổi đó';

    FOREACH invalid_detail IN ARRAY ARRAY[
        '[]'::jsonb, '{}'::jsonb, 'null'::jsonb,
        '[{"set_number":1,"reps":0,"weight_kg":12}]'::jsonb,
        '[{"set_number":1,"reps":8,"weight_kg":-1}]'::jsonb,
        '[{"set_number":1,"reps":8,"weight_kg":0.005}]'::jsonb,
        '[{"set_number":1,"reps":"8","weight_kg":1}]'::jsonb,
        '[{"set_number":1,"reps":8}]'::jsonb,
        '[{"set_number":1,"reps":8,"weight_kg":1},{"set_number":1,"reps":4,"weight_kg":0}]'::jsonb
    ] LOOP
        BEGIN
            UPDATE workout_log_items SET sets_detail = invalid_detail WHERE log_id = second_session;
            RAISE EXCEPTION 'Lọt dữ liệu hiệp không hợp lệ %', invalid_detail;
        EXCEPTION WHEN check_violation THEN NULL;
        END;
    END LOOP;
    RAISE NOTICE 'OK 08 | Từ chối 9 mẫu JSONB sai kiểu, sai giá trị hoặc trùng số hiệp';

    SELECT array_agg(id ORDER BY id) INTO first_page FROM list_exercises(NULL, NULL, 2, 0);
    SELECT array_agg(id ORDER BY id) INTO next_page FROM list_exercises(NULL, NULL, 2, 2);
    IF cardinality(first_page) IS DISTINCT FROM 2 OR cardinality(next_page) IS DISTINCT FROM 2
       OR first_page[2] >= next_page[1]
       OR NOT EXISTS (SELECT FROM list_exercises('chest','beginner') WHERE id = bench)
       OR EXISTS (SELECT FROM list_exercises('chest','beginner')
                  WHERE muscle <> 'chest' OR level <> 'beginner')
       OR EXISTS (SELECT FROM list_exercises() f JOIN exercises e USING(id) WHERE NOT e.is_active)
    THEN RAISE EXCEPTION 'Sai điều kiện lọc hoặc phân trang'; END IF;
    BEGIN
        PERFORM list_exercises(NULL,NULL,0,-1);
        RAISE EXCEPTION 'Phân trang không hợp lệ';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
    RAISE NOTICE 'OK 09 | Lọc, ẩn bài và phân trang theo ID tăng dần';

    -- Buổi đầu đã xóa ở nhóm 07. Kiểm tra ranh giới Chủ nhật và thứ Hai.
    saved := save_workout_log(a, '2026-07-05 16:59+00', '2026-07-05 17:09+00',
        jsonb_build_array(jsonb_build_object('exercise_id',bench,'sets_detail',valid_detail),
                          jsonb_build_object('exercise_id',pushup,'sets_detail',
                              '[{"set_number":1,"reps":10,"weight_kg":0}]'::jsonb)));
    IF NOT EXISTS (SELECT FROM session_stats WHERE session_id = saved AND user_id = a
                   AND total_sets = 2 AND total_reps = 15 AND volume_kg = 150)
    THEN RAISE EXCEPTION 'Không ghi đủ buổi và hai chi tiết'; END IF;
    RAISE NOTICE 'OK 10 | Ghi một buổi với hai bài bằng save_workout_log';

    BEGIN
        PERFORM save_workout_log(a, now(), now(), jsonb_build_array(
            jsonb_build_object('exercise_id',bench,'sets_detail',valid_detail),
            jsonb_build_object('exercise_id',pushup,'sets_detail','[]'::jsonb)));
        RAISE EXCEPTION 'Chi tiết cuối sai nhưng giao dịch thành công';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    IF (SELECT count(*) FROM workout_logs WHERE user_id = a) <> 3
       OR (SELECT count(*) FROM workout_log_items i JOIN workout_logs l ON i.log_id=l.id
           WHERE l.user_id = a) <> 4
    THEN RAISE EXCEPTION 'Giao dịch bị ghi một phần'; END IF;
    RAISE NOTICE 'OK 11 | Bài thứ hai sai, không còn buổi hoặc bài thứ nhất ghi dở';

    PERFORM save_workout_log(a, '2026-07-05 17:00+00', '2026-07-05 17:20+00',
        jsonb_build_array(jsonb_build_object('exercise_id',bench,'sets_detail',valid_detail)));
    IF NOT EXISTS (SELECT FROM weekly_stats WHERE user_id = a AND week_start = DATE '2026-06-29'
                   AND total_sessions = 2 AND total_sets = 3 AND volume_kg = 300)
       OR NOT EXISTS (SELECT FROM weekly_stats WHERE user_id = a AND week_start = DATE '2026-07-06'
                      AND total_sessions = 1 AND total_sets = 1 AND volume_kg = 150)
    THEN RAISE EXCEPTION 'Sai tuần theo giờ Việt Nam'; END IF;
    RAISE NOTICE 'OK 12 | Thứ Hai 00:00 tại Việt Nam mở tuần mới, tách đúng 300 kg và 150 kg';

    BEGIN
        PERFORM save_workout_log(a, now(), now(), '[]');
        RAISE EXCEPTION 'Buổi không có bài vẫn được lưu';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
    UPDATE exercises SET is_active=false WHERE id=bench;
    BEGIN
        PERFORM save_workout_log(a, now(), now(),
          jsonb_build_array(jsonb_build_object('exercise_id',bench,'sets_detail',valid_detail)));
        RAISE EXCEPTION 'Đã ghi thêm bài đang ẩn';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
    IF EXISTS (SELECT FROM list_exercises('chest','beginner') WHERE id=bench)
       OR NOT EXISTS (SELECT FROM exercise_progress WHERE exercise_id=bench AND session_id=saved)
    THEN RAISE EXCEPTION 'Bài ẩn hoặc lịch sử không đúng'; END IF;
    RAISE NOTICE 'OK 13 | Chặn buổi rỗng, ẩn bài khỏi danh mục và giữ lịch sử';
END;
$test$;
ROLLBACK;
