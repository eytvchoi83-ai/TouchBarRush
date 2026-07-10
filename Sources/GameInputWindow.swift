import AppKit

/// 게임 입력을 받는 플로팅 창. 창이 포커스를 가진 동안만 키 입력을 받아서
/// 다른 앱에 글자가 들어가는 사고가 없고, 숨은 텍스트필드가 macOS IME를
/// 그대로 쓰므로 한글 조합이 완벽하다. 권한 불필요.
final class GameInputWindow: NSObject, NSTextFieldDelegate, NSWindowDelegate {
    var onTextChange: ((String) -> Void)?
    var onSubmit: (() -> Void)? // Enter
    var onFocusChange: ((Bool) -> Void)?

    private let panel: NSPanel
    private let hintLabel = NSTextField(labelWithString: "TouchBarRush 입력 중")
    private let field = NSTextField()
    private static let frameName = "GameInputWindow"

    var isFocused: Bool { panel.isKeyWindow }
    var isVisible: Bool { panel.isVisible }

    override init() {
        let contentSize = Self.compactSize
        panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: contentSize),
            styleMask: [.titled, .closable, .utilityWindow],
            backing: .buffered, defer: false)
        super.init()

        panel.title = "터치바 타자게임 — 입력"
        panel.level = .floating
        panel.isReleasedWhenClosed = false
        panel.delegate = self

        let content = NSView(frame: NSRect(origin: .zero, size: contentSize))
        hintLabel.frame = content.bounds
        hintLabel.autoresizingMask = [.width, .height]
        hintLabel.alignment = .center
        hintLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        hintLabel.textColor = NSColor(white: 0.75, alpha: 1)
        hintLabel.backgroundColor = .clear
        content.addSubview(hintLabel)

        // 입력을 받는 숨은 텍스트필드 (화면 밖에 배치)
        field.frame = NSRect(x: -200, y: -50, width: 180, height: 24)
        field.delegate = self
        field.isBezeled = false
        field.focusRingType = .none
        content.addSubview(field)

        panel.contentView = content
    }

    func show() {
        if !panel.setFrameUsingName(Self.frameName) {
            if let screen = NSScreen.main {
                let f = screen.visibleFrame
                panel.setFrameOrigin(NSPoint(
                    x: f.midX - panel.frame.width / 2, y: f.minY + 120))
            }
        }
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        focusField()
    }

    func hide() {
        panel.saveFrame(usingName: Self.frameName)
        panel.orderOut(nil)
    }

    func update(image: NSImage) {}

    /// 단어를 완성했을 때 등, 입력 버퍼를 비운다 (조합 중이던 글자 포함)
    func clearInput() {
        field.abortEditing()
        field.stringValue = ""
        focusField()
    }

    func replaceInput(_ text: String) {
        field.stringValue = text
        focusField()
        if let editor = field.currentEditor() {
            editor.selectedRange = NSRange(location: (text as NSString).length, length: 0)
        }
    }

    private func focusField() {
        panel.makeFirstResponder(field)
    }

    private static var compactSize: NSSize { NSSize(width: 220, height: 34) }

    // MARK: NSTextFieldDelegate

    func controlTextDidChange(_ notification: Notification) {
        onTextChange?(field.stringValue)
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        if selector == #selector(NSResponder.insertNewline(_:)) {
            onSubmit?()
            return true
        }
        return false
    }

    // MARK: NSWindowDelegate

    func windowDidBecomeKey(_ notification: Notification) {
        focusField()
        onFocusChange?(true)
    }

    func windowDidResignKey(_ notification: Notification) {
        onFocusChange?(false)
    }
}
