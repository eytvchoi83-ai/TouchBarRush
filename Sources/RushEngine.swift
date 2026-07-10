import Foundation

/// 단어 러시: 산성비를 횡으로 옮긴 게임. 단어가 오른쪽에서 나타나
/// 왼쪽으로 흘러오고, 왼쪽 방어선을 넘기 전에 타이핑해서 없앤다.
final class RushEngine {
    enum Phase { case idle, running, paused, gameOver }

    enum Special: CaseIterable {
        case clear // 화면 전체 제거
        case slow // 5초간 절반 속도
        case heal // 게이지 회복
        case danger // 놓치면 큰 피해, 치면 보너스
    }

    struct FallingWord {
        let text: String
        var x: CGFloat
        let special: Special?
        let lane: Int
        let boss: Bool
        var matchedCount = 0 // 입력과 일치하는 앞글자 수 (하이라이트용)
        var width: CGFloat { CGFloat(text.count) * (boss ? 18 : 16) + 12 }
    }

    static let fieldWidth: CGFloat = 420
    static let defenseLine: CGFloat = 26 // 왼쪽 방어선 (게이지 표시 영역)

    private(set) var phase: Phase = .idle
    private(set) var words: [FallingWord] = []
    private(set) var gauge: Double = 100 // 원작의 pH — 0이 되면 게임 오버
    private(set) var score = 0
    private(set) var cleared = 0
    private(set) var combo = 0
    private(set) var maxCombo = 0
    private(set) var effectMessage: String? // "전체 제거!" 등 잠깐 표시
    private(set) var judgementMessage: String?
    private(set) var recordMessage: String?
    private(set) var missEventCounter = 0
    private var effectUntil = Date.distantPast
    private var judgementUntil = Date.distantPast
    private var recordUntil = Date.distantPast
    private var slowUntil = Date.distantPast
    private var feverUntil = Date.distantPast
    private var spawnIn = 0
    private var nextBossAt = 12
    private var lastStateLog = Date.distantPast
    private var bank: [String]
    private let korean: Bool

    var level: Int { 1 + cleared / 8 }
    var laneCount: Int { level >= 4 ? 2 : 1 }
    var isFever: Bool { Date() < feverUntil }
    var themeName: String {
        if level >= 10 { return korean ? "산성 폭풍" : "ACID STORM" }
        if level >= 7 { return korean ? "폭풍" : "STORM" }
        if level >= 4 { return korean ? "비" : "RAIN" }
        return korean ? "연습" : "WARMUP"
    }
    var highScoreKey: String { korean ? "rushHighKo" : "rushHighEn" }
    var highScore: Int {
        get { UserDefaults.standard.integer(forKey: highScoreKey) }
        set { UserDefaults.standard.set(newValue, forKey: highScoreKey) }
    }

    init(korean: Bool) {
        self.korean = korean
        bank = WordBank.words(korean: korean)
    }

    func start() {
        words = []
        gauge = 100
        score = 0
        cleared = 0
        combo = 0
        maxCombo = 0
        spawnIn = 12
        nextBossAt = 12
        slowUntil = .distantPast
        feverUntil = .distantPast
        effectMessage = nil
        judgementMessage = nil
        recordMessage = nil
        missEventCounter = 0
        recordUntil = .distantPast
        phase = .running
        Log.info("rush started (korean: \(korean))")
    }

    func pause() { if phase == .running { phase = .paused } }
    func resume() { if phase == .paused { phase = .running } }

    /// 1프레임 진행 (60fps)
    func step() {
        guard phase == .running else { return }

        var speed = 0.55 + CGFloat(level) * 0.13
        if isFever { speed *= 1.08 }
        if Date() < slowUntil { speed *= 0.45 }

        for i in words.indices { words[i].x -= speed }

        // 방어선 돌파: 게이지 하락
        let escaped = words.filter { $0.x + $0.width < Self.defenseLine }
        if !escaped.isEmpty {
            words.removeAll { $0.x + $0.width < Self.defenseLine }
            let damage = escaped.reduce(0.0) { total, word in
                let base = word.boss ? 32.0 : (word.special == .danger ? 26.0 : 14.0)
                return total + min(base + Double(max(0, level - 1)) * 1.4, base + 7)
            }
            gauge -= damage
            combo = 0
            judgementMessage = "MISS"
            judgementUntil = Date().addingTimeInterval(0.8)
            missEventCounter += 1
            if gauge <= 0 {
                gauge = 0
                phase = .gameOver
                if score > highScore {
                    highScore = score
                    recordMessage = korean ? "신기록!" : "NEW RECORD!"
                    recordUntil = Date().addingTimeInterval(2.4)
                }
                Log.info("rush game over: score \(score) hi \(highScore)")
            }
        }

        spawnIn -= 1
        if spawnIn <= 0 { spawn() }

        if Date() > effectUntil { effectMessage = nil }
        if Date() > judgementUntil { judgementMessage = nil }
        if Date() > recordUntil { recordMessage = nil }
        if Date().timeIntervalSince(lastStateLog) > 30 {
            lastStateLog = Date()
            Log.info("rush state: lv \(level) words \(words.count) combo \(combo) score \(score)")
        }
    }

    /// 입력 버퍼가 바뀔 때마다 호출. 단어를 완성하면 true (버퍼 비우라는 신호).
    func input(_ buffer: String) -> Bool {
        guard phase == .running, !buffer.isEmpty else {
            for i in words.indices { words[i].matchedCount = 0 }
            return false
        }
        var destroyedIndex: Int?
        for i in words.indices {
            words[i].matchedCount = matchedPrefix(buffer: buffer, word: words[i].text)
            if buffer == words[i].text, destroyedIndex == nil { destroyedIndex = i }
        }
        guard let index = destroyedIndex else { return false }

        let word = words[index]
        words.remove(at: index)
        cleared += 1
        combo += 1
        maxCombo = max(maxCombo, combo)

        let judgement = judge(word)
        judgementMessage = judgement.label
        judgementUntil = Date().addingTimeInterval(0.75)
        let feverMultiplier = isFever ? 2 : 1
        let comboBonus = min(combo, 20)
        let bossBonus = word.boss ? 5 : 1
        let dangerBonus = word.special == .danger ? 2 : 1
        score += word.text.count * 10 * level * judgement.multiplier * feverMultiplier * bossBonus * dangerBonus
        score += comboBonus * 3
        if combo >= 10, !isFever {
            feverUntil = Date().addingTimeInterval(8)
            effectMessage = korean ? "피버!" : "FEVER!"
            effectUntil = Date().addingTimeInterval(1.3)
        }
        if let special = word.special { apply(special) }
        for i in words.indices { words[i].matchedCount = 0 }
        return true
    }

    private func matchedPrefix(buffer: String, word: String) -> Int {
        var count = 0
        for (b, w) in zip(buffer, word) {
            if b == w { count += 1 } else { break }
        }
        return count
    }

    private func spawn() {
        if cleared >= nextBossAt, !words.contains(where: { $0.boss }) {
            spawnBoss()
            nextBossAt += 12
            spawnIn = max(55, 125 - level * 7)
            return
        }

        // 레벨이 오르면 긴 단어가 섞인다
        let maxLength = korean ? min(2 + level, 5) : min(4 + level, 10)
        let pool = bank.filter { $0.count <= maxLength }
        guard let text = pool.randomElement() else { return }
        let special: Special? = Double.random(in: 0..<1) < 0.10 ? Special.allCases.randomElement() : nil
        let lane = laneCount == 2 ? Int.random(in: 0...1) : 0
        let startX = startXForLane(lane, spacing: 44)
        words.append(FallingWord(text: text, x: startX, special: special, lane: lane, boss: false))
        spawnIn = max(36, 112 - level * 8)
    }

    private func spawnBoss() {
        let minLength = korean ? 4 : 8
        let maxLength = korean ? 7 : 14
        let pool = bank.filter { $0.count >= minLength && $0.count <= maxLength }
        let fallback = korean ? "불가사의" : "implementation"
        let text = pool.randomElement() ?? fallback
        let startX = max(startXForLane(0, spacing: 64), startXForLane(1, spacing: 64))
        words.append(FallingWord(text: text, x: startX, special: nil, lane: 0, boss: true))
        effectMessage = korean ? "보스 단어!" : "BOSS WORD!"
        effectUntil = Date().addingTimeInterval(1.4)
    }

    private func startXForLane(_ lane: Int, spacing: CGFloat) -> CGFloat {
        let laneRightEdge = words
            .filter { $0.lane == lane || $0.boss }
            .map { $0.x + $0.width }
            .max() ?? 0
        return max(Self.fieldWidth + 8, laneRightEdge + spacing)
    }

    private func judge(_ word: FallingWord) -> (label: String, multiplier: Int) {
        let distance = max(0, word.x - Self.defenseLine)
        if distance > 250 { return ("PERFECT", 3) }
        if distance > 120 { return ("GOOD", 2) }
        return ("LATE", 1)
    }

    private func apply(_ special: Special) {
        switch special {
        case .clear:
            score += words.reduce(0) { $0 + $1.text.count * 5 }
            cleared += words.count
            words = []
            effectMessage = korean ? "전체 제거!" : "CLEAR!"
        case .slow:
            slowUntil = Date().addingTimeInterval(5)
            effectMessage = korean ? "슬로우!" : "SLOW!"
        case .heal:
            gauge = min(100, gauge + 25)
            effectMessage = korean ? "게이지 회복!" : "HEAL!"
        case .danger:
            gauge = min(100, gauge + 8)
            effectMessage = korean ? "위험 보너스!" : "DANGER BONUS!"
        }
        effectUntil = Date().addingTimeInterval(1.5)
        Log.info("special: \(special)")
    }
}
