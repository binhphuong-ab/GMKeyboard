import AppKit
import ApplicationServices
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let keyboard = KeyboardController()
    private var statusItem: NSStatusItem!
    private var permissionTimer: Timer?

    private let enableItem = NSMenuItem(title: "Bật gõ tiếng Việt", action: #selector(toggleEnabled), keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "Khởi động cùng máy", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
    private let permissionItem = NSMenuItem(title: "⚠︎ Cấp quyền Trợ năng…", action: #selector(openAccessibilitySettings), keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        buildMenu()

        // Đổi ứng dụng -> kết thúc từ đang gõ.
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.keyboard.engine.reset()
        }

        setUpLaunchAtLoginOnce()
        startKeyboard()
        refresh()
    }

    // MARK: - Khởi động cùng máy

    /// Lần chạy đầu tiên: tự bật khởi động cùng máy. Sau đó tôn trọng lựa chọn trong menu.
    private func setUpLaunchAtLoginOnce() {
        let key = "didSetUpLaunchAtLogin"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        try? SMAppService.mainApp.register()
        UserDefaults.standard.set(true, forKey: key)
    }

    @objc private func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() } else { try service.register() }
        } catch {
            NSLog("GMKeyboard: launch at login error: \(error)")
        }
        refresh()
    }

    // MARK: - Quyền Trợ năng & event tap

    private func startKeyboard() {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        if AXIsProcessTrustedWithOptions(opts), keyboard.start() {
            refresh()
            return
        }
        // Chờ người dùng cấp quyền rồi tự khởi động.
        permissionTimer?.invalidate()
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] t in
            guard let self, AXIsProcessTrusted(), self.keyboard.start() else { return }
            t.invalidate()
            self.refresh()
        }
    }

    @objc private func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    // MARK: - Menu

    private func buildMenu() {
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false

        for item in [enableItem, permissionItem, loginItem] { item.target = self }

        menu.addItem(permissionItem)
        menu.addItem(enableItem)
        menu.addItem(.separator())
        for title in ["Kiểu gõ: VNI", "Bảng mã: Unicode"] {
            let info = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            info.isEnabled = false
            menu.addItem(info)
        }
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Thoát GMKeyboard", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        statusItem.menu = menu
    }

    func menuWillOpen(_ menu: NSMenu) { refresh() }

    private func refresh() {
        enableItem.state = keyboard.enabled ? .on : .off
        permissionItem.isHidden = keyboard.isRunning
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off

        let title: String
        if !keyboard.isRunning { title = "⚠︎" }
        else if !keyboard.enabled { title = "EN" }
        else { title = "VNI" }
        statusItem.button?.title = title
        statusItem.button?.toolTip = keyboard.enabled ? "GMKeyboard — VNI" : "GMKeyboard — tắt"
    }

    @objc private func toggleEnabled() {
        keyboard.enabled.toggle()
        refresh()
    }
}
