import AppKit
import OSLog
import ServiceManagement
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, UNUserNotificationCenterDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private lazy var watcher = KeyWatcher { [weak self] in self?.caught() }
    private var timer: Timer?
    private var notificationsOn = false
    private var bell: Process?
    private let log = Logger(subsystem: "local.swear-jar", category: "notifications")

    func applicationDidFinishLaunching(_ notification: Notification) {
        let isFirstRun = (try? Files.prepare()) ?? false

        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: .alert) { [log] granted, error in
            log.notice("Permission granted: \(granted), error: \(error.map { "\($0)" } ?? "none", privacy: .public)")
        }
        center.getNotificationSettings { [log] in log.notice("Settings: \($0, privacy: .public)") }
        CGRequestListenEventAccess()
        CGRequestScreenCaptureAccess()
        openAtLoginByDefault()

        refresh()
        timer = .scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in self?.refresh() }
        if isFirstRun { editWordList() }
    }

    // MARK: Catching a word

    private func caught() {
        ringBell()
        Screenshot.take { file in
            let note = UNMutableNotificationContent()
            note.title = "Christ Watches"
            note.body = file != nil
                ? "Pray a Jesus Prayer. Click to see screenshot"
                : "Pray a Jesus Prayer. The screenshot failed"
            UNUserNotificationCenter.current().add(UNNotificationRequest(
                identifier: file?.lastPathComponent ?? UUID().uuidString, content: note, trigger: nil))
        }
    }

    /// Rung here because macOS 26.6 ignores an app's own notification sounds.
    private func ringBell() {
        guard let file = Bundle.main.path(forResource: "church-bell", ofType: "m4a") else { return }
        if let bell, bell.isRunning { bell.terminate() }
        let player = Process()
        player.executableURL = URL(filePath: "/usr/bin/afplay")
        player.arguments = [file]
        try? player.run()
        bell = player
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        done([.banner, .list])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler done: @escaping () -> Void) {
        let file = Files.screenshots.appending(path: response.notification.request.identifier)
        NSWorkspace.shared.open(FileManager.default.fileExists(atPath: file.path) ? file : Files.screenshots)
        done()
    }

    // MARK: Menu

    private var canSeeScreen: Bool { CGPreflightScreenCaptureAccess() }
    private let christ: NSImage? = {
        let image = NSImage(named: "menu-bar")
        image?.size = NSSize(width: 18, height: 18)
        image?.accessibilityDescription = "Christ Watches is on"
        return image
    }()
    private lazy var warning = NSImage(
        systemSymbolName: "exclamationmark.triangle", accessibilityDescription: "Christ Watches needs permission")
    private var isReady: Bool { watcher.isWatching && canSeeScreen && notificationsOn }

    private func refresh() {
        watcher.start()
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let on = settings.authorizationStatus == .authorized && settings.alertStyle != .none
            DispatchQueue.main.async { self.show(notificationsOn: on) }
        }
    }

    private func show(notificationsOn: Bool) {
        self.notificationsOn = notificationsOn
        let image = isReady ? christ : warning
        if statusItem.button?.image !== image { statusItem.button?.image = image }
        // Hand back memory the app is done with, which macOS otherwise leaves it holding.
        malloc_zone_pressure_relief(nil, 0)
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        refresh()
        menu.removeAllItems()
        if !watcher.isWatching { add("Allow Input Monitoring…", #selector(openInputMonitoring), to: menu) }
        if !canSeeScreen { add("Allow Screen Recording…", #selector(openScreenRecording), to: menu) }
        if !notificationsOn { add("Allow Notifications…", #selector(openNotifications), to: menu) }
        if isReady { menu.addItem(withTitle: "Watching", action: nil, keyEquivalent: "") }
        menu.addItem(.separator())
        add("Show Screenshots", #selector(showScreenshots), to: menu)
        add("Edit Word List", #selector(editWordList), to: menu)
        menu.addItem(.separator())
        add("Open at Login", #selector(toggleLogin), to: menu).state =
            SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(withTitle: "Quit Christ Watches", action: #selector(NSApplication.terminate), keyEquivalent: "q")
    }

    @discardableResult
    private func add(_ title: String, _ action: Selector, to menu: NSMenu) -> NSMenuItem {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func openInputMonitoring() { openPrivacySettings("Privacy_ListenEvent") }
    @objc private func openScreenRecording() { openPrivacySettings("Privacy_ScreenCapture") }

    @objc private func openNotifications() {
        NSWorkspace.shared.open(URL(
            string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=local.swear-jar")!)
    }

    private func openPrivacySettings(_ pane: String) {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)")!)
    }

    @objc private func showScreenshots() {
        _ = try? Files.prepare()
        NSWorkspace.shared.open(Files.screenshots)
    }

    @objc private func editWordList() {
        _ = try? Files.prepare()
        NSWorkspace.shared.open(Files.wordList)
    }

    /// Turns on Open at Login one time, so unchecking it in the menu sticks.
    private func openAtLoginByDefault() {
        let alreadySet = "turnedOnOpenAtLogin"
        if UserDefaults.standard.bool(forKey: alreadySet) { return }
        try? SMAppService.mainApp.register()
        UserDefaults.standard.set(SMAppService.mainApp.status == .enabled, forKey: alreadySet)
    }

    @objc private func toggleLogin() {
        let login = SMAppService.mainApp
        do {
            if login.status == .enabled { try login.unregister() } else { try login.register() }
        } catch {
            NSAlert(error: error).runModal()
        }
    }
}
