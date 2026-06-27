import AppKit
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, UNUserNotificationCenterDelegate {
    private var petWindowController: PetWindowController?
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        UNUserNotificationCenter.current().delegate = self

        let settings = SettingsStore.shared
        let petState = PetState()
        let focusTimer = FocusTimerManager(state: petState)

        petWindowController = PetWindowController(
            settings: settings,
            petState: petState,
            focusTimer: focusTimer
        )
        petWindowController?.showPet()
        configureStatusItem()
    }

    func applicationWillTerminate(_ notification: Notification) {
        petWindowController?.saveCurrentPosition()
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    private func configureStatusItem() {
        let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = NSImage(systemSymbolName: "pawprint.circle", accessibilityDescription: "DeskBuddy")
        statusItem.button?.imagePosition = .imageOnly
        statusItem.menu = makeStatusMenu()
        self.statusItem = statusItem
    }

    private func makeStatusMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self
        populateStatusMenu(menu)
        return menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        populateStatusMenu(menu)
    }

    private func populateStatusMenu(_ menu: NSMenu) {
        menu.removeAllItems()
        menu.addItem(menuItem("Show DeskBuddy", action: #selector(showDeskBuddy)))
        menu.addItem(menuItem("Start 25 min Focus", action: #selector(startFocus)))
        menu.addItem(menuItem(SettingsStore.shared.sleepMode ? "Wake" : "Sleep", action: #selector(toggleSleep)))
        menu.addItem(.separator())
        menu.addItem(menuItem("Quit DeskBuddy", action: #selector(quitDeskBuddy)))
    }

    private func menuItem(_ title: String, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func showDeskBuddy() {
        petWindowController?.showPet()
    }

    @objc private func startFocus() {
        petWindowController?.startFocus()
    }

    @objc private func toggleSleep() {
        petWindowController?.toggleSleepMode()
        statusItem?.menu = makeStatusMenu()
    }

    @objc private func quitDeskBuddy() {
        petWindowController?.saveCurrentPosition()
        NSApp.terminate(nil)
    }
}
