import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {

    private enum Mode {
        case off
        case indefinite
        case until(Date)
    }

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private let blocker = SleepBlocker()

    private var mode: Mode = .off
    private var expiryWorkItem: DispatchWorkItem?
    private var selectedItem: NSMenuItem?

    private let statusInfoItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let indefiniteItem = NSMenuItem(title: "Süresiz Açık Tut", action: nil, keyEquivalent: "")
    private let fifteenItem = NSMenuItem(title: "15 Dakika", action: nil, keyEquivalent: "")
    private let thirtyItem = NSMenuItem(title: "30 Dakika", action: nil, keyEquivalent: "")
    private let oneHourItem = NSMenuItem(title: "1 Saat", action: nil, keyEquivalent: "")
    private let twoHoursItem = NSMenuItem(title: "2 Saat", action: nil, keyEquivalent: "")
    private let offItem = NSMenuItem(title: "Kapat", action: nil, keyEquivalent: "")
    private let launchAtLoginItem = NSMenuItem(title: "Girişte Başlat", action: nil, keyEquivalent: "")
    private let quitItem = NSMenuItem(title: "Çıkış", action: nil, keyEquivalent: "")

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenu()
        refreshUI()
    }

    func applicationWillTerminate(_ notification: Notification) {
        expiryWorkItem?.cancel()
        expiryWorkItem = nil
        blocker.release()
    }

    // MARK: - Menu setup

    private func setupMenu() {
        menu.delegate = self
        menu.autoenablesItems = false

        statusInfoItem.isEnabled = false
        menu.addItem(statusInfoItem)
        menu.addItem(.separator())

        configure(indefiniteItem, action: #selector(startIndefinite(_:)))
        configure(fifteenItem, action: #selector(startFifteen(_:)))
        configure(thirtyItem, action: #selector(startThirty(_:)))
        configure(oneHourItem, action: #selector(startOneHour(_:)))
        configure(twoHoursItem, action: #selector(startTwoHours(_:)))
        configure(offItem, action: #selector(stopKeepAwake(_:)))

        menu.addItem(indefiniteItem)
        menu.addItem(fifteenItem)
        menu.addItem(thirtyItem)
        menu.addItem(oneHourItem)
        menu.addItem(twoHoursItem)
        menu.addItem(offItem)
        menu.addItem(.separator())

        configure(launchAtLoginItem, action: #selector(toggleLaunchAtLogin(_:)))
        configure(quitItem, action: #selector(quit(_:)))
        menu.addItem(launchAtLoginItem)
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func configure(_ item: NSMenuItem, action: Selector) {
        item.target = self
        item.action = action
    }

    // MARK: - Actions

    @objc private func startIndefinite(_ sender: NSMenuItem) {
        activate(mode: .indefinite, item: sender)
    }

    @objc private func startFifteen(_ sender: NSMenuItem) {
        activate(mode: .until(Date().addingTimeInterval(15 * 60)), item: sender)
    }

    @objc private func startThirty(_ sender: NSMenuItem) {
        activate(mode: .until(Date().addingTimeInterval(30 * 60)), item: sender)
    }

    @objc private func startOneHour(_ sender: NSMenuItem) {
        activate(mode: .until(Date().addingTimeInterval(60 * 60)), item: sender)
    }

    @objc private func startTwoHours(_ sender: NSMenuItem) {
        activate(mode: .until(Date().addingTimeInterval(2 * 60 * 60)), item: sender)
    }

    @objc private func stopKeepAwake(_ sender: NSMenuItem) {
        deactivate()
        refreshUI()
    }

    @objc private func toggleLaunchAtLogin(_ sender: NSMenuItem) {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            NSSound.beep()
        }
        refreshUI()
    }

    @objc private func quit(_ sender: NSMenuItem) {
        NSApp.terminate(nil)
    }

    // MARK: - State

    private func activate(mode newMode: Mode, item: NSMenuItem?) {
        guard blocker.acquire(reason: "Uykugeç ekranın uykuya geçmesini engelliyor") else {
            NSSound.beep()
            return
        }

        cancelExpiry()
        mode = newMode
        selectedItem = item

        if case .until(let deadline) = newMode {
            scheduleExpiry(at: deadline)
        }

        refreshUI()
    }

    private func deactivate() {
        cancelExpiry()
        blocker.release()
        mode = .off
        selectedItem = nil
    }

    private func scheduleExpiry(at deadline: Date) {
        let workItem = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.deactivate()
            self.refreshUI()
        }
        expiryWorkItem = workItem

        let delay = max(0, deadline.timeIntervalSinceNow)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
    }

    private func cancelExpiry() {
        expiryWorkItem?.cancel()
        expiryWorkItem = nil
    }

    private var isActive: Bool {
        if case .off = mode { return false }
        return true
    }

    private func statusText() -> String {
        switch mode {
        case .off:
            return "Durum: Kapalı"
        case .indefinite:
            return "Durum: Aktif (Süresiz)"
        case .until(let deadline):
            let remaining = max(0, Int(ceil(deadline.timeIntervalSinceNow / 60)))
            return "Durum: Aktif · Kalan: \(remaining) dk"
        }
    }

    private func refreshUI() {
        statusInfoItem.title = statusText()
        offItem.isEnabled = isActive

        let launchEnabled = SMAppService.mainApp.status == .enabled
        launchAtLoginItem.state = launchEnabled ? .on : .off

        for item in [indefiniteItem, fifteenItem, thirtyItem, oneHourItem, twoHoursItem] {
            item.state = (item === selectedItem) ? .on : .off
        }

        let symbol = isActive ? "cup.and.saucer.fill" : "cup.and.saucer"
        if let image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Uykugeç") {
            image.isTemplate = true
            statusItem.button?.image = image
        }
        statusItem.button?.toolTip = statusText()
    }

    // MARK: - NSMenuDelegate

    func menuWillOpen(_ menu: NSMenu) {
        // Remaining minutes are computed only when the menu opens.
        statusInfoItem.title = statusText()
        offItem.isEnabled = isActive
        launchAtLoginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }
}
