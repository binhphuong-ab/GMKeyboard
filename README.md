# GMKeyboard VNI

Bộ gõ tiếng Việt tối giản cho macOS, chạy trên menu bar.
Chỉ có **kiểu gõ VNI** và **bảng mã Unicode** (dựng sẵn). Không có cửa sổ cài đặt, không gõ tắt, không quảng cáo.

- File chạy khoảng 165 KB, dùng khoảng 12 MB RAM (phần lớn là chi phí nền của AppKit).
- Viết bằng Swift thuần, build bằng SwiftPM. Chỉ cần **Command Line Tools**, không cần Xcode.
- Yêu cầu macOS 13 trở lên.

Viết lại từ đầu, lấy cảm hứng từ [xkey](https://github.com/xmannv/xkey) (MIT). Phát hành theo [giấy phép MIT](LICENSE).

---

## 1. Cài đặt

```bash
git clone https://github.com/binhphuong-ab/GMKeyboard.git
cd GMKeyboard
./build.sh
cp -R "build/GMKeyboard VNI.app" /Applications/
open "/Applications/GMKeyboard VNI.app"
```

Sau đó cấp quyền: *System Settings → Privacy & Security → Accessibility* → bật **GMKeyboard VNI**.
App tự nhận quyền trong vòng 2 giây, không cần mở lại.

> ⚠️ Tắt các bộ gõ khác (EVKey, Unikey, OpenKey, xkey…) trước khi dùng. Hai bộ gõ cùng bắt phím thì dấu sẽ bị xử lý hai lần.

### Lệnh hay dùng

| Việc | Lệnh |
|---|---|
| Build `.app` | `./build.sh` → `build/GMKeyboard VNI.app` |
| Cài lại & chạy | `pkill -x GMKeyboard; rm -rf "/Applications/GMKeyboard VNI.app" && cp -R "build/GMKeyboard VNI.app" /Applications/ && open "/Applications/GMKeyboard VNI.app"` |
| Chạy kiểm thử engine | `swift run EngineCheck` |
| Vẽ lại icon | `swift Tools/make_icon.swift Resources nib && iconutil -c icns Resources/AppIcon.iconset -o Resources/AppIcon.icns` |

### Menu bar

- Chữ trên menu bar: `VNI` (đang gõ tiếng Việt) / `EN` (đã tắt) / `⚠︎` (chưa có quyền Trợ năng).
- Menu gồm: cấp quyền Trợ năng (chỉ hiện khi thiếu quyền), Bật gõ tiếng Việt, Kiểu gõ: VNI và Bảng mã: Unicode
  (hai dòng này chỉ để xem), Khởi động cùng máy, Thoát.

---

## 2. Bảng phím VNI

| Phím | Tác dụng | Ví dụ |
|---|---|---|
| `1` `2` `3` `4` `5` | sắc, huyền, hỏi, ngã, nặng | `vie6t5` → `việt` |
| `0` | xoá dấu thanh | `a10` → `a` |
| `6` | â ê ô | `tie6ng1` → `tiếng` |
| `7` | ơ ư (cặp `uo` → `ươ`) | `ngu7o7i2` → `người` |
| `8` | ă | `na8m` → `năm` |
| `9` | đ (chỉ với `d` đầu từ) | `d9u7o7ng2` → `đường` |

- **Gõ lặp phím để huỷ**: `a11` → `a1`, `a66` → `a6`, `d99` → `d9`. Khi huỷ, dấu bị gỡ và phím được thêm vào như chữ thường.
- Chữ số chỉ là phím dấu khi đang có từ. Gõ số ở đầu từ thì ra số bình thường (`2024`).

---

## 3. Cấu trúc mã nguồn

```
Package.swift                      SwiftPM: 1 thư viện + 2 executable
Sources/
  VietEngine/VietEngine.swift      Engine gõ VNI thuần Swift, KHÔNG phụ thuộc AppKit → dễ test
  GMKeyboard/
    main.swift                     Khởi tạo NSApplication (.accessory = không có icon Dock)
    AppDelegate.swift              Menu bar, khởi động cùng máy, quyền Trợ năng
    KeyboardController.swift       CGEventTap: bắt phím → engine → gửi backspace + chuỗi Unicode
  EngineCheck/main.swift           Bộ kiểm thử engine (thay XCTest vì không bắt buộc có Xcode)
Tools/make_icon.swift              Vẽ icon bằng code (ngòi bút máy, nền xanh lá đậm)
Resources/AppIcon.icns             Icon đã đóng gói (build.sh copy vào bundle)
Resources/preview.png              Ảnh xem trước icon 1024px
build.sh                           Build release, tạo bundle .app, Info.plist, ký ad-hoc
```

---

## 4. Engine (`VietEngine`)

### Mô hình dữ liệu

Engine giữ **trạng thái của từ đang gõ**, không giữ chuỗi phím thô:

- `letters: [Letter]`: mỗi chữ gồm `base` (chữ thường không dấu: `a`, `d`, `1`…), `upper` (viết hoa) và
  `mark` (`.hat` â ê ô, `.breve` ă, `.horn` ơ ư, `.stroke` đ).
- `tone: Tone`: **một** dấu thanh cho cả từ (sắc, huyền, hỏi, ngã, nặng). Vị trí đặt dấu được tính lại mỗi lần vẽ.

Mỗi phím: `type(ch)` cập nhật trạng thái → `output` vẽ lại cả từ.
Phần điều khiển so sánh chuỗi cũ và mới bằng `TextDiff(from:to:)` để biết cần xoá bao nhiêu ký tự và gõ thêm gì.

`type()` trả về `false` khi ký tự không thuộc về từ (dấu cách, dấu câu…). Lúc đó engine tự `reset()`
và phím được để nguyên cho hệ thống.

### Vị trí dấu thanh (`tonePosition()`)

1. Lấy **cụm nguyên âm chính**. Bỏ qua `u` sau `q` (`quý`) và `i` sau `g` khi sau nó còn nguyên âm (`giữa`; còn `gì` thì giữ `i`).
2. Có `ơ` → đặt trên `ơ` (`người`).
3. Có chữ mang dấu phụ (â ê ô ă ư) → đặt trên chữ có dấu phụ **cuối cùng** (`tiếng`, `cứu`).
4. Cụm 1 nguyên âm → đặt trên nguyên âm đó. Cụm 3 nguyên âm → nguyên âm giữa (`khoái`).
5. Cụm 2 nguyên âm: có phụ âm cuối → nguyên âm sau (`toán`, `hoàng`); không có → nguyên âm trước.
   Đây là **kiểu cũ** (`hòa`, `thủy`, `khỏe`).

> Muốn chuyển sang **kiểu mới** (`hoà`, `thuỷ`, `khoẻ`): ở bước 5, khi không có phụ âm cuối mà cụm là
> `oa`, `oe`, `uy` thì trả về nguyên âm sau. Nhớ cập nhật các ca kiểm thử tương ứng.

### Xoá lùi (Backspace)

`backspace()` bỏ chữ cuối. Nếu chữ bị xoá **đang mang dấu thanh**, hoặc từ không còn nguyên âm, thì dấu thanh bị bỏ
(`việt` ⌫⌫ → `vi`). Vị trí dấu có thể dịch chuyển sau khi xoá (`toán` ⌫ → `tóa`), nên controller cũng tính diff khi xoá lùi.

### Giới hạn đã biết

- Không kiểm tra chính tả, không gõ tắt (macro), không có bảng mã khác ngoài Unicode dựng sẵn.
- Không xử lý trường hợp đặc biệt `thuở` / `huơ` (gõ `uo7` luôn ra `ươ`).

---

## 5. Bắt phím và gửi ký tự (`KeyboardController`)

### Luồng xử lý

1. `CGEvent.tapCreate(.cgSessionEventTap, .headInsertEventTap, .defaultTap)` nghe các sự kiện
   `keyDown`, `keyUp` và nhấn chuột. Run loop source được gắn vào main run loop.
2. Sự kiện do chính app gửi ra được đánh dấu `eventSourceUserData = 0x474D4B42` ("GMKB") và được bỏ qua để không xử lý lặp.
3. Các trường hợp **kết thúc từ** (`engine.reset()`): nhấn chuột; phím có ⌘, ⌃ hoặc ⌥; Return, Tab, Esc, phím mũi tên,
   Home/End, PgUp/PgDn, Forward Delete; ký tự không phải chữ; đổi ứng dụng (`didActivateApplicationNotification`).
4. Ký tự được lấy bằng `keyboardGetUnicodeString`, nên đã tính đến Shift, Caps Lock và bố cục bàn phím.
5. Nếu diff chỉ là "gõ thêm đúng ký tự đó" thì **để nguyên sự kiện gốc** (tương thích tốt nhất với các app).
   Ngược lại: chặn phím gốc (`return nil`), gửi N lần Backspace (keycode 51) rồi gửi chuỗi Unicode
   bằng `keyboardSetUnicodeString`. Tất cả gửi qua `tapPostEvent(proxy)` để giữ đúng thứ tự.
6. Khi tap bị macOS tắt (`tapDisabledByTimeout` / `ByUserInput`), app bật lại ngay.

### ⚠️ Bài học: lỗi mất chữ khi gõ nhanh (đã sửa)

**Triệu chứng:** gõ nhanh thì mất chữ, gõ chậm thì không lỗi.

**Nguyên nhân:** ban đầu chuỗi Unicode được gửi bằng **keycode 0, tức phím A**. Khi gõ nhanh, người dùng
vẫn còn giữ phím `a` lúc nhấn phím dấu. macOS coi sự kiện gửi vào là "giữ phím A lặp lại", và cơ chế nhấn giữ
để chọn dấu (press-and-hold) nuốt mất ký tự.

**Cách sửa:** theo dõi các phím vật lý đang được giữ (`heldKeys`, cập nhật qua `keyDown`/`keyUp`) và gửi chuỗi Unicode
bằng một **phím mang** không ai giữ khi gõ: `carrierKeys = [50 (`), 42 (\), 10 (§)]`, chọn phím đầu tiên đang không bị giữ.

→ **Đừng đổi phím mang về một phím chữ cái** (nhất là a, e, o, u, i, y).

### Nếu gặp lỗi ở một app cụ thể

Cách "xoá rồi gõ lại" có thể lỗi ở một số app (ô địa chỉ có gợi ý tự động của Chrome/Safari, Spotlight, Terminal,
app Electron…). [xkey](https://github.com/xmannv/xkey) xử lý các trường hợp này bằng nhiều chiến lược,
có thể tham khảo trong `XKey/EventHandling/` của dự án đó:

- `CharacterInjector.swift`: chèn độ trễ nhỏ (`usleep`) giữa backspace và text theo từng loại app; Shift+← để chọn rồi gõ đè;
  Forward Delete trước khi xoá để bỏ gợi ý tự động.
- `AdvancedInjectionMethods.swift`: sửa văn bản trực tiếp qua Accessibility API (AX), cách dùng cho Spotlight/Firefox.

Hướng mở rộng gợi ý: lấy `NSWorkspace.shared.frontmostApplication?.bundleIdentifier` rồi chọn chiến lược gửi theo app.

---

## 6. Quyền Trợ năng, ký mã và khởi động cùng máy

### Quyền Trợ năng (Accessibility)

- Cần quyền này để `CGEventTap` được sửa sự kiện bàn phím. Lúc khởi động, app gọi `AXIsProcessTrustedWithOptions(prompt: true)`.
  Nếu chưa có quyền, app thử lại mỗi 2 giây và tự chạy khi được cấp, không cần mở lại app.
- ⚠️ **App được ký ad-hoc** (`codesign --sign -`). macOS gắn quyền Trợ năng với mã băm (cdhash) của bản build,
  nên **sau mỗi lần build và cài lại, phải tắt rồi bật lại GMKeyboard VNI** trong
  *System Settings → Privacy & Security → Accessibility*. Nếu vẫn không được: xoá khỏi danh sách bằng nút **−** rồi mở lại app.
- Cách khắc phục lâu dài: ký bằng một chứng chỉ cố định, ví dụ chứng chỉ tự ký "Code Signing" tạo trong Keychain Access,
  rồi đổi `codesign --sign -` trong `build.sh` thành `codesign --sign "Tên chứng chỉ"`. Khi đó quyền sẽ được giữ qua các lần build.
- Ô nhập mật khẩu (Secure Input) chặn mọi event tap. Đây là hành vi đúng của macOS: không gõ tiếng Việt được trong ô mật khẩu.

### Khởi động cùng máy

- Dùng `SMAppService.mainApp` (macOS 13+). Ở **lần chạy đầu tiên**, app tự đăng ký
  (cờ `didSetUpLaunchAtLogin` trong `UserDefaults`, domain `local.gmkeyboard.vni`). Sau đó app làm theo lựa chọn trong menu.
- App phải nằm ở **`/Applications/GMKeyboard VNI.app`**, vì mục đăng nhập trỏ tới đường dẫn này.
- Kiểm tra trạng thái: `sfltool dumpbtm | grep -A8 "Name: GMKeyboard VNI"`.
- Đặt lại lần chạy đầu: `defaults delete local.gmkeyboard.vni`.

### Bundle

`build.sh` tự tạo `Info.plist` với `CFBundleIdentifier = local.gmkeyboard.vni`, `LSUIElement = true` (không có icon Dock),
`CFBundleIconFile = AppIcon`. Muốn đổi phiên bản: sửa `CFBundleShortVersionString` / `CFBundleVersion` trong `build.sh`.

---

## 7. Kiểm thử

`swift run EngineCheck` chạy khoảng 30 ca. Hàm `simulate()` mô phỏng đúng cách app gửi backspace và chuỗi thay thế
lên "màn hình". Trong chuỗi đầu vào: dấu cách là kết thúc từ, `<` là Backspace.

Thêm ca mới vào mảng `cases` trong `Sources/EngineCheck/main.swift`:

```swift
("ngu7o7i2", "người"),
("toan1<", "tóa"),      // backspace làm dấu dịch chỗ
```

Chương trình thoát với mã 1 nếu có ca lỗi, nên dùng được trong CI. Phần `KeyboardController` (event tap) chưa có test tự động;
cần thử tay trong các app thật (Notes, Safari, Chrome, Messenger, Terminal…), cả **gõ nhanh** lẫn gõ chậm.

---

## 8. Icon

Vẽ hoàn toàn bằng AppKit trong `Tools/make_icon.swift` theo lưới 1024px của macOS
(thân icon 824×824, bo góc 185). Có 3 phương án: `nib` (đang dùng: ngòi bút máy vàng, nền xanh lá
`#1E6B4C` → `#0A2E21`), `pencil`, `quill`. Lệnh `swift Tools/make_icon.swift <thư-mục> compare` vẽ cả 3 cạnh nhau để so sánh.
Sau khi đổi icon phải build và cài lại app, rồi có thể phải bật lại quyền Trợ năng (xem mục 6).

---

## 9. Ý tưởng phát triển tiếp

- Phím tắt bật/tắt tiếng Việt (ví dụ ⌃⇧, ⌥Z): bắt trong `KeyboardController.handle` trước khi đưa vào engine.
- Tuỳ chọn kiểu đặt dấu mới (`hoà`) / cũ (`hòa`).
- Nhớ bật/tắt tiếng Việt riêng cho từng app.
- Chiến lược gửi ký tự riêng theo app (xem mục 5).
- Ký mã bằng chứng chỉ cố định để không mất quyền Trợ năng sau mỗi lần build (xem mục 6).

---

## Giấy phép

[MIT](LICENSE) © 2026 Nguyen Binh Phuong. Bạn được tự do dùng, sửa, phân phối lại, kể cả cho mục đích thương mại,
miễn là giữ lại thông báo bản quyền và giấy phép.
