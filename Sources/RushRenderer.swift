import AppKit

/// 게임 프레임을 비트맵으로 굽는다 (2x). 시리즈 공통 방식.
final class RushRenderer {
    static let size = NSSize(width: 420, height: 30)

    private let textColor = NSColor(white: 0.95, alpha: 1)
    private let dimColor = NSColor(white: 0.45, alpha: 1)
    private let matchColor = NSColor.systemYellow
    private let clearColor = NSColor(calibratedRed: 1.0, green: 0.82, blue: 0.18, alpha: 1)
    private let slowColor = NSColor(calibratedRed: 0.2, green: 0.72, blue: 1.0, alpha: 1)
    private let healColor = NSColor.systemGreen
    private let dangerColor = NSColor.systemRed
    private let bossColor = NSColor(calibratedRed: 1.0, green: 0.45, blue: 0.95, alpha: 1)
    private var lastKey: String?

    // MARK: - 단어 러시

    func renderRush(engine: RushEngine, focused: Bool) -> NSImage? {
        lastKey = nil // 게임 프레임은 매번 새로
        return draw { size in
            self.drawTheme(engine)
            self.drawGauge(engine.gauge)

            switch engine.phase {
            case .idle:
                self.centered(focused ? "아무 키나 누르면 시작!" : "화면의 게임 창을 클릭하세요", color: self.dimColor)
            case .paused:
                self.centered("일시정지 — 게임 창을 클릭하면 계속", color: self.dimColor)
            case .gameOver:
                if let record = engine.recordMessage {
                    self.centered("\(record) · \(engine.score)점", color: self.matchColor, fontSize: 13.5)
                } else {
                    self.centered("GAME OVER · 점수 \(engine.score) · 최고 \(engine.highScore) — 엔터로 재시작", color: self.textColor)
                }
            case .running:
                for word in engine.words {
                    self.drawWord(word)
                }
                self.drawScore(level: engine.level, score: engine.score)
                self.drawCombo(engine)
                if let judgement = engine.judgementMessage {
                    self.drawJudgement(judgement, fever: engine.isFever)
                }
                if let message = engine.effectMessage {
                    self.centered(message, color: engine.isFever ? self.slowColor : self.clearColor, fontSize: 13, y: 2)
                }
            }
        }
    }

    private func drawWord(_ word: RushEngine.FallingWord) {
        let base = wordColor(word)
        let attributed = NSMutableAttributedString()
        for (index, ch) in word.text.enumerated() {
            let color = index < word.matchedCount ? matchColor : base
            attributed.append(NSAttributedString(
                string: String(ch),
                attributes: [.font: NSFont.systemFont(ofSize: word.boss ? 17 : (word.lane == 0 ? 14.5 : 13.5), weight: .bold), .foregroundColor: color]))
        }
        if word.special != nil || word.boss {
            let y = laneY(word)
            let rect = NSRect(x: word.x - 4, y: y - 2, width: word.width, height: word.boss ? 24 : 18)
            base.withAlphaComponent(word.boss ? 0.6 : 0.35).setStroke()
            let path = NSBezierPath(roundedRect: rect, xRadius: 5, yRadius: 5)
            path.lineWidth = word.boss ? 1.8 : 1.2
            path.stroke()
        }
        attributed.draw(at: NSPoint(x: word.x, y: laneY(word)))
    }

    private func wordColor(_ word: RushEngine.FallingWord) -> NSColor {
        if word.boss { return bossColor }
        switch word.special {
        case .clear: return clearColor
        case .slow: return slowColor
        case .heal: return healColor
        case .danger: return dangerColor
        case nil: return textColor
        }
    }

    private func laneY(_ word: RushEngine.FallingWord) -> CGFloat {
        if word.boss { return 6 }
        return word.lane == 0 ? 15.2 : 2.2
    }

    /// 왼쪽 방어선의 산성 게이지 (원작 pH 오마주)
    private func drawGauge(_ gauge: Double) {
        let height = Self.size.height - 6
        NSColor(white: 0.2, alpha: 1).setFill()
        NSRect(x: 6, y: 3, width: 7, height: height).fill()
        let level = max(0, min(1, gauge / 100))
        let color: NSColor = level > 0.5
            ? NSColor.systemGreen
            : (level > 0.25 ? NSColor.systemOrange : NSColor.systemRed)
        color.setFill()
        NSRect(x: 6, y: 3, width: 7, height: height * level).fill()
        NSColor(white: 0.35, alpha: 1).setFill()
        NSRect(x: RushEngine.defenseLine, y: 0, width: 1, height: Self.size.height).fill()
    }

    private func drawScore(level: Int, score: Int) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 8.5, weight: .bold),
            .foregroundColor: dimColor,
        ]
        let levelText = "L\(level)"
        let scoreText = String(format: "%03d", min(score / 10, 999))
        levelText.draw(at: NSPoint(x: 15, y: 16), withAttributes: attrs)
        scoreText.draw(at: NSPoint(x: 15, y: 5), withAttributes: attrs)
    }

    private func drawCombo(_ engine: RushEngine) {
        guard engine.combo >= 2 else { return }
        let text = engine.isFever ? "FEVER x\(engine.combo)" : "x\(engine.combo)"
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 9.5, weight: .heavy),
            .foregroundColor: engine.isFever ? slowColor : clearColor,
        ]
        let width = text.size(withAttributes: attrs).width
        text.draw(at: NSPoint(x: Self.size.width - width - 8, y: 3), withAttributes: attrs)
    }

    private func drawJudgement(_ text: String, fever: Bool) {
        let color: NSColor
        switch text {
        case "PERFECT": color = fever ? slowColor : clearColor
        case "GOOD": color = healColor
        case "LATE": color = dimColor
        case "MISS": color = dangerColor
        default: color = clearColor
        }
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 10, weight: .heavy),
            .foregroundColor: color.withAlphaComponent(0.92),
        ]
        text.draw(at: NSPoint(x: 56, y: 2.5), withAttributes: attrs)
    }

    private func drawTheme(_ engine: RushEngine) {
        let level = engine.level
        let alpha: CGFloat = engine.isFever ? 0.16 : (level >= 10 ? 0.11 : level >= 7 ? 0.08 : level >= 4 ? 0.045 : 0)
        guard alpha > 0 else { return }
        let color: NSColor = engine.isFever
            ? slowColor.withAlphaComponent(alpha)
            : (level >= 10 ? dangerColor.withAlphaComponent(alpha) : clearColor.withAlphaComponent(alpha))
        color.setFill()
        for i in stride(from: -40, through: Int(Self.size.width), by: level >= 7 ? 28 : 40) {
            let path = NSBezierPath()
            path.move(to: NSPoint(x: CGFloat(i), y: 0))
            path.line(to: NSPoint(x: CGFloat(i + 22), y: Self.size.height))
            path.line(to: NSPoint(x: CGFloat(i + 26), y: Self.size.height))
            path.line(to: NSPoint(x: CGFloat(i + 4), y: 0))
            path.close()
            path.fill()
        }
    }

    // MARK: - 공통

    private func draw(_ body: (NSSize) -> Void) -> NSImage? {
        let size = Self.size
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(size.width) * 2, pixelsHigh: Int(size.height) * 2,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
        else { return nil }
        rep.size = size

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSColor.black.setFill()
        NSRect(origin: .zero, size: size).fill()
        body(size)
        NSGraphicsContext.restoreGraphicsState()

        let image = NSImage(size: size)
        image.addRepresentation(rep)
        return image
    }

    private func centered(_ message: String, color: NSColor, fontSize: CGFloat = 12, y: CGFloat? = nil) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: fontSize, weight: .bold),
            .foregroundColor: color,
        ]
        var shown = message
        let maxWidth = Self.size.width - 60
        while shown.count > 8, shown.size(withAttributes: attrs).width > maxWidth {
            shown.removeLast()
        }
        let textSize = shown.size(withAttributes: attrs)
        shown.draw(
            at: NSPoint(x: (Self.size.width - textSize.width) / 2,
                        y: y ?? (Self.size.height - textSize.height) / 2),
            withAttributes: attrs)
    }
}
