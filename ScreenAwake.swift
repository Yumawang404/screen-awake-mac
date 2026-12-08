import AppKit
import IOKit.pwr_mgt

@MainActor
final class ScreenAwakeApp: NSObject, NSApplicationDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let toggleItem = NSMenuItem()
    private let statusLabel = NSTextField(labelWithString: "")
    private let detailLabel = NSTextField(labelWithString: "")
    private lazy var toggleButton = NSButton(title: "", target: self, action: #selector(toggle))
    private lazy var controlWindow = makeControlWindow()
    private var assertionID: IOPMAssertionID?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let mainMenu = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu(title: "屏幕常亮")
        appMenu.addItem(withTitle: "退出屏幕常亮", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        mainMenu.addItem(appItem)
        NSApp.mainMenu = mainMenu

        let menu = NSMenu()
        let showItem = menu.addItem(withTitle: "显示控制窗口", action: #selector(showControlWindow), keyEquivalent: "")
        showItem.target = self
        toggleItem.target = self
        toggleItem.action = #selector(toggle)
        menu.addItem(toggleItem)
        menu.addItem(.separator())
        menu.addItem(withTitle: "退出屏幕常亮", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu
        start()
        showControlWindow()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows _: Bool) -> Bool {
        showControlWindow()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let assertionID {
            IOPMAssertionRelease(assertionID)
        }
    }

    private func makeControlWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 145),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "屏幕常亮"
        window.isReleasedWhenClosed = false
        window.center()

        statusLabel.font = .systemFont(ofSize: 20, weight: .semibold)
        detailLabel.textColor = .secondaryLabelColor
        let quitButton = NSButton(title: "退出", target: NSApp, action: #selector(NSApplication.terminate(_:)))
        let buttons = NSStackView(views: [toggleButton, quitButton])
        buttons.orientation = .horizontal
        buttons.spacing = 8

        let stack = NSStackView(views: [statusLabel, detailLabel, buttons])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 8
        stack.setCustomSpacing(20, after: detailLabel)
        stack.translatesAutoresizingMaskIntoConstraints = false
        let content = NSView()
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 22),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: content.trailingAnchor, constant: -22),
            stack.centerYAnchor.constraint(equalTo: content.centerYAnchor),
            toggleButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 76),
            quitButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 76),
        ])
        window.contentView = content
        return window
    }

    @objc private func showControlWindow() {
        if #available(macOS 14, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
        if controlWindow.isMiniaturized {
            controlWindow.deminiaturize(nil)
        }
        controlWindow.makeKeyAndOrderFront(nil)
    }

    @objc private func toggle() {
        if let assertionID {
            let result = IOPMAssertionRelease(assertionID)
            guard result == kIOReturnSuccess else {
                NSLog("ScreenAwake could not release display assertion (%d)", result)
                updateControls(error: "暂停失败，请重试。")
                return
            }
            self.assertionID = nil
            updateControls()
        } else {
            start()
        }
    }

    private func start() {
        var newAssertion = IOPMAssertionID(0)
        let result = IOPMAssertionCreateWithName(
            kIOPMAssertPreventUserIdleDisplaySleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "ScreenAwake: keep the display on" as CFString,
            &newAssertion
        )
        guard result == kIOReturnSuccess else {
            NSLog("ScreenAwake could not create display assertion (%d)", result)
            updateControls(error: "开启失败，请重试。")
            return
        }

        assertionID = newAssertion
        updateControls()
    }

    private func updateControls(error: String? = nil) {
        let active = assertionID != nil
        let description = active ? "屏幕常亮已开启" : "屏幕常亮已暂停"
        let symbol = NSImage(systemSymbolName: active ? "sun.max.fill" : "sun.max", accessibilityDescription: description)
        symbol?.isTemplate = true
        statusItem.button?.image = symbol
        statusItem.button?.toolTip = description
        toggleItem.title = active ? "暂停屏幕常亮" : "开启屏幕常亮"
        toggleButton.title = active ? "暂停" : "恢复"
        statusLabel.stringValue = description
        let detail = active ? "关闭窗口后仍会保持常亮。" : "屏幕将按系统设置自动熄屏。"
        detailLabel.stringValue = error ?? detail
    }
}

let app = NSApplication.shared
let delegate = ScreenAwakeApp()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
