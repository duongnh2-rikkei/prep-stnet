# CobolLab

Website học code với máy chủ viết bằng GnuCOBOL. Khóa đầu tiên: COBOL cấp tốc, 10 ngày × 3 giờ (30 phần). Ngày 8–10 dạy những gì cần để đọc mã nguồn này.

## Chạy (chỉ cần Docker)

```powershell
docker compose up -d --build
```

Mở http://localhost:8090. Dừng: `docker compose down`. Thêm `-v` sẽ **xóa hết** tiến độ.

## Test

```powershell
docker compose --profile test run --rm --build test
```

Kiểm tra qua HTTP: các trang, 30 ví dụ và đáp án, tiến độ, escape HTML và SQL, giới hạn request, sandbox.
Lệnh này ghi thêm dữ liệu của người học thử vào cơ sở dữ liệu (không ảnh hưởng tiến độ của bạn).

## Cấu trúc

| Đường dẫn | Nội dung |
|---|---|
| `app/*.cob` | Ứng dụng web (CGI): định tuyến, trang, tiến độ, chấm bài, gọi PostgreSQL qua libpq |
| `runner/` | `runner.cob` nhận code, `sandbox.sh` biên dịch và chạy cách ly, `copy/` chứa copybook cho bài học |
| `content/cobol/` | `course.dat` và mỗi phần học một file `.lesson` |
| `static/` | CSS và JavaScript cho trình soạn code |
| `db/schema.sql` | Bảng tiến độ và code đã lưu (chỉ chạy khi volume còn trống) |

## Sửa hoặc thêm phần học

Thêm một dòng `id|ngày|giờ|tiêu đề|tóm tắt` vào `course.dat` (tối đa 40 phần, ngày 1–99) và tạo `<id>.lesson`
với các mục `@@theory`, `@@sources`, `@@task`, `@@example`, `@@example-stdin`, `@@starter`, `@@solution`,
rồi từng cặp `@@test-in` / `@@test-out`. Build lại: `docker compose up -d --build web`.

Bộ test đang yêu cầu đúng 30 phần. Hiện ứng dụng chỉ có một khóa; thêm khóa mới cần sửa code.

## Giới hạn hiện tại

- Không đăng nhập: tiến độ gắn với cookie của trình duyệt.
- Chỉ chạy ở `localhost`. Chưa sẵn sàng công khai: cần HTTPS, giới hạn tần suất gọi, sandbox mạnh hơn,
  mật khẩu cơ sở dữ liệu riêng (`DB_PASSWORD`) và sao lưu.
- Mỗi request là một tiến trình và một kết nối cơ sở dữ liệu mới (CGI), phù hợp ít người dùng.
