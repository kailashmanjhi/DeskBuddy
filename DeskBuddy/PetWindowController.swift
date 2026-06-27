import AppKit
import Combine
import SwiftUI

final class PetWindowController: NSWindowController {
    private let settings: SettingsStore
    private let petState: PetState
    private let focusTimer: FocusTimerManager
    private let notesManager = NotesManager.shared
    private var popover: NSPopover?
    private var cancellables = Set<AnyCancellable>()

    init(settings: SettingsStore, petState: PetState, focusTimer: FocusTimerManager) {
        self.settings = settings
        self.petState = petState
        self.focusTimer = focusTimer

        let size = Self.contentSize(forPetSize: CGFloat(settings.petSize))
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: size, height: size),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.styleMask = [.borderless]
        panel.isMovableByWindowBackground = false
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true

        super.init(window: panel)

        let hostingView = DraggableHostingView(
            rootView: PetView(
                settings: settings,
                petState: petState
            ),
            onClick: { [weak self] sourceView in
                self?.showPopover(relativeTo: sourceView)
            },
            onRightClick: { [weak self] event, sourceView in
                self?.showContextMenu(for: event, in: sourceView)
            },
            onDragEnd: { [weak self] in
                self?.clampWindowToVisibleScreen()
                self?.saveCurrentPosition()
            }
        )
        configureTransparentLayer(for: hostingView)
        panel.contentView = hostingView
        configureTransparentLayer(for: panel.contentView)

        applyAlwaysOnTop()
        observeSettings()
        restoreOrPlaceNearBottomRight()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func showPet() {
        guard let window else { return }
        if !isFrameInsideVisibleScreen(window.frame) {
            placeNearBottomRight()
        }
        window.orderFrontRegardless()
    }

    func startFocus() {
        settings.sleepMode = false
        focusTimer.start()
    }

    func pauseFocus() {
        focusTimer.pause()
    }

    func resumeFocus() {
        settings.sleepMode = false
        focusTimer.resume()
    }

    func stopFocus() {
        focusTimer.stop()
        popover?.performClose(nil)
    }

    func toggleSleepMode() {
        settings.sleepMode.toggle()
    }

    func saveCurrentPosition() {
        guard let origin = window?.frame.origin else { return }
        settings.savePetOrigin(origin)
    }

    private func observeSettings() {
        settings.$alwaysOnTop
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.applyAlwaysOnTop() }
            .store(in: &cancellables)

        settings.$petSize
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] size in
                self?.resizePet(to: CGFloat(size))
            }
            .store(in: &cancellables)
    }

    private func applyAlwaysOnTop() {
        window?.level = settings.alwaysOnTop ? .floating : .normal
    }

    private func configureTransparentLayer(for view: NSView?) {
        view?.wantsLayer = true
        view?.layer?.backgroundColor = NSColor.clear.cgColor
        view?.layer?.isOpaque = false
        view?.layer?.masksToBounds = false
    }

    private func resizePet(to size: CGFloat) {
        guard let window else { return }
        var frame = window.frame
        let contentSize = Self.contentSize(forPetSize: size)
        frame.size = NSSize(width: contentSize, height: contentSize)
        window.setFrame(frame, display: true)
        saveCurrentPosition()
    }

    private static func contentSize(forPetSize petSize: CGFloat) -> CGFloat {
        petSize + 2
    }

    private func restoreOrPlaceNearBottomRight() {
        guard let window else { return }

        if let savedOrigin = settings.savedPetOrigin {
            let savedFrame = NSRect(origin: savedOrigin, size: window.frame.size)
            if isFrameInsideVisibleScreen(savedFrame) {
                window.setFrameOrigin(savedOrigin)
                return
            }
        }

        placeNearBottomRight()
    }

    private func placeNearBottomRight() {
        guard let window else { return }

        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let margin: CGFloat = 32
        let frame = window.frame
        let origin = NSPoint(
            x: screen.maxX - frame.width - margin,
            y: screen.minY + margin
        )
        window.setFrameOrigin(origin)
        settings.savePetOrigin(origin)
    }

    private func clampWindowToVisibleScreen() {
        guard let window else { return }

        let frame = window.frame
        let screen = NSScreen.screens.first { screen in
            screen.visibleFrame.intersects(frame)
        } ?? NSScreen.main

        guard let visibleFrame = screen?.visibleFrame else { return }

        let clampedX = min(max(frame.minX, visibleFrame.minX), visibleFrame.maxX - frame.width)
        let clampedY = min(max(frame.minY, visibleFrame.minY), visibleFrame.maxY - frame.height)
        let clampedOrigin = NSPoint(x: clampedX, y: clampedY)

        if clampedOrigin != frame.origin {
            window.setFrameOrigin(clampedOrigin)
        }
    }

    private func isFrameInsideVisibleScreen(_ frame: NSRect) -> Bool {
        NSScreen.screens.contains { screen in
            screen.visibleFrame.insetBy(dx: -8, dy: -8).contains(frame)
        }
    }

    private func showPopover(relativeTo sourceView: NSView) {
        if popover?.isShown == true {
            popover?.performClose(nil)
            return
        }

        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.contentSize = NSSize(width: 220, height: 260)
        popover.contentViewController = NSHostingController(
            rootView: QuickPanelView(
                settings: settings,
                petState: petState,
                focusTimer: focusTimer,
                onQuickNote: { [weak self, weak popover, weak sourceView] in
                    popover?.performClose(nil)

                    guard let sourceView else { return }
                    DispatchQueue.main.async {
                        self?.showQuickNote(relativeTo: sourceView)
                    }
                },
                onBuddyPicker: { [weak self, weak popover, weak sourceView] in
                    popover?.performClose(nil)

                    guard let sourceView else { return }
                    DispatchQueue.main.async {
                        self?.showBuddyPicker(relativeTo: sourceView)
                    }
                },
                onClose: { [weak popover] in popover?.performClose(nil) }
            )
        )

        self.popover = popover
        popover.show(relativeTo: sourceView.bounds, of: sourceView, preferredEdge: .minY)
    }

    private func showQuickNote(relativeTo sourceView: NSView) {
        if popover?.isShown == true {
            popover?.performClose(nil)
        }

        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.contentSize = NSSize(width: 292, height: 250)
        popover.contentViewController = NSHostingController(
            rootView: QuickNoteView(
                notesManager: notesManager,
                onSave: { [weak self, weak popover] in
                    popover?.performClose(nil)
                    self?.showNoteSavedConfirmation()
                },
                onCancel: { [weak popover] in
                    popover?.performClose(nil)
                }
            )
        )

        self.popover = popover
        popover.show(relativeTo: sourceView.bounds, of: sourceView, preferredEdge: .minY)
    }

    private func showBuddyPicker(relativeTo sourceView: NSView) {
        if popover?.isShown == true {
            popover?.performClose(nil)
        }

        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.contentSize = NSSize(width: 236, height: 150)
        popover.contentViewController = NSHostingController(
            rootView: BuddyPickerView(
                settings: settings,
                onSelect: { [weak popover] in
                    popover?.performClose(nil)
                }
            )
        )

        self.popover = popover
        popover.show(relativeTo: sourceView.bounds, of: sourceView, preferredEdge: .minY)
    }

    private func showNoteSavedConfirmation() {
        petState.didCompleteFocus = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { [weak self] in
            guard let self, self.petState.focusTimerState != .completed else { return }
            self.petState.didCompleteFocus = false
        }
    }

    private func showContextMenu(for event: NSEvent, in sourceView: NSView) {
        let menu = NSMenu()
        addFocusMenuItems(to: menu)
        menu.addItem(menuItem("Quick Note", action: #selector(showQuickNoteFromMenu)))
        menu.addItem(menuItem("Open Notes Folder", action: #selector(openNotesFolderFromMenu)))
        menu.addItem(buddySubmenuItem())
        menu.addItem(.separator())

        let alwaysOnTopItem = menuItem("Always on Top", action: #selector(toggleAlwaysOnTopFromMenu))
        alwaysOnTopItem.state = settings.alwaysOnTop ? .on : .off
        menu.addItem(alwaysOnTopItem)

        let sleepTitle = settings.sleepMode ? "Wake" : "Sleep"
        menu.addItem(menuItem(sleepTitle, action: #selector(toggleSleepFromMenu)))
        menu.addItem(.separator())
        menu.addItem(menuItem("Quit DeskBuddy", action: #selector(quitFromMenu)))

        NSMenu.popUpContextMenu(menu, with: event, for: sourceView)
    }

    private func addFocusMenuItems(to menu: NSMenu) {
        switch petState.focusTimerState {
        case .idle, .completed:
            menu.addItem(menuItem("Start 25 min Focus", action: #selector(startFocusFromMenu)))
        case .running:
            menu.addItem(menuItem("Pause Focus", action: #selector(pauseFocusFromMenu)))
            menu.addItem(menuItem("Stop Focus", action: #selector(stopFocusFromMenu)))
        case .paused:
            menu.addItem(menuItem("Resume Focus", action: #selector(resumeFocusFromMenu)))
            menu.addItem(menuItem("Stop Focus", action: #selector(stopFocusFromMenu)))
        }
    }

    private func menuItem(_ title: String, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    private func buddySubmenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: "Buddy", action: nil, keyEquivalent: "")
        let submenu = NSMenu(title: "Buddy")

        for buddy in BuddyType.allCases {
            let buddyItem = NSMenuItem(title: buddy.displayName, action: #selector(selectBuddyFromMenu(_:)), keyEquivalent: "")
            buddyItem.target = self
            buddyItem.representedObject = buddy.rawValue
            buddyItem.state = settings.selectedBuddy == buddy ? .on : .off
            submenu.addItem(buddyItem)
        }

        item.submenu = submenu
        return item
    }

    @objc private func startFocusFromMenu() {
        startFocus()
    }

    @objc private func pauseFocusFromMenu() {
        pauseFocus()
    }

    @objc private func resumeFocusFromMenu() {
        resumeFocus()
    }

    @objc private func stopFocusFromMenu() {
        stopFocus()
    }

    @objc private func showQuickNoteFromMenu() {
        guard let contentView = window?.contentView else { return }
        showQuickNote(relativeTo: contentView)
    }

    @objc private func openNotesFolderFromMenu() {
        notesManager.openNotesFolder()
    }

    @objc private func selectBuddyFromMenu(_ sender: NSMenuItem) {
        guard let rawValue = sender.representedObject as? String,
              let buddy = BuddyType(rawValue: rawValue) else {
            return
        }

        settings.selectedBuddy = buddy
    }

    @objc private func toggleAlwaysOnTopFromMenu() {
        settings.alwaysOnTop.toggle()
    }

    @objc private func toggleSleepFromMenu() {
        toggleSleepMode()
    }

    @objc private func quitFromMenu() {
        saveCurrentPosition()
        NSApp.terminate(nil)
    }
}

private final class DraggableHostingView<Content: View>: NSHostingView<Content> {
    private let dragThreshold: CGFloat = 3
    private var initialMouseScreenLocation: NSPoint?
    private var initialWindowOrigin: NSPoint?
    private var didDrag = false

    var onClick: (NSView) -> Void
    var onRightClick: (NSEvent, NSView) -> Void
    var onDragEnd: () -> Void

    override var acceptsFirstResponder: Bool { true }
    override var isOpaque: Bool { false }
    override var allowsVibrancy: Bool { false }

    required init(
        rootView: Content,
        onClick: @escaping (NSView) -> Void,
        onRightClick: @escaping (NSEvent, NSView) -> Void,
        onDragEnd: @escaping () -> Void
    ) {
        self.onClick = onClick
        self.onRightClick = onRightClick
        self.onDragEnd = onDragEnd
        super.init(rootView: rootView)
        configureLayer()
    }

    required init(rootView: Content) {
        self.onClick = { _ in }
        self.onRightClick = { _, _ in }
        self.onDragEnd = {}
        super.init(rootView: rootView)
        configureLayer()
    }

    private func configureLayer() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        layer?.isOpaque = false
        layer?.masksToBounds = false
        layerContentsRedrawPolicy = .onSetNeedsDisplay
    }

    @available(*, unavailable)
    required dynamic init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        configureLayer()
        window?.isOpaque = false
        window?.backgroundColor = .clear
        window?.hasShadow = false
        window?.styleMask = [.borderless]
    }

    override func mouseDown(with event: NSEvent) {
        initialMouseScreenLocation = NSEvent.mouseLocation
        initialWindowOrigin = window?.frame.origin
        didDrag = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard let window,
              let initialMouseScreenLocation,
              let initialWindowOrigin else {
            return
        }

        let currentMouseLocation = NSEvent.mouseLocation
        let deltaX = currentMouseLocation.x - initialMouseScreenLocation.x
        let deltaY = currentMouseLocation.y - initialMouseScreenLocation.y

        if abs(deltaX) > dragThreshold || abs(deltaY) > dragThreshold {
            didDrag = true
        }

        window.setFrameOrigin(NSPoint(
            x: initialWindowOrigin.x + deltaX,
            y: initialWindowOrigin.y + deltaY
        ))
    }

    override func mouseUp(with event: NSEvent) {
        defer {
            initialMouseScreenLocation = nil
            initialWindowOrigin = nil
        }

        if didDrag {
            onDragEnd()
        } else {
            onClick(self)
        }
    }

    override func rightMouseDown(with event: NSEvent) {
        onRightClick(event, self)
    }
}
