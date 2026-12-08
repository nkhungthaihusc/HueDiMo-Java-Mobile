# HueDiMo

Ứng dụng khám phá Huế gồm [API Spring Boot](backend-spring/) và [ứng dụng Flutter](mobile/). Hướng dẫn dưới đây chạy backend trên máy và mở ứng dụng bằng Android Emulator.

## Chuẩn bị

- JDK 21. Backend dùng Maven Wrapper có sẵn trong repo.
- Flutter SDK đi kèm Dart từ `3.12.2` đến dưới `4.0.0`, Android Studio và một Android Emulator. Dùng `flutter doctor` để kiểm tra bộ công cụ Android.
- Thông tin kết nối PostgreSQL hoặc Supabase đã có schema HueDiMo. Repo chưa có script tạo bảng hoặc dữ liệu mẫu, và backend chạy với `ddl-auto: none`.

## 1. Chạy backend

Mở PowerShell tại thư mục gốc của repo và tạo `.env` từ file mẫu.

```powershell
cd backend-spring
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
```

Mở `.env`, điền `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD` theo thông tin database và đặt hai giá trị ngẫu nhiên khác nhau cho `JWT_SECRET`, `JWT_REFRESH_SECRET`, mỗi giá trị ít nhất 32 byte. Giữ nguyên `SERVER_PORT=8080` và ghi giá trị trực tiếp, không bọc bằng dấu nháy.

Nếu PostgreSQL local chạy không có TLS, thêm `SPRING_DATASOURCE_URL=jdbc:postgresql://localhost:5432/postgres?sslmode=disable` vào `.env` và đổi host, cổng, tên database nếu cần. Chỉ cần điền thông tin AI, email hoặc Supabase Storage khi dùng các tính năng tương ứng.

```powershell
.\mvnw.cmd spring-boot:run
```

Trên macOS/Linux, trong `backend-spring/`, dùng `[ -f .env ] || cp .env.example .env` để tạo file và `sh ./mvnw spring-boot:run` để chạy sau khi đã điền cấu hình.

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
