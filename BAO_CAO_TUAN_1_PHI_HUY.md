# BÁO CÁO CÔNG VIỆC TUẦN 1 -- FRONTEND

**Họ và tên:** Nguyễn Phùng Phi Huy\
**MSSV:** 2531540650\
**Dự án:** Website tra cứu bài tập và quản lý nhật ký tập luyện Gym\
**Nhánh GitHub:** `phi-huy-frontend`\
**Phần phụ trách:** Frontend

## 1. Mục tiêu công việc

-   Chuẩn bị môi trường lập trình phục vụ phát triển Frontend.
-   Tạo trang `index.html` giới thiệu thư viện bài tập Gym.
-   Hiển thị thử tối đa hai video hướng dẫn từ thư mục `assets/videos`.
-   Chạy thử website bằng máy chủ HTTP tại cổng `5500`.
-   Kiểm tra kết quả tải trang và tài nguyên trong Developer Tools
    (Network).

## 2. Cấu trúc thư mục dự kiến

``` text
frontend/
├── index.html
├── assets/
│   ├── images/
│   └── videos/
├── css/
└── js/
```

## 3. Hướng dẫn chạy thử

Mở Terminal tại thư mục gốc của dự án và chạy:

``` bash
python -m http.server 5500 --directory frontend
```

Sau đó mở trình duyệt tại:

``` text
http://127.0.0.1:5500/index.html
```

Để kiểm tra tải trang:

1.  Nhấn `F12` để mở Developer Tools.
2.  Chọn tab **Network**.
3.  Tải lại trang bằng `Ctrl + R`.
4.  Kiểm tra yêu cầu tải `index.html` có trạng thái thành công (thường
    là `200`).
5.  Kiểm tra video có thể tải và phát được.

## 4. Kiểm tra video

Trang `index.html` được viết để tìm tối đa hai tệp video có định dạng
MP4, WEBM hoặc OGG trong thư mục `assets/videos`.

**Lưu ý:** Cần bảo đảm thư mục `frontend/assets/videos/` có video thực
tế. Nếu chưa có video hoặc máy chủ không hỗ trợ liệt kê thư mục, cần bổ
sung video và cập nhật đường dẫn video trong mã HTML trước khi chụp minh
chứng.

## 5. Minh chứng cần nộp

Lưu ảnh chụp màn hình vào thư mục:

``` text
evidence/phi-huy/w01/
```

Các ảnh cần có:

-   `01-trang-chu.png`: Trang `index.html` mở tại địa chỉ
    `127.0.0.1:5500/index.html`.
-   `02-network.png`: Tab Network thể hiện trang và tài nguyên tải thành
    công.

## 6. Checklist hoàn thành

-   [ ] Đã cài Python và công cụ lập trình.
-   [ ] Đã thêm `index.html` vào thư mục `frontend/` trên nhánh
    `phi-huy-frontend`.
-   [ ] Đã kiểm tra thư mục `assets/videos/` có ít nhất hai video phù
    hợp.
-   [ ] Đã chạy website tại cổng `5500`.
-   [ ] Đã kiểm tra trang và video hoạt động.
-   [ ] Đã chụp hai ảnh minh chứng và lưu đúng thư mục
    `evidence/phi-huy/w01/`.
-   [ ] Đã commit các thay đổi lên nhánh `phi-huy-frontend`.

## 7. Ghi chú

Chỉ đánh dấu các mục checklist sau khi đã thực hiện và kiểm tra thực tế.
Không đưa mật khẩu, khóa bí mật hoặc tệp `.env` chứa thông tin đăng nhập
lên GitHub.
