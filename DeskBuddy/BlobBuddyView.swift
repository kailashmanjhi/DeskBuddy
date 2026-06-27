import SwiftUI

struct BlobBuddyView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var petState: PetState

    @Environment(\.colorScheme) private var colorScheme
    @State private var breathing = false
    @State private var isHovered = false
    @State private var completedBounce = false
    @State private var isBlinking = false
    @State private var blinkTask: Task<Void, Never>?
    @State private var gazeOffset: CGSize = .zero
    @State private var gazeTask: Task<Void, Never>?

    private var contentSize: CGFloat {
        settings.petSize + 2
    }

    private var shouldAnimateBreathing: Bool {
        settings.idleAnimationEnabled
            && !settings.sleepMode
            && !petState.didCompleteFocus
    }

    private var breathingScale: CGFloat {
        petState.isFocusActive ? 1.014 : 1.035
    }

    private var breathingDuration: Double {
        petState.isFocusActive ? 2.8 : 1.8
    }

    private var bodyGradient: LinearGradient {
        if settings.sleepMode {
            return LinearGradient(
                colors: colorScheme == .dark
                    ? [Color(red: 0.27, green: 0.31, blue: 0.39), Color(red: 0.18, green: 0.21, blue: 0.28)]
                    : [Color(red: 0.60, green: 0.66, blue: 0.75), Color(red: 0.45, green: 0.52, blue: 0.63)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }

        if petState.didCompleteFocus {
            return LinearGradient(
                colors: colorScheme == .dark
                    ? [Color(red: 0.92, green: 0.46, blue: 0.18), Color(red: 0.72, green: 0.30, blue: 0.10)]
                    : [Color(red: 1.00, green: 0.84, blue: 0.24), Color(red: 0.96, green: 0.60, blue: 0.12)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }

        if petState.isFocusPaused {
            return LinearGradient(
                colors: colorScheme == .dark
                    ? [Color(red: 0.19, green: 0.43, blue: 0.52), Color(red: 0.10, green: 0.28, blue: 0.40)]
                    : [Color(red: 0.36, green: 0.68, blue: 0.76), Color(red: 0.15, green: 0.47, blue: 0.64)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }

        if petState.isFocusRunning {
            return LinearGradient(
                colors: colorScheme == .dark
                    ? [Color(red: 0.17, green: 0.55, blue: 0.66), Color(red: 0.08, green: 0.36, blue: 0.50)]
                    : [Color(red: 0.28, green: 0.76, blue: 0.86), Color(red: 0.07, green: 0.53, blue: 0.75)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }

        return LinearGradient(
            colors: colorScheme == .dark
                ? [Color(red: 0.34, green: 0.45, blue: 1.00), Color(red: 0.13, green: 0.23, blue: 0.72)]
                : [Color(red: 0.18, green: 0.74, blue: 1.00), Color(red: 0.04, green: 0.42, blue: 0.94)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var body: some View {
        ZStack {
            petBody
        }
        .frame(width: contentSize, height: contentSize)
        .background(Color.clear)
        .scaleEffect(scale)
        .animation(
            shouldAnimateBreathing ? .easeInOut(duration: breathingDuration).repeatForever(autoreverses: true) : .default,
            value: breathing
        )
        .animation(.spring(response: 0.24, dampingFraction: 0.45), value: completedBounce)
        .onHover { isHovered = $0 }
        .onAppear {
            breathing = shouldAnimateBreathing
            startBlinkingIfNeeded()
            startGazeIfNeeded()
        }
        .onChange(of: settings.idleAnimationEnabled) { _ in
            breathing = shouldAnimateBreathing
        }
        .onChange(of: settings.sleepMode) { _ in
            breathing = shouldAnimateBreathing
            if settings.sleepMode {
                stopBlinking()
                stopGaze()
            } else {
                startBlinkingIfNeeded()
                startGazeIfNeeded()
            }
        }
        .onChange(of: petState.isFocusActive) { _ in
            breathing = shouldAnimateBreathing
            restartGazeIfNeeded()
        }
        .onChange(of: petState.didCompleteFocus) { didComplete in
            guard didComplete else {
                breathing = shouldAnimateBreathing
                return
            }

            breathing = false
            completedBounce = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                completedBounce = false
            }
        }
        .onDisappear {
            stopBlinking()
            stopGaze()
        }
    }

    private var scale: CGFloat {
        if completedBounce {
            return 1.12
        }

        return shouldAnimateBreathing && breathing ? breathingScale : 1.0
    }

    private var petBody: some View {
        let bodyShape = RoundedRectangle(cornerRadius: settings.petSize * 0.30, style: .continuous)

        return ZStack {
            bodyShape
                .fill(bodyGradient)
                .overlay(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(colorScheme == .dark ? 0.20 : 0.30),
                            Color.white.opacity(0.00)
                        ],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                    .clipShape(bodyShape)
                )
                .overlay(
                    LinearGradient(
                        colors: [
                            Color.black.opacity(0.00),
                            Color.black.opacity(colorScheme == .dark ? 0.18 : 0.13)
                        ],
                        startPoint: .center,
                        endPoint: .bottomTrailing
                    )
                    .clipShape(bodyShape)
                )
                .overlay(
                    bodyShape
                        .stroke(Color.white.opacity(colorScheme == .dark ? 0.12 : 0.16), lineWidth: 1)
                        .clipShape(bodyShape)
                )

            VStack(spacing: settings.petSize * 0.08) {
                HStack(spacing: settings.petSize * 0.18) {
                    eye
                    eye
                }
                .offset(settings.sleepMode || isBlinking ? .zero : gazeOffset)
                .animation(.easeInOut(duration: 0.42), value: gazeOffset)

                if settings.sleepMode {
                    Capsule()
                        .fill(sleepMouthColor)
                        .frame(width: min(16, settings.petSize * 0.17), height: 2)
                } else if petState.isFocusPaused {
                    VStack(spacing: 1) {
                        Text(petState.focusTimeLabel)
                            .font(.system(size: min(14, max(13, settings.petSize * 0.15)), weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(colorScheme == .dark ? 0.88 : 0.90))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)

                        Text("paused")
                            .font(.system(size: min(10, max(9, settings.petSize * 0.105)), weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.66))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                } else if petState.isFocusRunning {
                    Text(petState.focusTimeLabel)
                        .font(.system(size: min(14, max(13, settings.petSize * 0.15)), weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(colorScheme == .dark ? 0.88 : 0.90))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .offset(y: -3)
                } else {
                    Capsule()
                        .fill(Color.black.opacity(colorScheme == .dark ? 0.18 : 0.16))
                        .frame(width: min(16, settings.petSize * 0.17), height: 2)
                }
            }
            .offset(y: -5)
        }
        .frame(width: settings.petSize, height: settings.petSize)
    }

    @ViewBuilder
    private var eye: some View {
        if settings.sleepMode || isBlinking {
            Capsule()
                .fill(eyeColor)
                .frame(
                    width: settings.petSize * 0.12,
                    height: settings.petSize * (settings.sleepMode ? 0.025 : 0.018)
                )
        } else {
            Circle()
                .fill(eyeColor)
                .frame(width: settings.petSize * 0.068, height: settings.petSize * 0.068)
        }
    }

    private var eyeColor: Color {
        if settings.sleepMode {
            return colorScheme == .dark
                ? Color(red: 0.10, green: 0.13, blue: 0.18)
                : Color(red: 0.25, green: 0.31, blue: 0.40)
        }

        return Color.primary.opacity(isHovered ? 0.96 : (colorScheme == .dark ? 0.88 : 0.72))
    }

    private var sleepMouthColor: Color {
        colorScheme == .dark
            ? Color(red: 0.12, green: 0.15, blue: 0.20)
            : Color(red: 0.30, green: 0.36, blue: 0.46)
    }

    private func startBlinkingIfNeeded() {
        guard !settings.sleepMode, blinkTask == nil else {
            return
        }

        blinkTask = Task {
            while !Task.isCancelled {
                let delay = UInt64.random(in: 4_000_000_000...8_000_000_000)
                try? await Task.sleep(nanoseconds: delay)

                guard !Task.isCancelled else { break }

                await MainActor.run {
                    guard !settings.sleepMode else { return }
                    withAnimation(.easeInOut(duration: 0.055)) {
                        isBlinking = true
                    }
                }

                let blinkDuration = UInt64.random(in: 100_000_000...140_000_000)
                try? await Task.sleep(nanoseconds: blinkDuration)

                guard !Task.isCancelled else { break }

                await MainActor.run {
                    withAnimation(.easeInOut(duration: 0.055)) {
                        isBlinking = false
                    }
                }
            }
        }
    }

    private func stopBlinking() {
        blinkTask?.cancel()
        blinkTask = nil
        isBlinking = false
    }

    private func startGazeIfNeeded() {
        guard !settings.sleepMode, gazeTask == nil else {
            return
        }

        gazeTask = Task {
            while !Task.isCancelled {
                let delay = petState.isFocusActive
                    ? UInt64.random(in: 6_000_000_000...10_000_000_000)
                    : UInt64.random(in: 2_500_000_000...6_000_000_000)

                try? await Task.sleep(nanoseconds: delay)
                guard !Task.isCancelled else { break }

                await MainActor.run {
                    guard !settings.sleepMode else { return }
                    gazeOffset = nextGazeOffset()
                }
            }
        }
    }

    private func restartGazeIfNeeded() {
        guard !settings.sleepMode else { return }
        stopGaze(resetToCenter: false)
        startGazeIfNeeded()
    }

    private func stopGaze(resetToCenter: Bool = true) {
        gazeTask?.cancel()
        gazeTask = nil

        if resetToCenter {
            gazeOffset = .zero
        }
    }

    private func nextGazeOffset() -> CGSize {
        let small: CGFloat = 3
        let medium: CGFloat = 4

        if petState.isFocusActive {
            return [
                .zero,
                .zero,
                CGSize(width: 0, height: small),
                CGSize(width: -small, height: small * 0.5),
                CGSize(width: small, height: small * 0.5)
            ].randomElement() ?? .zero
        }

        return [
            .zero,
            CGSize(width: -medium, height: 0),
            CGSize(width: medium, height: 0),
            CGSize(width: 0, height: -small),
            CGSize(width: 0, height: small),
            CGSize(width: -small, height: -small * 0.5),
            CGSize(width: small, height: -small * 0.5)
        ].randomElement() ?? .zero
    }
}
