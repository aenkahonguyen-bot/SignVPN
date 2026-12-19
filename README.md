# SignVPN — VPN Mỹ, chọn tiểu bang là tự kết nối

Tên hiển thị của app là **SignVPN** (header trong app, tên dưới icon iOS qua `CFBundleDisplayName`,
tên cấu hình VPN trong iOS Settings và artifact IPA). Thư mục project, Xcode target/scheme và
bundle ID nội bộ vẫn giữ `VPNMyFree` / `com.hoang.vpnmyfree` để không phá scheme build,
chữ ký và config đã lưu trong Keychain.

## Giao diện SignVPN
- Màu chủ đạo **xanh dương và trắng gradient** (xanh đậm → xanh dương → xanh da trời → trắng).
- UI **bo tròn lớn** (thẻ kính glassmorphism bo góc 28, nút capsule gradient xanh phát sáng).
- Phong cách **công nghệ mạng**: nền lưới grid, nút node mạng phát sáng nối nhau như bản đồ kết nối,
  quầng sáng cyan, vòng orbit quanh logo khiên SignVPN ở trên cùng, thẻ tiểu bang kính mờ đổ bóng mềm.
- Toàn bộ giao diện tiếng Việt: màn hình chính, hướng dẫn lấy config, nhập config, chi tiết config.

App iOS SwiftUI. Màn hình chính có lưới tiểu bang/thành phố Mỹ:
California/Los Angeles, New York, Texas/Dallas, Illinois/Chicago, Florida/Miami, Washington/Seattle,
Georgia/Atlanta, Virginia/Ashburn, Arizona/Phoenix, Colorado/Denver, Oregon/Portland, New Jersey/Newark.

## Luồng chọn tiểu bang
- Chạm vào một tiểu bang:
  - **Đã có config** gắn thẻ/khớp tiểu bang đó → app tự chọn config và gọi `NETunnelProviderManager`
    để kết nối ngay, hiển thị trạng thái thật (đang kết nối / đã kết nối / lỗi).
  - **Chưa có config** → mở sheet hướng dẫn lấy config miễn phí đúng tiểu bang đó (link Windscribe/Proton)
    kèm nút nhập config. Nhập xong app tự gắn thẻ tiểu bang, tự chọn và thử kết nối luôn.
- Nhập config bằng file `.conf` hoặc dán nội dung; chọn nhà cung cấp + tiểu bang khi nhập,
  hoặc đổi thẻ tiểu bang trong màn hình chi tiết config. App cũng tự đoán tiểu bang từ tên/endpoint.
- Config lưu trong Keychain; PrivateKey luôn che trên giao diện.
- Khi kết nối, app chỉ truyền `configID` cho Packet Tunnel extension qua `providerConfiguration`,
  không nhét PrivateKey vào đó; extension cần đọc config gốc từ Keychain/App Group dùng chung.

## Tính khả dụng theo nhà cung cấp (nói thật)
- **Windscribe Free**: xác nhận email được 10GB/tháng, Config Generator cho chọn một số thành phố Mỹ
  (Los Angeles, New York, Dallas, Chicago, Miami, Seattle, Atlanta...). Danh sách có thể thay đổi theo thời gian,
  kiểm tra trong tài khoản của bạn.
- **Proton VPN Free**: không giới hạn dung lượng nhưng **không chọn được tiểu bang/thành phố** — hãng tự cấp server.
- **PrivadoVPN Free**: 10GB/tháng, chọn được 4 thành phố Mỹ trong app của hãng; app này chỉ nhập được
  nếu tài khoản của bạn xuất được file config WireGuard.

## Giới hạn thật — đọc kỹ
- **Không thể nhúng sẵn tài khoản/khóa Proton/Windscribe dùng chung vào app.** Mỗi config WireGuard gắn với
  tài khoản và khóa riêng của từng người; nhúng khóa dùng chung là vi phạm điều khoản hãng và khóa sẽ bị thu hồi.
  Vì vậy lần đầu ở mỗi tiểu bang, bạn tải config miễn phí bằng tài khoản của mình rồi nhập vào app;
  từ lần sau chạm tiểu bang là tự kết nối.
- Tunnel VPN thật cần NetworkExtension entitlement `com.apple.developer.networking.networkextension`
  (packet-tunnel-provider), App Group và **ký bằng Apple Developer account**.
- IPA unsigned build bằng GitHub Actions **không kích hoạt được tunnel VPN**; chỉ xem giao diện/quản lý config.
  App sẽ báo lỗi rõ ràng thay vì giả vờ đã kết nối.
- Target `PacketTunnel` là khung code dùng WireGuardKit; cần thêm Swift Package
  https://github.com/WireGuard/wireguard-apple, bật App Group + NetworkExtension capability,
  chia sẻ Keychain access group giữa app và extension, rồi ký chính thức trước khi chạy thật.
  Bundle ID extension mặc định trong code: `com.hoang.vpnmyfree.PacketTunnel` (đổi theo target thật của bạn).

## Lấy config miễn phí theo tiểu bang
### Windscribe Free (chọn được thành phố)
1. Đăng ký windscribe.com, xác nhận email (10GB/tháng).
2. My Account → Config Generator → WireGuard → chọn thành phố Mỹ mong muốn → Generate / Download `.conf`.
3. Trong SignVPN chạm đúng tiểu bang đó → Nhập config → chọn file. App tự kết nối.

### Proton VPN Free (không chọn tiểu bang)
1. Đăng ký protonvpn.com, đăng nhập account.protonvpn.com.
2. Downloads → WireGuard configuration → tạo/tải `.conf` cho server Mỹ được cấp.
3. Nhập vào SignVPN và gắn thẻ tiểu bang theo server thực tế nếu biết.

## Build IPA unsigned
Push thư mục này lên repo GitHub của bạn, workflow `.github/workflows/build-ipa.yml` chạy `macos-latest`,
build app target không ký và đóng gói `SignVPN-unsigned.ipa` (artifact `SignVPN-unsigned-ipa`).
Muốn VPN chạy thật: mở Xcode, thêm WireGuardKit, bật capabilities, ký bằng Apple Developer account rồi build lên máy thật.

## Engine WireGuard thật (PacketTunnel + WireGuardKit)

- `project.yml` (XcodeGen) sinh project gồm app `VPNMyFree`, app-extension `PacketTunnel`
  (bundle `com.hoang.vpnmyfree.PacketTunnel`), legacy target `WireGuardGoBridgeiOS`
  chạy `make` trong `Sources/WireGuardKitGo` của wireguard-apple (cần Go), và SPM
  package WireGuardKit từ https://github.com/WireGuard/wireguard-apple (branch master).
- App ghi config WireGuard `.conf` gốc vào App Group `group.com.hoang.vpnmyfree`
  (key `signvpn.activeWireGuardConfig`) trước khi `startVPNTunnel`;
  extension đọc, parse bằng type WireGuardKit và `WireGuardAdapter.start(...)`.
- Entitlements app + extension: NetworkExtension `packet-tunnel-provider`,
  App Group, keychain access group.
- CI phải: `brew install xcodegen go`, `xcodegen generate`, resolve packages, rồi build.
  File workflow trong repo do người dùng tự dán (Muse không ghi được `.github/workflows/*`).
- Giới hạn: IPA unsigned / ký free Apple ID không có NetworkExtension entitlement
  nên iOS chặn bật tunnel. Tunnel thật cần Apple Developer Program, bật capability
  Network Extensions + App Groups cho cả hai bundle ID, ký đúng provisioning profile.
  Config VPN Gate/OpenVPN không chạy qua engine WireGuard này.
