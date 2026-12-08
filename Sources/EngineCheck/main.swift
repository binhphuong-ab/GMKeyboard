import Foundation
import VietEngine

/// Gõ một chuỗi phím (dấu cách = kết thúc từ, "<" = backspace) và trả về văn bản
/// cuối cùng, mô phỏng đúng cách app gửi backspace + chuỗi thay thế.
func simulate(_ keys: String) -> String {
    var engine = VietEngine()
    var screen: [Character] = []
    for k in keys {
        if k == "<" {
            let old = engine.output
            engine.backspace()
            let d = TextDiff(from: old, to: engine.output)
            // App: xoá ký tự trên màn hình rồi sửa phần còn lại nếu cần
            if engine.isEmpty && old.isEmpty { screen.removeLast(); continue }
            screen.removeLast(d.backspaces)
            screen.append(contentsOf: d.insert)
            continue
        }
        let old = engine.output
        if engine.type(k) {
            let d = TextDiff(from: old, to: engine.output)
            screen.removeLast(d.backspaces)
            screen.append(contentsOf: d.insert)
        } else {
            screen.append(k)
        }
    }
    return String(screen)
}

let cases: [(String, String)] = [
    ("tie6ng1 vie6t5", "tiếng việt"),
    ("Vie6t5 Nam", "Việt Nam"),
    ("d9u7o7ng2", "đường"),
    ("ngu7o7i2", "người"),
    ("hoa2", "hòa"),
    ("hoang2", "hoàng"),
    ("toan1", "toán"),
    ("quy1", "quý"),
    ("quo6c1", "quốc"),
    ("giu7a4", "giữa"),
    ("gi2", "gì"),
    ("mu7a", "mưa"),
    ("cu7a3", "cửa"),
    ("hoa8c5", "hoặc"),
    ("khuye6n4", "khuyễn"),
    ("qua1", "quá"),
    ("Thuy1", "Thúy"),
    ("cu7u1", "cứu"),
    ("ye6u", "yêu"),
    ("khoai1", "khoái"),
    ("a11", "a1"),
    ("a66", "a6"),
    ("d99", "d9"),
    ("a10", "a"),
    ("a12", "à"),
    ("D9A6U2", "ĐẦU"),
    ("D9a6u2", "Đầu"),
    ("toan1<", "tóa"),        // backspace làm dấu dịch chỗ
    ("vie6t5<<", "vi"),
    ("2024 la2 na8m", "2024 là năm"),
    ("cha2o ba5n, hello!", "chào bạn, hello!"),
]

var failed = 0
for (input, expected) in cases {
    let got = simulate(input)
    if got == expected {
        print("  ok   \(input) -> \(got)")
    } else {
        failed += 1
        print("  FAIL \(input) -> \(got)  (mong đợi: \(expected))")
    }
}
print(failed == 0 ? "Tất cả đều đạt." : "\(failed) ca lỗi.")
if failed > 0 { exit(1) }
