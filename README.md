# EventPass Soát vé (Flutter)

App Android/iOS cho người soát vé tại cổng, dùng chung backend với website EventPass (`booking-ticket-system`).
Chỉ tài khoản `CHECKER` do quản trị viên cấp đăng nhập được.

- Quét mã QR bằng camera, hoặc nhập mã tay / máy quét rời. Không cần chọn sự kiện: sự kiện nằm trong mã QR.
- Xem sự kiện, thông tin chủ vé và số CCCD để đối chiếu, rồi xác nhận check-in.
- Báo rõ vé đã dùng, vé đã hủy, mã không hợp lệ và lỗi mất mạng.
- Lịch sử các vé bạn đã soát.

Server chỉ nhận vé của sự kiện đang diễn ra: từ 12 giờ trước giờ bắt đầu đến khi kết thúc. App cần có mạng để soát vé.

## Chạy thử

Cần Flutter bản stable 3.38 trở lên. Nên dùng điện thoại thật để thử camera.

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Mặc định app gọi **server thật** tại `https://eventpass.ap.vn`. Dùng backend trên máy bạn:

```bash
flutter run --dart-define-from-file=env/local.json
```

`env/local.json` dùng `10.0.2.2` (máy ảo Android); điện thoại thật thì đổi thành IP LAN của máy tính.

## Phát hành

Android: ghi `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`; file này đã nằm trong `.gitignore`)
rồi chạy `flutter build appbundle`. iOS: `flutter build ipa` trên macOS.

Mã app là `vn.ap.eventpass.checker`. Muốn đổi thì đổi **trước** lần đưa lên cửa hàng đầu tiên.
