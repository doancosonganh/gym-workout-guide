# Xây dựng Website tra cứu bài tập và quản lý nhật ký tập luyện Gym

Đồ án Cơ sở ngành CNTT — Hệ thống Web Client–Server (HTML/CSS/JS thuần + Python FastAPI + PostgreSQL), tập trung 3 chức năng cốt lõi: Xác thực & phân quyền, Thư viện bài tập và Nhật ký buổi tập.

## Thành viên & Nhánh làm việc
| STT | Họ và tên                        | MSSV | Nhánh Git | Mảng phụ trách |
| :-: |:---------------------------------| :--- | :--- | :--- |
| 1 | Hoàng Quốc Cường *(Nhóm trưởng)* | 2331540219 | `quoc-cuong-logs` | Khung hệ thống, `.env`, Nhật ký buổi tập (`Transaction`) |
| 2 | Ao Trường Giang                  | 2331540143 | `truong-giang-auth` | Tài khoản, Phân quyền (`User`/`Admin`) & Bảo mật |
| 3 | Nguyễn Đức Cường                 | 2531540116 | `duc-cuong-db` | CSDL PostgreSQL (6 bảng), `Index`, `JSONB`, Thống kê |
| 4 | Võ Duy Cường                     | 2531540020 | `duy-cuong-api` | REST API Thư viện bài tập (Lọc/CRUD) & Lịch tập mẫu |
| 5 | Nguyễn Phùng Phi Huy             | 2531540650 | `phi-huy-frontend` | Giao diện 4 trang Web, CORS, Storage & chống XSS |

## Quy ước nhóm
- Không đẩy `.docx`, `.env` thật, `.idea/` lên GitHub.
- Mỗi thành viên chỉ làm việc trên đúng nhánh và thư mục được phân công.
- Nhóm trưởng tổng hợp tài liệu `.md` và gộp code về `main` mỗi Thứ 7.

## Hướng dẫn chạy trên localhost
1. Sao chép `.env.example` thành `.env` và điền thông tin PostgreSQL.
2. Cài thư viện: `pip install -r backend/requirements.txt`
3. Chạy Backend (cổng `8000`): `uvicorn backend.main:app --reload --port 8000`
4. Chạy Frontend (cổng `5500`): `python -m http.server 5500 --directory frontend`