# Bảng đối chiếu 19 yêu cầu nền tảng Web — Đồ án Web Gym

| STT | Khía cạnh | Yêu cầu nền tảng cốt lõi | Phụ trách chính | Cách áp dụng thực tế trong Web Gym |
| :---: | :--- | :--- | :--- | :--- |
| 1 | 1. Giao tiếp Web | Cấu trúc URL (giao thức, tên miền, cổng, đường dẫn, `?a=1&b=2`, `#muc-con`) | Võ Duy Cường | Lọc bài tập `http://localhost:8000/api/exercises?muscle=chest&level=beginner` và cuộn mục `#huong-dan`. |
| 2 | 1. Giao tiếp Web | Đọc Request và Response dạng chữ (Method, Path, Headers, Body) | Võ Duy Cường | Phân tích cặp HTTP Request/Response của `/api/exercises` và `/api/auth/login` qua DevTools / `curl -v`. |
| 3 | 1. Giao tiếp Web | HTTP Methods cơ bản (`GET`, `POST`, `PUT`/`PATCH`, `DELETE`) | Võ Duy Cường | `GET` xem bài tập, `POST` tạo buổi tập/bài tập, `PUT` cập nhật, `DELETE` xóa nhật ký/bài tập. |
| 4 | 1. Giao tiếp Web | Nhóm Status Codes phổ biến (`200, 201, 204, 301/302, 304, 400, 401, 403, 404, 500`) | Võ Duy Cường | `200` lấy dữ liệu, `201` tạo mới, `204` xóa xong, `400` nhập sai, `401` chưa đăng nhập, `403` thiếu quyền Admin, `404` sai ID. |
| 5 | 2. Trình duyệt | Nơi lưu dữ liệu phía trình duyệt (`Cookie`, `localStorage`, `sessionStorage`) | Nguyễn Phùng Phi Huy | `HttpOnly Cookie` lưu phiên đăng nhập; `localStorage` lưu bộ lọc nhóm cơ; `sessionStorage` lưu nháp buổi tập. |
| 6 | 2. Trình duyệt | Khác nguồn (Origin) và lỗi CORS ở mức quan sát | Nguyễn Phùng Phi Huy | Frontend cổng `5500` gọi Backend cổng `8000` → tái hiện lỗi CORS thật rồi bật `CORSMiddleware` để xử lý. |
| 7 | 3. Cơ sở dữ liệu | Thiết kế bảng, khóa chính (PK) và khóa ngoại (FK) | Nguyễn Đức Cường | Chuẩn hóa 6 bảng (`users`, `muscle_groups`, `exercises`, `workout_plans`, `workout_logs`, `workout_log_items`) nối bằng FK. |
| 8 | 3. Cơ sở dữ liệu | Truy vấn SQL cốt lõi (`SELECT`, `WHERE`, `ORDER BY`, `LIMIT`, `GROUP BY`, `INNER`/`LEFT JOIN`) | Nguyễn Đức Cường | `INNER JOIN` lọc & phân trang bài tập; `LEFT JOIN` + `GROUP BY` thống kê tổng mức tạ theo tuần. |
| 9 | 3. Cơ sở dữ liệu | Ý tưởng về Index (nhanh đọc, tốn ghi) | Nguyễn Đức Cường | Đánh Composite Index trên `exercises(muscle_group_id, level)` và đo `EXPLAIN ANALYZE` (`Seq Scan` → `Index Scan`). |
| 10 | 3. Cơ sở dữ liệu | Ý tưởng Transaction (trọn gói hoặc `ROLLBACK`) | Hoàng Quốc Cường & Nguyễn Đức Cường | `POST /api/workouts/logs` ghi `workout_logs` và `workout_log_items` trong 1 Transaction; dữ liệu sai tự `ROLLBACK`. |
| 11 | 3. Cơ sở dữ liệu | Dữ liệu JSON cạnh bảng SQL (cột cố định vs cột linh hoạt) | Nguyễn Đức Cường | Thông tin cố định lưu cột SQL chuẩn; chi tiết hiệp tập thay đổi số hiệp (`sets_detail`) lưu cột `JSONB`. |
| 12 | 4. Mã hóa & An toàn | Encoding (UTF-8, URL encoding, Base64 — không phải bảo mật) | Ao Trường Giang | Hiển thị tiếng Việt UTF-8, xử lý từ khóa có dấu trên URL và demo Base64 giải ngược được ngay. |
| 13 | 4. Mã hóa & An toàn | Hashing (băm một chiều, đổi 1 ký tự ra kết quả khác hẳn) | Ao Trường Giang | Chạy demo `SHA-256` & `bcrypt` chứng minh tính 1 chiều và hiệu ứng tuyết lở. |
| 14 | 4. Mã hóa & An toàn | Lưu mật khẩu an toàn bằng thư viện sẵn (băm chậm có salt ngẫu nhiên) | Ao Trường Giang | Dùng `bcrypt` băm mật khẩu khi đăng ký, lưu cột `password_hash` (`$2b$...`), không lưu mật khẩu thô. |
| 15 | 4. Mã hóa & An toàn | Encryption (mã hóa có khóa — phân biệt với Encoding & Hashing) | Ao Trường Giang | Dùng `Fernet` (AES) với `ENCRYPTION_KEY` trong `.env` để mã hóa/giải mã cột `health_note_encrypted`. |
| 16 | 4. Mã hóa & An toàn | Chống nối chuỗi trực tiếp vào SQL và HTML (SQLi & XSS) | Ao Trường Giang & Nguyễn Phùng Phi Huy | Backend 100% dùng tham số hóa `%s` chống SQL Injection; Frontend 100% dùng `textContent` chống XSS. |
| 17 | 5. Môi trường & Git | Đường dẫn tệp, `localhost` và số cổng (port) | Hoàng Quốc Cường | Vận hành song song 3 cổng trên `localhost`: Frontend `5500`, Backend `8000`, PostgreSQL `5432`. |
| 18 | 5. Môi trường & Git | Cấu hình bằng file `.env` và đọc log lỗi (dòng lỗi đầu tiên) | Hoàng Quốc Cường | Tách `DB_URL`, `SECRET_KEY`, `ENCRYPTION_KEY` vào `.env` (chặn trong `.gitignore`) và demo đọc dòng lỗi đầu tiên trên Terminal. |
| 19 | 5. Môi trường & Git | Lưu lịch sử bài làm bằng Git (commit nhỏ, `git diff`, quay lại bản cũ) | Hoàng Quốc Cường | 5 thành viên làm việc trên 5 nhánh riêng, commit hằng tuần, thực hành `git diff` và `git checkout`. |