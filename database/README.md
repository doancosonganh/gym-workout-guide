# Cơ sở dữ liệu Gym Workout Guide

Phần PostgreSQL của Nguyễn Đức Cường trên nhánh `duc-cuong-db`. Các mục 7 đến 11 trong [bảng phân công tuần 2](https://github.com/doancosonganh/gym-workout-guide/blob/8348c45ce045497021fceb97f7743939a118ed23/docs/00-kien-thuc-nen-tang.md) gồm thiết kế bảng, truy vấn, chỉ mục, giao dịch và JSONB.

## Cài đặt và nâng cấp

Đã chạy trên PostgreSQL 17.12. Mở terminal ở thư mục gốc của repo. Dùng tài khoản có quyền tạo bảng trong schema `public` hoặc quyền sở hữu các bảng cũ khi nâng cấp.

**Cài mới** trên CSDL trống bằng hai lệnh sau.

```sh
createdb -h 127.0.0.1 -U postgres -E UTF8 gym_guide_db
psql -X -h 127.0.0.1 -U postgres -d gym_guide_db -f database/setup.sql
```

**Nâng cấp từ tuần 1** nếu đã cài bản `c8ea099`. Sao lưu ra ngoài repo, tạm dừng các tiến trình ghi nhật ký rồi chạy lệnh thứ hai ở trên. Ví dụ sau tạo bản sao trong thư mục cha của repo.

```sh
pg_dump -h 127.0.0.1 -U postgres -Fc -f ../gym_w01.dump gym_guide_db
```

[setup.sql](setup.sql) nhận biết bảng `workout_sets` cũ, gọi [migrate_w01.sql](migrate_w01.sql) trong một giao dịch và khóa các bảng khi chuyển dữ liệu. Chương trình so sánh hai chiều toàn bộ hiệp trước khi bỏ bảng nguồn. Nếu có lỗi, psql dừng và giao dịch không được lưu. Khi cần khôi phục, dùng `pg_restore` vào một CSDL trống khác và kiểm tra trước khi đổi kết nối. Tệp cài đặt dùng lệnh riêng của psql, bao gồm `\ir`. Trong pgAdmin hãy dùng PSQL Tool.

| Tuần 1 | Tuần 2 | Khi tích hợp |
|---|---|---|
| `workout_templates` | `workout_plans` | Lịch vẫn có mã và mảng JSONB các bài theo thứ tự. |
| `workout_sessions` | `workout_logs` | `template_id` chuyển thành `plan_id`. |
| `workout_sets` | `workout_log_items` | Mỗi cặp buổi và bài có một mảng `sets_detail`. |
| `exercises.muscle` | `exercises.muscle_group_id` | JOIN với `muscle_groups.id`. Đọc mã `muscle` qua `exercise_catalog`. |

Ba tên bảng nhật ký và lịch cũ vẫn dùng được dưới dạng view để đọc. Khi ghi mới hãy dùng tên tuần 2. Với bản tuần 2, chạy lại setup giữ các bản ghi hiện có và bổ sung dữ liệu mẫu thiếu theo mã. Không chạy trực tiếp tệp nâng cấp.

## Kiểm tra

```sh
psql -X -h 127.0.0.1 -U postgres -d gym_guide_db -f database/verify.sql
psql -X -h 127.0.0.1 -U postgres -d gym_guide_db -f database/tests.sql
psql -X -h 127.0.0.1 -U postgres -d gym_guide_db -f database/examples.sql
psql -X -h 127.0.0.1 -U postgres -d gym_guide_db -f database/benchmark.sql
```

- [verify.sql](verify.sql) chỉ đọc. Trên bản mới có 6 bảng, 8 nhóm cơ kể cả nhóm Khác, 18 mục video, 16 bài hiển thị và 2 lịch mẫu. [seed.sql](seed.sql) tạm ẩn `scr.mp4` chưa rõ tên và `squat_JIT7X5D.mp4` trùng nội dung Squat. Mức độ và lịch mẫu phục vụ kiểm thử.
- [tests.sql](tests.sql) cần bộ dữ liệu mẫu và quyền ghi trên máy phát triển. Kết quả đúng có `OK 01` đến `OK 13` rồi `ROLLBACK`. [examples.sql](examples.sql) cũng hoàn tác sau khi minh họa hai trang kết quả và một buổi tập 380 kg. Các dãy ID tự tăng có thể nhảy số.
- [benchmark.sql](benchmark.sql) so sánh cùng một truy vấn trước và sau khi tạo chỉ mục ghép trên bảng tạm 100.000 dòng. PostgreSQL tự chọn kế hoạch. Với 18 dòng thật, quét tuần tự có thể hợp lý hơn. Chỉ mục cần thêm dung lượng và công cập nhật khi ghi.

## Giao tiếp với backend

[operations.sql](operations.sql) cung cấp hai hàm cho phía API. Khi dùng Psycopg, truyền giá trị qua tham số. Hàm kết nối của nhánh `quoc-cuong-logs` đọc `DB_URL` trong môi trường. Không lưu chuỗi kết nối thật vào Git.

```python
from psycopg.types.json import Jsonb

def list_page(conn, muscle=None, level=None, limit=20, offset=0):
    return conn.execute(
        "SELECT * FROM list_exercises(%s, %s, %s, %s)",
        (muscle, level, limit, offset),
    ).fetchall()

def save_log(conn, user_id, start, end, items, plan_id=None):
    with conn.transaction():
        return conn.execute(
            "SELECT save_workout_log(%s, %s, %s, %s, %s)",
            (user_id, start, end, Jsonb(items), plan_id),
        ).fetchone()[0]
```

- Danh sách trả `id, name, muscle, level, video_url`, sắp xếp theo ID, giới hạn 1 đến 100 dòng, offset từ 0. Bỏ lọc bằng NULL. Khi tạo bài, cần cấp thêm `code` và `video_url` duy nhất so với dữ liệu POST mẫu và tìm ID nhóm theo mã.
- Lấy `user_id` từ phiên đăng nhập, kiểm tra quyền sở hữu trước khi đọc, sửa hoặc xóa. Backend băm mật khẩu cho `users.password_hash` và mã hóa ghi chú trước khi ghi `health_note_encrypted`. Cột này chỉ lưu bản mã.
- Mỗi bài xuất hiện một lần trong buổi. Mỗi hiệp cần số thứ tự và số lần nguyên dương, tạ từ 0 đến 99.999,99 kg, tối đa hai chữ số thập phân. Buổi rỗng, bài ẩn và chi tiết sai đều làm lệnh lưu thất bại. Kiểm tra `exercise_code` trong JSONB của lịch mẫu ở phía API vì trường này không có khóa ngoại.
- Ví dụ dữ liệu `items` cho hàm lưu, với ID bài tra từ danh mục.

```json
[{"exercise_id": 1, "sets_detail": [
  {"set_number": 1, "reps": 10, "weight_kg": 20},
  {"set_number": 2, "reps": 8, "weight_kg": 22.5}
]}]
```

## Thống kê và minh chứng

[statistics.sql](statistics.sql) chỉ tính buổi đã kết thúc. Cột `volume_kg` là tổng số lần nhân mức tạ của từng hiệp. Một hiệp không dùng tạ vẫn tính số lần. Tuần bắt đầu vào thứ Hai theo giờ Việt Nam và tính theo lúc bắt đầu buổi. Các view chứa nhiều người dùng, nên API phải lọc theo tài khoản đã xác thực.

```sql
-- Ví dụ trên máy phát triển, thay 1 bằng ID người tập cần kiểm tra.
SELECT * FROM session_stats WHERE user_id = 1 ORDER BY started_at DESC;
SELECT * FROM weekly_stats WHERE user_id = 1 ORDER BY week_start DESC;
SELECT * FROM monthly_stats WHERE user_id = 1 ORDER BY month_start DESC;
SELECT * FROM exercise_progress WHERE user_id = 1 ORDER BY exercise_id, started_at;
```

[Định nghĩa bảng](schema.sql) / [Chỉ mục](indexes.sql) / [Kết quả SQL](../evidence/duc-cuong/w02/psql.txt) / [Nâng cấp và giao dịch](../evidence/duc-cuong/w02/validation.txt) / [Đo chỉ mục](../evidence/duc-cuong/w02/benchmark.txt)

### Sơ đồ tuần 2

![Sáu bảng tuần 2, mỗi bài trong buổi có một mảng sets_detail](erd.png)

### Minh chứng tuần 1

Ở [phiên bản tuần 1](https://github.com/doancosonganh/gym-workout-guide/blob/c8ea099a36ab20342e4f3139425f2d10c17a63de/database/schema.sql), mỗi dòng trong `workout_sets` là một hiệp. Nhật ký ghi nhận 7 nhóm kiểm thử đạt trên PostgreSQL 17.12.

[Sơ đồ tuần 1](../evidence/duc-cuong/w01/erd.png) / [Cấu trúc và dữ liệu mẫu](../evidence/duc-cuong/w01/database.png) / [Kết quả kiểm thử](../evidence/duc-cuong/w01/terminal.png) / [Nhật ký psql](../evidence/duc-cuong/w01/psql.txt)
