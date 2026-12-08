// VietEngine — bộ gõ tiếng Việt tối giản, kiểu gõ VNI, xuất Unicode dựng sẵn.
//
// Ý tưởng: giữ trạng thái của từ đang gõ (danh sách chữ cái + dấu thanh),
// mỗi phím sẽ cập nhật trạng thái rồi "vẽ" lại cả từ. Phần điều khiển bàn phím
// so sánh chuỗi cũ / mới để biết cần xoá bao nhiêu ký tự và gõ thêm gì.

/// Dấu phụ trên chữ cái.
enum Mark: Equatable {
    case none
    case hat     // â ê ô
    case breve   // ă
    case horn    // ơ ư
    case stroke  // đ
}

/// Dấu thanh.
enum Tone: Int {
    case none = 0, acute, grave, hook, tilde, dot   // sắc huyền hỏi ngã nặng
}

struct Letter {
    var base: Character     // chữ thường, chưa dấu: a, e, d, 1...
    var upper: Bool
    var mark: Mark = .none

    var isVowel: Bool { VietEngine.vowels.contains(base) }
}

public struct VietEngine {
    static let vowels: Set<Character> = ["a", "e", "i", "o", "u", "y"]

    private(set) var letters: [Letter] = []
    private(set) var tone: Tone = .none

    public init() {}

    public var isEmpty: Bool { letters.isEmpty }

    /// Kết thúc từ hiện tại (khi gõ dấu cách, Enter, click chuột...).
    public mutating func reset() {
        letters.removeAll()
        tone = .none
    }

    /// Chuỗi hiển thị của từ đang gõ.
    public var output: String { render() }

    /// Xử lý một ký tự. Trả về false nếu ký tự không thuộc về từ
    /// (dấu câu, khoảng trắng...) — khi đó engine đã tự reset, phím được để nguyên.
    @discardableResult
    public mutating func type(_ ch: Character) -> Bool {
        let lower = Character(ch.lowercased())
        let upper = ch != lower
        let isLetter = lower.isASCII && lower.isLetter
        let isDigit = lower.isASCII && lower.isNumber

        // Chữ số chỉ là phím dấu khi đang có từ ("2024" vẫn ra số).
        guard isLetter || (isDigit && !letters.isEmpty) else {
            reset()
            return false
        }

        if !applyRule(lower, upper: upper) {
            letters.append(Letter(base: lower, upper: upper))
        }
        return true
    }

    /// Xoá lùi một ký tự trong từ.
    public mutating func backspace() {
        guard !letters.isEmpty else { return }
        // Xoá đúng chữ đang mang dấu thanh -> bỏ luôn dấu thanh.
        if tonePosition() == letters.count - 1 { tone = .none }
        letters.removeLast()
        if vowelRange() == nil { tone = .none }
    }

    // MARK: - Quy tắc gõ

    /// Thử áp dụng phím như một phím dấu. Trả về true nếu đã xử lý xong
    /// (kể cả trường hợp huỷ dấu và đã thêm ký tự thường).
    private mutating func applyRule(_ k: Character, upper: Bool) -> Bool {
        switch k {
        case "1": return applyTone(.acute, key: k, upper: upper)
        case "2": return applyTone(.grave, key: k, upper: upper)
        case "3": return applyTone(.hook, key: k, upper: upper)
        case "4": return applyTone(.tilde, key: k, upper: upper)
        case "5": return applyTone(.dot, key: k, upper: upper)
        case "0": return removeTone()
        case "6": return applyHat(key: k, upper: upper)
        case "7": return applyHorn(key: k, upper: upper)
        case "8": return applyBreve(key: k, upper: upper)
        case "9": return applyStroke(key: k, upper: upper)
        default: return false
        }
    }

    private mutating func appendLiteral(_ k: Character, upper: Bool) {
        letters.append(Letter(base: k, upper: upper))
    }

    private mutating func applyTone(_ t: Tone, key: Character, upper: Bool) -> Bool {
        guard vowelRange() != nil else { return false }
        if tone == t {                      // gõ lặp -> huỷ dấu, ra ký tự thường
            tone = .none
            appendLiteral(key, upper: upper)
        } else {
            tone = t
        }
        return true
    }

    private mutating func removeTone() -> Bool {
        guard tone != .none else { return false }
        tone = .none
        return true
    }

    /// Mũ: â ê ô (phím 6), đặt trên a/e/o cuối cùng của cụm nguyên âm.
    private mutating func applyHat(key: Character, upper: Bool) -> Bool {
        guard let r = vowelRange() else { return false }
        let candidates: Set<Character> = ["a", "e", "o"]
        guard let i = r.reversed().first(where: { candidates.contains(letters[$0].base) }) else {
            return false
        }
        if letters[i].mark == .hat {
            letters[i].mark = .none
            appendLiteral(key, upper: upper)
        } else {
            letters[i].mark = .hat
        }
        return true
    }

    /// Móc: ươ, ơ, ư (phím 7).
    private mutating func applyHorn(key: Character, upper: Bool) -> Bool {
        guard let r = vowelRange() else { return false }
        // Cặp "uo" -> "ươ"
        if let i = r.first(where: { $0 + 1 < r.upperBound && letters[$0].base == "u" && letters[$0 + 1].base == "o" }) {
            if letters[i].mark == .horn && letters[i + 1].mark == .horn {
                letters[i].mark = .none
                letters[i + 1].mark = .none
                appendLiteral(key, upper: upper)
            } else {
                letters[i].mark = .horn
                letters[i + 1].mark = .horn
            }
            return true
        }
        if let i = r.reversed().first(where: { letters[$0].base == "o" || letters[$0].base == "u" }) {
            return toggle(i, .horn, key: key, upper: upper)
        }
        return false
    }

    /// Trăng: ă (phím 8).
    private mutating func applyBreve(key: Character, upper: Bool) -> Bool {
        guard let r = vowelRange(),
              let i = r.first(where: { letters[$0].base == "a" }) else { return false }
        return toggle(i, .breve, key: key, upper: upper)
    }

    /// đ: d9. Chỉ áp dụng cho chữ d đầu từ.
    private mutating func applyStroke(key: Character, upper: Bool) -> Bool {
        guard let first = letters.first, first.base == "d" else { return false }
        return toggle(0, .stroke, key: key, upper: upper)
    }

    private mutating func toggle(_ i: Int, _ mark: Mark, key: Character, upper: Bool) -> Bool {
        if letters[i].mark == mark {
            letters[i].mark = .none
            appendLiteral(key, upper: upper)
        } else {
            letters[i].mark = mark
        }
        return true
    }

    // MARK: - Phân tích từ

    /// Vị trí cụm nguyên âm chính (bỏ qua "u" trong "qu", "i" trong "gi").
    func vowelRange() -> Range<Int>? {
        guard let start0 = letters.firstIndex(where: { $0.isVowel }) else { return nil }
        var start = start0
        var end = start
        while end < letters.count && letters[end].isVowel { end += 1 }

        if start == 1 && end - start > 1 {
            let c = letters[0].base, v = letters[1].base
            if (c == "q" && v == "u") || (c == "g" && v == "i") {
                start += 1
            }
        }
        return start..<end
    }

    /// Chỉ số chữ cái mang dấu thanh.
    func tonePosition() -> Int? {
        guard let r = vowelRange() else { return nil }
        let idx = Array(r)
        // Ưu tiên ơ (trong ươ), rồi đến chữ có dấu phụ khác (â ê ô ă ư).
        if let i = idx.first(where: { letters[$0].mark == .horn && letters[$0].base == "o" }) { return i }
        if let i = idx.last(where: { letters[$0].mark != .none }) { return i }
        switch idx.count {
        case 1: return idx[0]
        case 2: return r.upperBound < letters.count ? idx[1] : idx[0]   // có phụ âm cuối -> chữ sau
        default: return idx[1]
        }
    }

    // MARK: - Xuất Unicode

    private func render() -> String {
        let tp = tone == .none ? nil : tonePosition()
        var s = ""
        for (i, l) in letters.enumerated() {
            var c = VietEngine.compose(l.base, l.mark, i == tp ? tone : .none)
            if l.upper { c = Character(c.uppercased()) }
            s.append(c)
        }
        return s
    }

    private static let toneTable: [Character: String] = [
        "a": "aáàảãạ", "ă": "ăắằẳẵặ", "â": "âấầẩẫậ",
        "e": "eéèẻẽẹ", "ê": "êếềểễệ",
        "i": "iíìỉĩị",
        "o": "oóòỏõọ", "ô": "ôốồổỗộ", "ơ": "ơớờởỡợ",
        "u": "uúùủũụ", "ư": "ưứừửữự",
        "y": "yýỳỷỹỵ",
    ]

    static func compose(_ base: Character, _ mark: Mark, _ tone: Tone) -> Character {
        var c = base
        switch (base, mark) {
        case ("a", .hat): c = "â"
        case ("a", .breve): c = "ă"
        case ("e", .hat): c = "ê"
        case ("o", .hat): c = "ô"
        case ("o", .horn): c = "ơ"
        case ("u", .horn): c = "ư"
        case ("d", .stroke): c = "đ"
        default: break
        }
        guard tone != .none, let row = toneTable[c] else { return c }
        return Array(row)[tone.rawValue]
    }
}

/// Khác biệt giữa hai chuỗi: xoá `backspaces` ký tự cuối rồi gõ `insert`.
public struct TextDiff: Equatable {
    public var backspaces: Int
    public var insert: String

    public init(from old: String, to new: String) {
        let o = Array(old), n = Array(new)
        var p = 0
        while p < o.count && p < n.count && o[p] == n[p] { p += 1 }
        backspaces = o.count - p
        insert = String(n[p...])
    }
}
