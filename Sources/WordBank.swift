import Foundation

/// 단어 목록 로더 (Resources/*.txt, 한 줄에 하나)
enum WordBank {
    static func words(korean: Bool) -> [String] {
        load(korean ? "words-ko" : "words-en")
    }

    private static func load(_ name: String) -> [String] {
        let candidates = [
            Bundle.main.resourceURL?.appendingPathComponent("\(name).txt"),
            URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("Resources/\(name).txt"),
        ].compactMap { $0 }
        for url in candidates {
            if let text = try? String(contentsOf: url, encoding: .utf8) {
                let lines = text.components(separatedBy: .newlines)
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                if !lines.isEmpty { return lines }
            }
        }
        Log.info("word bank missing: \(name)")
        return []
    }

    /// 한글 문자열의 타수 (자모 수 기준 — 타/분 계산용).
    /// 겹모음·겹받침은 2타, 일반 문자는 1타.
    static func strokes(_ text: String) -> Int {
        var total = 0
        for scalar in text.unicodeScalars {
            let value = Int(scalar.value)
            if (0xAC00...0xD7A3).contains(value) {
                let index = value - 0xAC00
                let jung = (index % (21 * 28)) / 28
                let jong = index % 28
                total += 1 // 초성
                total += [9, 10, 11, 14, 15, 16, 19].contains(jung) ? 2 : 1 // 이중모음
                if jong > 0 {
                    total += [3, 5, 6, 9, 10, 11, 12, 13, 14, 15, 18].contains(jong) ? 2 : 1 // 겹받침
                }
            } else {
                total += 1
            }
        }
        return total
    }
}
