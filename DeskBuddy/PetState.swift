import Foundation

enum FocusTimerState {
    case idle
    case running
    case paused
    case completed
}

final class PetState: ObservableObject {
    @Published var focusTimerState: FocusTimerState = .idle
    @Published var focusRemainingSeconds = 25 * 60
    @Published var didCompleteFocus = false

    var isFocusActive: Bool {
        focusTimerState == .running || focusTimerState == .paused
    }

    var isFocusRunning: Bool {
        focusTimerState == .running
    }

    var isFocusPaused: Bool {
        focusTimerState == .paused
    }

    var displayName: String {
        switch focusTimerState {
        case .idle:
            return "Idle"
        case .running:
            return "Focus"
        case .paused:
            return "Paused"
        case .completed:
            return "Completed"
        }
    }

    var focusTimeLabel: String {
        let minutes = focusRemainingSeconds / 60
        let seconds = focusRemainingSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
