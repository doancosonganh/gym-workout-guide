# PostgreSQL cho Gym Workout Guide

[Sơ đồ 6 bảng](erd.png) · [Kết quả truy vấn](../evidence/duc-cuong/w01/database.png) · [Kiểm thử](../evidence/duc-cuong/w01/terminal.png) · [Nhật ký psql](../evidence/duc-cuong/w01/psql.txt)

## Chạy trên máy mới

Đã thử với PostgreSQL 17.12. Khởi động PostgreSQL, mở terminal ở thư mục gốc của repo và dùng tài khoản có quyền tạo bảng trong schema `public`. Nếu đã có CSDL riêng cho dự án, bỏ qua lệnh đầu.

```sh
createdb -h 127.0.0.1 -U postgres -E UTF8 gym_guide_db
psql -X -h 127.0.0.1 -U postgres -d gym_guide_db -f database/setup.sql
psql -X -h 127.0.0.1 -U postgres -d gym_guide_db -f database/tests.sql
psql -X -h 127.0.0.1 -U postgres -d gym_guide_db -f database/verify.sql
```

Nhập mật khẩu PostgreSQL của máy khi được hỏi. Điền thông tin tương ứng vào biến `DB_*` trong `.env` cục bộ cho backend. Lệnh `psql` dùng tham số kết nối riêng.

- [setup.sql](setup.sql) chạy [schema](schema.sql), [chỉ mục](indexes.sql), [dữ liệu mẫu](seed.sql) và [thống kê](statistics.sql) trong một giao dịch. Có thể chạy lại trên cùng phiên bản mà không chèn trùng hay thay đổi bản ghi đã có. Mã này khởi tạo CSDL, không tự chuyển đổi cấu trúc cũ.
- [tests.sql](tests.sql) chạy 7 nhóm kiểm thử trên CSDL phát triển. Kết quả đúng có đủ `OK 01` đến `OK 07` và kết thúc bằng `ROLLBACK`. Dữ liệu thử không được giữ lại. Dãy ID tự tăng có thể nhảy số.
- [verify.sql](verify.sql) chỉ đọc. Trên CSDL mới có 6 bảng, 8 nhóm cơ, 18 mục video, 16 mục hiển thị và 2 lịch mẫu. Chưa có tài khoản, buổi tập hoặc hiệp tập.
- Trong pgAdmin, dùng **PSQL Tool** cho các tệp có lệnh dấu gạch chéo ngược. Với **Query Tool**, mở và chạy riêng bốn tệp SQL theo thứ tự trong `setup.sql`, sau đó chạy `verify.sql`.

## Tích hợp với API

| Phần việc | Quy ước dữ liệu |
|---|---|
| Tài khoản | `users.email` duy nhất theo `lower(email)`. Backend lưu mật khẩu đã băm trong `password_hash`. Giá trị mặc định của `role` là `user`, giá trị còn lại là `admin`. |
| Thư viện | `exercises.muscle` trỏ tới `muscle_groups.code`. Trả về `id, name, muscle, level, video_url` cho các bài có `is_active = true`. |
| Lịch mẫu | `workout_templates.items` là mảng JSONB có thứ tự. Mỗi phần tử có `exercise_code`, `sets` và `reps`. |
| Nhật ký | Tạo `workout_sessions`, lấy `id` bằng `RETURNING` rồi ghi từng hiệp vào `workout_sets` trong cùng giao dịch. Một buổi có thể không có `template_id`. |
| Thống kê | Lọc theo `user_id` lấy từ tài khoản đã xác thực. Các view tổng hợp dữ liệu của mọi người dùng và không tự thực hiện phân quyền. |

### Thư viện và lịch mẫu

```sql
SELECT id, name, muscle, level, video_url
FROM exercises
WHERE is_active AND muscle = 'chest' AND level = 'beginner'
ORDER BY id;

SELECT code, name, items
FROM workout_templates
WHERE items @> '[{"exercise_code":"bench_press"}]'::jsonb;
```

Video dùng đường dẫn tương đối từ `frontend/`, theo [danh sách nhóm](../assets/danh-sach-bai-tap.md). Hai mục `scr.mp4` chưa rõ tên và `squat_JIT7X5D.mp4` trùng nội dung với `squat.mp4` được giữ để đối chiếu và tạm ẩn. Ngoài ba bài trong API mẫu, mức độ và lịch tập là dữ liệu minh họa.

Dùng `code` ổn định để tham chiếu bài tập trong lịch. PostgreSQL kiểm tra cấu trúc JSONB và số nguyên dương. Khi lưu lịch, backend cần kiểm tra các mã bài có tồn tại và đang hoạt động vì trường trong JSONB không có khóa ngoại. Nên ẩn bài cũ bằng `is_active = false` để giữ lịch sử.

### Cách tính thống kê

| View | Ý nghĩa mỗi dòng |
|---|---|
| `session_stats` | Một buổi đã kết thúc, gồm số hiệp, tổng số lần và khối lượng tạ. |
| `monthly_stats` | Một người trong một tháng, dựa theo giờ bắt đầu tại Việt Nam. |
| `exercise_progress` | Một bài trong một buổi của một người, gồm mức tạ cao nhất và khối lượng tạ. |

Mỗi hiệp lưu số lần trong `reps` và mức tạ trong `weight_kg`. Tổng khối lượng là `SUM(reps * weight_kg)`. Ví dụ, 10 lần với 20 kg và 8 lần với 22,5 kg cho tổng 380 kg. Các hiệp dùng trọng lượng cơ thể ghi 0 kg tạ ngoài. Khi `ended_at` còn trống, cả ba view đều bỏ qua buổi đó.

```sql
-- Thay 1 bằng ID tài khoản muốn kiểm tra ở máy phát triển.
SELECT month_start, total_sessions, total_sets, total_reps, volume_kg
FROM monthly_stats WHERE user_id = 1 ORDER BY month_start DESC;

SELECT p.started_at, p.max_weight_kg, p.volume_kg
FROM exercise_progress p JOIN exercises e ON e.id = p.exercise_id
WHERE p.user_id = 1 AND e.code = 'bench_press'
ORDER BY p.started_at, p.session_id;
```

## Sơ đồ quan hệ

![Sáu bảng cùng các khóa và liên kết JSONB](erd.png)
