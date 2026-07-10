import AppKit

// 렌더링 확인용: TouchBarRush --render-sample <출력 폴더>
if let idx = CommandLine.arguments.firstIndex(of: "--render-sample"),
   CommandLine.arguments.count > idx + 1 {
    let dir = URL(fileURLWithPath: CommandLine.arguments[idx + 1])
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let renderer = RushRenderer()

    func save(_ image: NSImage?, as name: String) {
        guard let image,
              let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:])
        else { print("render failed: \(name)"); return }
        try? png.write(to: dir.appendingPathComponent(name))
        print("saved \(name)")
    }

    let rush = RushEngine(korean: true)
    rush.start()
    for _ in 0..<420 { rush.step() }
    _ = rush.input("하")
    for _ in 0..<2 { rush.step() }
    save(renderer.renderRush(engine: rush, focused: true), as: "1-rush.png")

    exit(0)
}

// 엔진 검증: TouchBarRush --test-engine
if CommandLine.arguments.contains("--test-engine") {
    var failed = 0
    func check(_ name: String, _ ok: Bool) {
        if !ok { failed += 1 }
        print("\(ok ? "OK " : "FAIL") \(name)")
    }

    let rush = RushEngine(korean: true)
    rush.start()
    for _ in 0..<600 { rush.step() }
    check("단어 스폰", !rush.words.isEmpty)
    if let word = rush.words.first {
        check("완성 시 제거+점수", rush.input(word.text) && rush.score > 0)
    }
    let rush2 = RushEngine(korean: true)
    rush2.start()
    for _ in 0..<20000 { rush2.step() } // 방치하면 게이지가 바닥나 게임 오버
    check("방치 시 게임 오버", rush2.phase == .gameOver)

    check("한글 타수 계산", WordBank.strokes("한") == 3 && WordBank.strokes("않") == 4 && WordBank.strokes("과") == 3)
    exit(failed == 0 ? 0 : 1)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)

// pkill 등 SIGTERM으로 죽어도 터치바 아이템을 정리하고 나가도록
signal(SIGTERM, SIG_IGN)
let sigtermSource = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
sigtermSource.setEventHandler { NSApp.terminate(nil) }
sigtermSource.resume()

app.run()
