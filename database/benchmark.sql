\set ON_ERROR_STOP on
\encoding UTF8
-- Thí nghiệm trên bảng tạm có cùng cột của exercises. Không thay đổi bảng thật.
BEGIN;
CREATE TEMP TABLE bench_exercises (LIKE public.exercises) ON COMMIT DROP;
INSERT INTO bench_exercises (id, code, name, muscle_group_id, level, video_url, is_active)
SELECT n, 'exercise_' || n, 'Exercise ' || n, 1 + n % 8,
       CASE WHEN n % 1000 < 8 THEN 'advanced' ELSE 'beginner' END,
       'assets/videos/demo_' || n || '.mp4', true
FROM generate_series(1, 100000) n;
ANALYZE bench_exercises;
SELECT count(*) AS rows_total, count(*) FILTER (WHERE is_active AND
    muscle_group_id = 1 AND level = 'advanced') AS rows_matched FROM bench_exercises;
\echo 01 - Chưa có chỉ mục
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT id, name FROM bench_exercises
WHERE is_active AND muscle_group_id = 1 AND level = 'advanced';
CREATE INDEX bench_muscle_level_idx ON bench_exercises (muscle_group_id, level)
WHERE is_active;
\echo 02 - Có chỉ mục ghép cho bài đang hiển thị
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT id, name FROM bench_exercises
WHERE is_active AND muscle_group_id = 1 AND level = 'advanced';
ROLLBACK;
