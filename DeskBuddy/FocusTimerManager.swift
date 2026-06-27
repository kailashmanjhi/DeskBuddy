import Foundation
import UserNotifications

final class FocusTimerManager: ObservableObject {
    static let defaultDurationMinutes = 25

    let state: PetState

    private enum Keys {
        static let notificationPermissionRequested = "notifications.permissionRequested"
    }

    private let defaults: UserDefaults
    private var timer: Timer?
    private var endDate: Date?

    init(state: PetState, defaults: UserDefaults = .standard) {
        self.state = state
        self.defaults = defaults
    }

    var isActive: Bool {
        state.isFocusActive
    }

    func start(durationMinutes: Int = defaultDurationMinutes) {
        requestNotificationPermissionIfNeeded()

        timer?.invalidate()
        let duration = max(1, durationMinutes) * 60
        endDate = Date().addingTimeInterval(TimeInterval(duration))
        state.focusRemainingSeconds = duration
        state.focusTimerState = .running
        state.didCompleteFocus = false
        scheduleTimer()
    }

    func pause() {
        guard state.focusTimerState == .running else { return }
        tick()
        timer?.invalidate()
        timer = nil
        endDate = nil
        state.focusTimerState = .paused
    }

    func resume() {
        guard state.focusTimerState == .paused, state.focusRemainingSeconds > 0 else { return }
        endDate = Date().addingTimeInterval(TimeInterval(state.focusRemainingSeconds))
        state.focusTimerState = .running
        state.didCompleteFocus = false
        scheduleTimer()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        endDate = nil
        state.focusRemainingSeconds = Self.defaultDurationMinutes * 60
        state.focusTimerState = .idle
        state.didCompleteFocus = false
    }

    func complete() {
        timer?.invalidate()
        timer = nil
        endDate = nil
        state.focusRemainingSeconds = 0
        state.focusTimerState = .completed
        state.didCompleteFocus = true

        showCompletionNotification()

        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard self?.state.focusTimerState == .completed else { return }
            self?.state.didCompleteFocus = false
            self?.state.focusRemainingSeconds = Self.defaultDurationMinutes * 60
            self?.state.focusTimerState = .idle
        }
    }

    private func scheduleTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.tick()
        }
        timer?.tolerance = 0.25
    }

    private func tick() {
        guard state.focusTimerState == .running else {
            timer?.invalidate()
            timer = nil
            endDate = nil
            return
        }

        guard let endDate else {
            stop()
            return
        }

        let remaining = max(0, Int(ceil(endDate.timeIntervalSinceNow)))
        state.focusRemainingSeconds = remaining

        if remaining == 0 {
            complete()
        }
    }

    private func showCompletionNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Focus complete"
        content.body = "Nice work. Time for a short break."
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "deskbuddy.focus.complete.\(UUID().uuidString)",
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }

    private func requestNotificationPermissionIfNeeded() {
        guard !defaults.bool(forKey: Keys.notificationPermissionRequested) else {
            return
        }

        defaults.set(true, forKey: Keys.notificationPermissionRequested)
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }
}
