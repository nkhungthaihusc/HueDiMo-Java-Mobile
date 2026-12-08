# HueDiMo

Ứng dụng khám phá Huế gồm [API Spring Boot](backend-spring/) và [ứng dụng Flutter](mobile/). Hướng dẫn dưới đây chạy backend trên máy và mở ứng dụng bằng Android Emulator.

## Chuẩn bị

- JDK 21. Backend dùng Maven Wrapper có sẵn trong repo.
- Flutter SDK đi kèm Dart từ `3.12.2` đến dưới `4.0.0`, Android Studio và một Android Emulator. Dùng `flutter doctor` để kiểm tra bộ công cụ Android.
- Thông tin kết nối PostgreSQL hoặc Supabase đã có schema HueDiMo. Repo chưa có script tạo bảng hoặc dữ liệu mẫu, và backend chạy với `ddl-auto: none`.

## 1. Chạy backend

### Tạo file `.env`

Mở PowerShell tại thư mục gốc của repo và sao chép [file mẫu](backend-spring/.env.example).

```powershell
cd backend-spring
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
```

Trên macOS/Linux, chạy `cd backend-spring` rồi `[ -f .env ] || cp .env.example .env`.

Mở `backend-spring/.env`, giữ `SERVER_PORT=8080` và sửa giá trị sau dấu `=` trên từng dòng. Ghi giá trị trực tiếp, bỏ dấu nháy. Giữ mật khẩu và khóa trong `.env` trên máy.

### Điền thông tin database

Nếu dùng Supabase, mở dự án trong Dashboard và chọn **Connect → Session pooler**. Chuỗi kết nối có dạng `postgresql://postgres.PROJECT_REF:MAT_KHAU@POOLER_HOST:5432/postgres`. Lấy giá trị cho từng biến từ chuỗi của dự án bạn theo bảng dưới đây. Nếu dùng database chung của nhóm, lấy thông tin truy cập database phát triển từ người quản lý dự án. [Hướng dẫn kết nối Supabase](https://supabase.com/docs/guides/database/connecting-to-postgres)

| Biến | PostgreSQL trên máy | Supabase Session pooler |
| --- | --- | --- |
| `DB_HOST` | `localhost` | Tên máy chủ pooler, nằm sau `@` và trước dấu `:` của cổng |
| `DB_PORT` | `5432` hoặc cổng bạn đã đặt | Cổng trong chuỗi kết nối, thường là `5432` |
| `DB_NAME` | Tên database đã có bảng HueDiMo | Tên database sau dấu `/` cuối chuỗi, thường là `postgres` |
| `DB_USER` | Tên tài khoản PostgreSQL, thường là `postgres` | Sao chép đầy đủ tên tài khoản trước dấu `:` đầu tiên sau `postgresql://`, thường có dạng `postgres.<project-ref>` |
| `DB_PASSWORD` | Mật khẩu của tài khoản PostgreSQL | Mật khẩu database tương ứng với tài khoản trong `DB_USER` |

Nếu PostgreSQL trên máy chạy không có TLS, thêm dòng sau vào `.env` và thay host, cổng hoặc tên database nếu cấu hình của bạn khác ví dụ.

```dotenv
SPRING_DATASOURCE_URL=jdbc:postgresql://localhost:5432/postgres?sslmode=disable
```

Với Supabase, giữ dòng `SPRING_DATASOURCE_URL` ở dạng chú thích như trong file mẫu để Spring tự ghép URL từ các biến `DB_*` và bật TLS.

### Tạo hai khóa JWT

`JWT_SECRET` ký token đăng nhập, còn `JWT_REFRESH_SECRET` ký token dùng để gia hạn phiên. Tạo hai giá trị ngẫu nhiên khác nhau, mỗi giá trị ít nhất 32 byte. Đoạn PowerShell sau in hai dòng để thay vào hai dòng tương ứng trong `.env`.

```powershell
$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
foreach ($name in 'JWT_SECRET', 'JWT_REFRESH_SECRET') {
    $bytes = New-Object byte[] 32
    $rng.GetBytes($bytes)
    "$name=$([Convert]::ToBase64String($bytes))"
}
$rng.Dispose()
```

Trên macOS/Linux, chạy `openssl rand -base64 32` hai lần và dán mỗi kết quả vào một biến.

### Điền thêm khi dùng các tính năng sau

| Tính năng | Biến cần điền |
| --- | --- |
| Gửi OTP qua email | `MAIL_HOST` và `MAIL_PORT` lấy từ nhà cung cấp SMTP. `MAIL_USERNAME` là địa chỉ gửi, `MAIL_PASSWORD` là mật khẩu SMTP. Với Gmail, giữ `smtp.gmail.com:587`, bật xác minh hai bước và điền mật khẩu ứng dụng. [Hướng dẫn Gmail](https://support.google.com/mail/answer/185833) |
| Tạo lịch trình bằng AI | `GEMINI_API_KEY` lấy từ Google AI Studio, `GEMINI_MODEL` là mã model hỗ trợ `generateContent` trong dự án của bạn. [Hướng dẫn lấy khóa Gemini](https://ai.google.dev/gemini-api/docs/api-key) |
| Tải ảnh lên Supabase Storage | `SUPABASE_URL` là Project URL trong **Connect**. Lấy khóa `service_role` ở **Settings → API Keys** để điền `SUPABASE_SERVICE_ROLE_KEY`. Dùng bucket `huedimo-media` ở chế độ public để app đọc được ảnh qua URL backend trả về. [Hướng dẫn khóa Supabase](https://supabase.com/docs/guides/getting-started/api-keys) |
| Tra địa chỉ từ tọa độ | `GEOCODING_REVERSE_URL` là URL endpoint reverse geocoding tương thích Nominatim. |
| Gọi API từ trình duyệt | `APP_CORS_ALLOWED_ORIGINS` là danh sách origin được phép, cách nhau bằng dấu phẩy. Ví dụ `http://localhost:3000,http://localhost:5173`. |

Có thể giữ `OPENCODE_ZEN_API_KEY` và `SUPABASE_ANON_KEY` trống khi chạy backend hiện tại.

### Khởi động backend

```powershell
.\mvnw.cmd spring-boot:run
```

Trên macOS/Linux, chạy `sh ./mvnw spring-boot:run` trong `backend-spring/`.

Mở `http://localhost:8080/swagger-ui/index.html` để xem API. Thử `http://localhost:8080/api/places` để kiểm tra kết nối database.

## 2. Chạy ứng dụng Flutter

Khởi động một máy ảo từ **Device Manager** trong Android Studio. Mở terminal thứ hai tại thư mục gốc của repo.

```sh
cd mobile
flutter pub get
flutter devices
flutter run -d emulator-5554
```

Thay `emulator-5554` bằng ID Android hiển thị trong `flutter devices`. App trên Android Emulator tự gọi backend tại `http://10.0.2.2:8080`.

Nếu dùng điện thoại Android thật, kết nối điện thoại và máy chạy backend vào cùng mạng Wi-Fi. Chọn điện thoại khi chạy lệnh sau và thay `192.168.1.10` bằng IP LAN của máy chạy backend.

```sh
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8080
```
