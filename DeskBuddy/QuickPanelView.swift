import SwiftUI
import UserNotifications

struct QuickPanelView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var petState: PetState
    let focusTimer: FocusTimerManager
    let onQuickNote: () -> Void
    let onBuddyPicker: () -> Void
    let onClose: () -> Void

    @State private var showingSettings = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header

            if showingSettings {
                settingsControls
            }

            VStack(spacing: 3) {
                focusActions

                actionButton("Quick Note", systemImage: "note.text") {
                    onQuickNote()
                }

                actionButton("Change Buddy", systemImage: "person.crop.circle.badge.plus") {
                    onBuddyPicker()
                }

                actionButton("Stretch Reminder", systemImage: "figure.walk") {
                    NotificationHelper.show(title: "Stretch reminder", body: "Stand up, breathe, and loosen your shoulders.")
                    onClose()
                }

                actionButton(settings.sleepMode ? "Wake" : "Sleep", systemImage: "moon") {
                    settings.sleepMode.toggle()
                    onClose()
                }

                actionButton("Settings", systemImage: "gearshape") {
                    showingSettings.toggle()
                }
            }
        }
        .padding(12)
        .frame(width: 226)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: "circle.hexagongrid.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .symbolRenderingMode(.hierarchical)

            VStack(alignment: .leading, spacing: 1) {
                Text("DeskBuddy")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))

                Text(statusText)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if petState.isFocusActive {
                Text(petState.focusTimeLabel)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 2)
    }

    private var statusText: String {
        if settings.sleepMode {
            return "Sleep"
        }

        return petState.displayName
    }

    private var settingsControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Always on Top", isOn: $settings.alwaysOnTop)
                .focusable(false)
            Toggle("Idle Animation", isOn: $settings.idleAnimationEnabled)
                .focusable(false)

            VStack(alignment: .leading, spacing: 4) {
                Text("Size")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Slider(value: $settings.petSize, in: 72...140, step: 2)
                    .focusable(false)
            }
        }
        .font(.system(size: 12))
        .padding(10)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    @ViewBuilder
    private var focusActions: some View {
        switch petState.focusTimerState {
        case .idle, .completed:
            actionButton("Start Focus", systemImage: "timer") {
                settings.sleepMode = false
                focusTimer.start()
                onClose()
            }
        case .running:
            actionButton("Pause Focus", systemImage: "pause") {
                focusTimer.pause()
                onClose()
            }
            actionButton("Stop Focus", systemImage: "stop") {
                focusTimer.stop()
                onClose()
            }
        case .paused:
            actionButton("Resume Focus", systemImage: "play") {
                settings.sleepMode = false
                focusTimer.resume()
                onClose()
            }
            actionButton("Stop Focus", systemImage: "stop") {
                focusTimer.stop()
                onClose()
            }
        }
    }

    private func actionButton(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        QuickPanelRowButton(title: title, systemImage: systemImage, action: action)
    }
}

private struct QuickPanelRowButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 18, height: 18)

                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.primary)

                Spacer(minLength: 8)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .background {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isHovered ? Color.primary.opacity(0.08) : Color.clear)
            }
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { isHovered = $0 }
    }
}

private enum NotificationHelper {
    static func show(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "deskbuddy.utility.\(UUID().uuidString)",
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }
}
