import AppKit

enum GameMode: String, CaseIterable {
    case rushKo, rushEn

    var title: String {
        switch self {
        case .rushKo: return "단어 러시 — 한글"
        case .rushEn: return "단어 러시 — 영어"
        }
    }

    var korean: Bool { self == .rushKo }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let touchBarController = TouchBarController()
    private let inputWindow = GameInputWindow()
    private let renderer = RushRenderer()
    private let sounds = SoundPlayer()
    private var statusItem: NSStatusItem!
    private var timer: Timer?

    private var rush: RushEngine?
    private var userHidden = false
    private var playedRushRecord = false
    private var seenMissEvents = 0

    private var mode: GameMode {
        get { GameMode(rawValue: UserDefaults.standard.string(forKey: "mode") ?? "") ?? .rushKo }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: "mode")
            setupEngines()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Log.info("TouchBarRush started")
        setupStatusItem()
        setupEngines()

        touchBarController.install()
        touchBarController.onUserToggle = { [weak self] shown in
            self?.userHidden = !shown
        }
        touchBarController.onTap = { [weak self] in self?.inputWindow.show() }

        inputWindow.onTextChange = { [weak self] text in self?.handleText(text) }
        inputWindow.onSubmit = { [weak self] in self?.handleEnter() }
        inputWindow.onFocusChange = { _ in }

        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer

        touchBarController.present()
        inputWindow.show()
    }

    func applicationWillTerminate(_ notification: Notification) {
        touchBarController.teardown()
        timer?.invalidate()
    }

    private func setupEngines() {
        rush = RushEngine(korean: mode.korean)
        playedRushRecord = false
        seenMissEvents = 0
        inputWindow.clearInput()
    }

    // MARK: - Input

    private func handleText(_ text: String) {
        if let rush {
            if rush.phase == .idle, !text.isEmpty {
                rush.start()
            }
            if rush.input(text) {
                inputWindow.clearInput()
            }
        }
    }

    private func handleEnter() {
        if let rush {
            switch rush.phase {
            case .idle, .gameOver:
                rush.start()
                playedRushRecord = false
                seenMissEvents = rush.missEventCounter
                inputWindow.clearInput()
            case .running, .paused:
                inputWindow.clearInput() // 잘못 친 버퍼 비우기
            }
        }
    }

    // MARK: - Tick

    private func tick() {
        if rush?.phase != .running {
            touchBarController.ensureVisible(shouldShow: !userHidden)
        }
        rush?.step()
        updateSoundState()

        let image = rush.flatMap { renderer.renderRush(engine: $0, focused: inputWindow.isFocused) }
        if let image {
            touchBarController.update(image: image)
            inputWindow.update(image: image)
        }
    }

    private func updateSoundState() {
        let playing = rush?.phase == .running
        sounds.setBGM(active: playing && inputWindow.isFocused, fever: rush?.isFever == true)

        if let rush, rush.recordMessage != nil, !playedRushRecord {
            playedRushRecord = true
            sounds.playRecord()
        }
        if let rush, rush.missEventCounter != seenMissEvents {
            seenMissEvents = rush.missEventCounter
            sounds.playWrong()
        }
    }

    // MARK: - Status item & menu

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "hare", accessibilityDescription: "터치바 타자게임")
            if button.image == nil { button.title = "🐇" }
        }
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let rushKoHigh = UserDefaults.standard.integer(forKey: "rushHighKo")
        let rushEnHigh = UserDefaults.standard.integer(forKey: "rushHighEn")
        menu.addItem(disabledItem("러시 최고 — 한 \(rushKoHigh) · 영 \(rushEnHigh)"))
        menu.addItem(.separator())

        for gameMode in GameMode.allCases {
            let item = NSMenuItem(title: gameMode.title, action: #selector(selectMode(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = gameMode.rawValue
            item.state = mode == gameMode ? .on : .off
            menu.addItem(item)
        }
        menu.addItem(.separator())

        let windowItem = NSMenuItem(title: "입력창 앞으로", action: #selector(showWindow), keyEquivalent: "g")
        windowItem.target = self
        menu.addItem(windowItem)

        let bgmItem = NSMenuItem(title: "긴장감 배경음", action: #selector(toggleBGM), keyEquivalent: "")
        bgmItem.target = self
        bgmItem.state = (UserDefaults.standard.object(forKey: "bgmEnabled") as? Bool ?? true) ? .on : .off
        menu.addItem(bgmItem)

        let sfxItem = NSMenuItem(title: "효과음", action: #selector(toggleSFX), keyEquivalent: "")
        sfxItem.target = self
        sfxItem.state = (UserDefaults.standard.object(forKey: "sfxEnabled") as? Bool ?? true) ? .on : .off
        menu.addItem(sfxItem)

        let showItem = NSMenuItem(
            title: touchBarController.isPresented ? "터치바에서 숨기기" : "터치바에 표시",
            action: #selector(toggleTouchBar), keyEquivalent: "t")
        showItem.target = self
        menu.addItem(showItem)
        menu.addItem(.separator())

        let log = NSMenuItem(title: "로그 열기", action: #selector(openLog), keyEquivalent: "")
        log.target = self
        menu.addItem(log)
        menu.addItem(NSMenuItem(
            title: "종료", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    private func disabledItem(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    @objc private func selectMode(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let newMode = GameMode(rawValue: raw) else { return }
        mode = newMode
        inputWindow.show()
        Log.info("mode -> \(raw)")
    }

    @objc private func showWindow() {
        inputWindow.show()
    }

    @objc private func toggleBGM() {
        let current = UserDefaults.standard.object(forKey: "bgmEnabled") as? Bool ?? true
        UserDefaults.standard.set(!current, forKey: "bgmEnabled")
        if current { sounds.setBGM(active: false) }
    }

    @objc private func toggleSFX() {
        let current = UserDefaults.standard.object(forKey: "sfxEnabled") as? Bool ?? true
        UserDefaults.standard.set(!current, forKey: "sfxEnabled")
    }

    @objc private func toggleTouchBar() {
        if touchBarController.isPresented {
            touchBarController.minimize()
            userHidden = true
        } else {
            touchBarController.present()
            userHidden = false
        }
    }

    @objc private func openLog() {
        let url = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/TouchBarRush.log")
        NSWorkspace.shared.open(url)
    }
}
