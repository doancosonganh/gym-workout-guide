-- Nguồn video: assets/danh-sach-bai-tap.md. Chạy lại không sửa dữ liệu đã có.
INSERT INTO muscle_groups (code, name) VALUES
    ('chest', 'Ngực'), ('back', 'Lưng'), ('legs', 'Chân'), ('abs', 'Bụng'),
    ('biceps', 'Tay trước'), ('triceps', 'Tay sau'), ('shoulders', 'Vai'), ('other', 'Khác')
ON CONFLICT (code) DO NOTHING;

-- Ba dòng đầu theo API mẫu. Backend nên tra cứu theo code, không gán cứng id.
-- Các mức độ ngoài ba bài đầu là dữ liệu minh họa để thử bộ lọc.
INSERT INTO exercises (code, name, muscle_group_id, level, video_url, is_active)
SELECT v.code, v.name, (SELECT id FROM muscle_groups WHERE code = v.muscle),
       v.level, v.video_url, v.is_active
FROM (VALUES
    ('bench_press', 'Bench Press', 'chest', 'beginner', 'assets/videos/chest1.mp4', true),
    ('lat_pulldown', 'Lat Pulldown', 'back', 'beginner', 'assets/videos/lat1.mp4', true),
    ('squat', 'Squat', 'legs', 'intermediate', 'assets/videos/squat.mp4', true),
    ('cable_crunch', 'Cable Crunch', 'abs', 'beginner', 'assets/videos/abs1.mp4', true),
    ('bicep_curl', 'Bicep Curl', 'biceps', 'beginner', 'assets/videos/bicep1.mp4', true),
    ('barbell_row', 'Barbell Row', 'back', 'intermediate', 'assets/videos/br.mp4', true),
    ('cable_fly', 'Đứng kéo cáp tập ngực (Cable Fly)', 'chest', 'intermediate', 'assets/videos/chest_fly.mp4', true),
    ('chest_press', 'Đẩy ngực với máy (Incline Chest Press Machine)', 'chest', 'beginner', 'assets/videos/chestpress.mp4', true),
    ('deadlift', 'Deadlift', 'back', 'intermediate', 'assets/videos/deadlift.mp4', true),
    ('dips', 'Đẩy xà kép (Dips)', 'chest', 'intermediate', 'assets/videos/dip.mp4', true),
    ('pec_deck', 'Ép ngực với máy (Pec Deck Fly)', 'chest', 'beginner', 'assets/videos/epnguc.mp4', true),
    ('incline_dumbbell_press', 'Incline Dumbbell Chest Press', 'chest', 'intermediate', 'assets/videos/incline1.mp4', true),
    ('pull_up', 'Pull-up', 'back', 'advanced', 'assets/videos/pullup.mp4', true),
    ('push_up', 'Push-up', 'chest', 'beginner', 'assets/videos/pushup.mp4', true),
    ('tricep_pushdown', 'Tricep Pushdown Rope', 'triceps', 'beginner', 'assets/videos/tricep1.mp4', true),
    ('rear_delt_fly', 'Rear Delt Cable Fly (Bay vai sau với cáp)', 'shoulders', 'intermediate', 'assets/videos/vaisau1.mp4', true),
    -- Giữ đủ các đường dẫn gốc. Ẩn mục chưa định danh và bản sao của squat.mp4.
    ('scr', 'scr', 'other', 'beginner', 'assets/videos/scr.mp4', false),
    ('squat_copy', 'squat_JIT7X5D', 'other', 'intermediate', 'assets/videos/squat_JIT7X5D.mp4', false)
) AS v(code, name, muscle, level, video_url, is_active)
ON CONFLICT (code) DO NOTHING;

-- Dữ liệu minh họa cho tính năng lịch tập. Thứ tự phần tử là thứ tự hiển thị.
INSERT INTO workout_plans (code, name, items) VALUES
    ('demo_upper', 'Mẫu A • Thân trên', '[
        {"exercise_code":"bench_press", "sets":3, "reps":8},
        {"exercise_code":"lat_pulldown", "sets":3, "reps":10}
    ]'),
    ('demo_full', 'Mẫu B • Toàn thân', '[
        {"exercise_code":"squat", "sets":3, "reps":8},
        {"exercise_code":"push_up", "sets":2, "reps":10},
        {"exercise_code":"barbell_row", "sets":3, "reps":8}
    ]')
ON CONFLICT (code) DO NOTHING;
