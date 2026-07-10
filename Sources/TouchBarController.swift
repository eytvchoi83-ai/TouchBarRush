import AppKit

/// 컨트롤 스트립의 버튼과 시스템 모달 터치바(게임 화면)를 관리한다.
/// 터치바를 탭하면 입력 창을 앞으로 가져온다 (입력은 창이 받는다).
final class TouchBarController: NSObject, NSTouchBarDelegate {
    static let trayItemIdentifier = NSTouchBarItem.Identifier("com.rainy.touchbarrush.tray")
    static let gameItemIdentifier = NSTouchBarItem.Identifier("com.rainy.touchbarrush.game")
    static let closeItemIdentifier = NSTouchBarItem.Identifier("com.rainy.touchbarrush.close")

    var onTap: (() -> Void)?
    var onUserToggle: ((Bool) -> Void)?
    private(set) var isPresented = false

    private lazy var gameButton: NSButton = {
        let button = NSButton(title: "", target: self, action: #selector(gameTapped))
        button.isBordered = false
        button.imagePosition = .imageOnly
        button.imageScaling = .scaleNone
        return button
    }()

    private var trayItem: NSCustomTouchBarItem?
    private var constraintsInstalled = false
    private lazy var gameBar: NSTouchBar = {
        let bar = NSTouchBar()
        bar.delegate = self
        bar.defaultItemIdentifiers = [Self.closeItemIdentifier, Self.gameItemIdentifier]
        return bar
    }()

    func update(image: NSImage) {
        gameButton.image = image
    }

    func install() {
        let item = NSCustomTouchBarItem(identifier: Self.trayItemIdentifier)
        let image = NSImage(systemSymbolName: "hare", accessibilityDescription: "타자게임")
            ?? NSImage(named: NSImage.touchBarPlayTemplateName)!
        let button = NSButton(image: image, target: self, action: #selector(trayTapped))
        button.bezelStyle = .rounded
        item.view = button
        trayItem = item
        if TouchBarPrivateAPI.addSystemTrayItem(item) {
            TouchBarPrivateAPI.setControlStripPresence(
                identifier: Self.trayItemIdentifier.rawValue, visible: true)
            Log.info("control strip item installed")
        }
    }

    func present() {
        if TouchBarPrivateAPI.presentSystemModal(
            gameBar, systemTrayItemIdentifier: Self.trayItemIdentifier) {
            if !isPresented { Log.info("game bar presented") }
            isPresented = true
        }
    }

    private var lastEnsure = Date.distantPast
    private var lastLoggedVisibility: Bool?

    func ensureVisible(shouldShow: Bool) {
        let visible = gameBar.isVisible
        if visible != lastLoggedVisibility {
            Log.info("touch bar visibility -> \(visible)")
            lastLoggedVisibility = visible
        }
        guard shouldShow, isPresented else { return }
        guard !visible, Date().timeIntervalSince(lastEnsure) > 3 else { return }
        lastEnsure = Date()
        present()
    }

    func minimize() {
        guard isPresented else { return }
        TouchBarPrivateAPI.minimizeSystemModal(gameBar)
        isPresented = false
        Log.info("game bar minimized")
    }

    func teardown() {
        TouchBarPrivateAPI.dismissSystemModal(gameBar)
        if let trayItem {
            TouchBarPrivateAPI.setControlStripPresence(
                identifier: Self.trayItemIdentifier.rawValue, visible: false)
            TouchBarPrivateAPI.removeSystemTrayItem(trayItem)
        }
        isPresented = false
    }

    @objc private func trayTapped() {
        if isPresented {
            minimize()
            onUserToggle?(false)
        } else {
            present()
            onUserToggle?(true)
        }
    }

    @objc private func closeTapped() {
        minimize()
        onUserToggle?(false)
    }

    @objc private func gameTapped() {
        onTap?()
    }

    // MARK: NSTouchBarDelegate

    func touchBar(_ touchBar: NSTouchBar, makeItemForIdentifier identifier: NSTouchBarItem.Identifier) -> NSTouchBarItem? {
        switch identifier {
        case Self.gameItemIdentifier:
            let item = NSCustomTouchBarItem(identifier: identifier)
            item.visibilityPriority = .high
            item.view = gameButton
            if !constraintsInstalled {
                constraintsInstalled = true
                gameButton.translatesAutoresizingMaskIntoConstraints = false
                NSLayoutConstraint.activate([
                    gameButton.widthAnchor.constraint(equalToConstant: RushRenderer.size.width),
                    gameButton.heightAnchor.constraint(equalToConstant: RushRenderer.size.height),
                ])
            }
            return item
        case Self.closeItemIdentifier:
            let item = NSCustomTouchBarItem(identifier: identifier)
            let image = NSImage(systemSymbolName: "chevron.down", accessibilityDescription: "닫기")
                ?? NSImage(named: NSImage.touchBarGoDownTemplateName)!
            item.view = NSButton(image: image, target: self, action: #selector(closeTapped))
            return item
        default:
            return nil
        }
    }
}
