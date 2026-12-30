import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let controller = WheelController()
    private let defaults = UserDefaults.standard
    private var statusItem: NSStatusItem!
    private let statusLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private lazy var permission = item("Allow Accessibility Access…", #selector(openPermission))
    private lazy var enabled = item("Smooth Scrolling", #selector(toggleEnabled))
    private lazy var reversed = item("Reverse Direction", #selector(toggleReversed))
    private lazy var login = item("Open at Login", #selector(toggleLogin))
    private let slider = NSSlider(value: 1, minValue: 0.7, maxValue: 1.3, target: nil, action: nil)

    func applicationDidFinishLaunching(_ notification: Notification) {
        defaults.register(defaults: ["enabled": true, "reversed": false, "strength": 1.0])
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.menu = makeMenu()
        controller.onStatusChange = { [weak self] in self?.show($0) }
        controller.strength = defaults.double(forKey: "strength")
        controller.reversed = defaults.bool(forKey: "reversed")
        controller.isEnabled = defaults.bool(forKey: "enabled")
        controller.start()
        show(controller.status)
        if !AXIsProcessTrusted() { askForPermission() }
    }

    private func item(_ title: String, _ action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self
        let strengthItem = NSMenuItem()
        let label = NSTextField(labelWithString: "Swipe Strength")
        label.font = .menuFont(ofSize: 0)
        slider.doubleValue = defaults.double(forKey: "strength")
        slider.numberOfTickMarks = 7
        slider.allowsTickMarkValuesOnly = true
        slider.target = self
        slider.action = #selector(changeStrength)
        slider.setAccessibilityLabel("Swipe Strength")
        let stack = NSStackView(views: [label, slider])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.edgeInsets = NSEdgeInsets(top: 4, left: 24, bottom: 4, right: 16)
        stack.frame = NSRect(x: 0, y: 0, width: 240, height: 56)
        strengthItem.view = stack
        menu.items = [statusLine, permission, .separator(), enabled, reversed, strengthItem, .separator(), login,
                      item("Swipewheel on GitHub", #selector(openWebsite)), .separator(),
                      NSMenuItem(title: "Quit Swipewheel", action: #selector(NSApplication.terminate), keyEquivalent: "q")]
        return menu
    }

    func menuWillOpen(_ menu: NSMenu) {
        controller.refresh()
        show(controller.status)
        enabled.state = controller.isEnabled ? .on : .off
        reversed.state = controller.reversed ? .on : .off
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    private func show(_ status: WheelController.Status) {
        statusLine.title = switch status {
        case .off: "Off"
        case .needsPermission: "Needs Accessibility access"
        case .needsTrackpad: "No trackpad found"
        case .waiting: "Waiting for iPhone Mirroring"
        case .active: "Active in iPhone Mirroring"
        }
        permission.isHidden = status != .needsPermission
        let image = NSImage(systemSymbolName: status == .active ? "computermouse.fill" : "computermouse", accessibilityDescription: "Swipewheel: \(statusLine.title)")
        image?.isTemplate = true
        statusItem.button?.image = image
        statusItem.button?.appearsDisabled = status == .off
    }

    private func askForPermission() {
        AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
    }

    @objc private func openPermission() {
        askForPermission()
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
    @objc private func toggleEnabled() {
        controller.isEnabled.toggle()
        defaults.set(controller.isEnabled, forKey: "enabled")
    }
    @objc private func toggleReversed() {
        controller.reversed.toggle()
        defaults.set(controller.reversed, forKey: "reversed")
    }
    @objc private func changeStrength() {
        controller.strength = slider.doubleValue
        defaults.set(slider.doubleValue, forKey: "strength")
    }
    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() } else { try SMAppService.mainApp.register() }
        } catch {
            NSApp.activate()
            NSAlert(error: error).runModal()
        }
    }
    @objc private func openWebsite() { NSWorkspace.shared.open(URL(string: "https://github.com/Saba-Burduli/swipewheel")!) }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
