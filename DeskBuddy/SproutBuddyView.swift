import SwiftUI

struct SproutBuddyView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var petState: PetState

    @Environment(\.colorScheme) private var colorScheme
    @State private var breathing = false
    @State private var isHovered = false
    @State private var completedBounce = false
    @State private var leavesSway = false
    @State private var isBlinking = false
    @State private var blinkTask: Task<Void, Never>?
    @State private var gazeOffset: CGSize = .zero
    @State private var gazeTask: Task<Void, Never>?

    private var size: CGFloat { settings.petSize }
    private var contentSize: CGFloat { settings.petSize + 2 }

    private var shouldAnimateBreathing: Bool {
        settings.idleAnimationEnabled
            && !settings.sleepMode
            && !petState.didCompleteFocus
    }

    private var breathingScale: CGFloat {
        petState.isFocusActive ? 1.01 : 1.026
    }

    private var breathingDuration: Double {
        petState.isFocusActive ? 3.1 : 2.0
    }

    private var shouldAnimateLeaves: Bool {
        settings.idleAnimationEnabled
            && !settings.sleepMode
            && !petState.isFocusActive
            && !petState.didCompleteFocus
    }

    private var scale: CGFloat {
        if completedBounce {
            return 1.10
        }

        return shouldAnimateBreathing && breathing ? breathingScale : 1.0
    }

    private var potGradient: LinearGradient {
        if settings.sleepMode {
            return LinearGradient(
                colors: colorScheme == .dark
                    ? [Color(red: 0.28, green: 0.31, blue: 0.35), Color(red: 0.19, green: 0.22, blue: 0.27)]
                    : [Color(red: 0.62, green: 0.66, blue: 0.68), Color(red: 0.46, green: 0.50, blue: 0.54)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }

        if petState.didCompleteFocus {
            return LinearGradient(
                colors: colorScheme == .dark
                    ? [Color(red: 0.82, green: 0.48, blue: 0.24), Color(red: 0.58, green: 0.30, blue: 0.13)]
                    : [Color(red: 1.00, green: 0.72, blue: 0.34), Color(red: 0.86, green: 0.46, blue: 0.18)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }

        if petState.isFocusPaused {
            return LinearGradient(
                colors: colorScheme == .dark
                    ? [Color(red: 0.25, green: 0.44, blue: 0.35), Color(red: 0.16, green: 0.30, blue: 0.27)]
                    : [Color(red: 0.58, green: 0.72, blue: 0.58), Color(red: 0.35, green: 0.57, blue: 0.48)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }

        if petState.isFocusRunning {
            return LinearGradient(
                colors: colorScheme == .dark
                    ? [Color(red: 0.23, green: 0.52, blue: 0.40), Color(red: 0.12, green: 0.36, blue: 0.31)]
                    : [Color(red: 0.48, green: 0.78, blue: 0.54), Color(red: 0.22, green: 0.62, blue: 0.47)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }

        return LinearGradient(
            colors: colorScheme == .dark
                ? [Color(red: 0.30, green: 0.68, blue: 0.43), Color(red: 0.12, green: 0.42, blue: 0.34)]
                : [Color(red: 0.54, green: 0.86, blue: 0.54), Color(red: 0.22, green: 0.66, blue: 0.44)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var leafGradient: LinearGradient {
        if settings.sleepMode {
            return LinearGradient(
                colors: colorScheme == .dark
                    ? [Color(red: 0.20, green: 0.28, blue: 0.23), Color(red: 0.14, green: 0.20, blue: 0.18)]
                    : [Color(red: 0.50, green: 0.58, blue: 0.50), Color(red: 0.36, green: 0.46, blue: 0.40)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }

        return LinearGradient(
            colors: colorScheme == .dark
                ? [Color(red: 0.52, green: 0.92, blue: 0.52), Color(red: 0.18, green: 0.58, blue: 0.32)]
                : [Color(red: 0.70, green: 0.96, blue: 0.46), Color(red: 0.26, green: 0.72, blue: 0.36)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var body: some View {
        ZStack {
            sproutBody
        }
        .frame(width: contentSize, height: contentSize)
        .background(Color.clear)
        .scaleEffect(scale)
        .animation(
            shouldAnimateBreathing ? .easeInOut(duration: breathingDuration).repeatForever(autoreverses: true) : .default,
            value: breathing
        )
        .animation(
            shouldAnimateLeaves ? .easeInOut(duration: 2.6).repeatForever(autoreverses: true) : .default,
            value: leavesSway
        )
        .animation(.spring(response: 0.24, dampingFraction: 0.48), value: completedBounce)
        .onHover { isHovered = $0 }
        .onAppear {
            breathing = shouldAnimateBreathing
            leavesSway = shouldAnimateLeaves
            startBlinkingIfNeeded()
            startGazeIfNeeded()
        }
        .onChange(of: settings.idleAnimationEnabled) { _ in
            breathing = shouldAnimateBreathing
            leavesSway = shouldAnimateLeaves
        }
        .onChange(of: settings.sleepMode) { _ in
            breathing = shouldAnimateBreathing
            leavesSway = shouldAnimateLeaves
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
            leavesSway = shouldAnimateLeaves
            restartGazeIfNeeded()
        }
        .onChange(of: petState.didCompleteFocus) { didComplete in
            guard didComplete else {
                breathing = shouldAnimateBreathing
                leavesSway = shouldAnimateLeaves
                return
            }

            breathing = false
            leavesSway = false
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

    private var sproutBody: some View {
        ZStack {
            leaves
                .offset(y: settings.sleepMode ? -size * 0.17 : -size * 0.21)

            Capsule()
                .fill(stemColor)
                .frame(width: max(3, size * 0.040), height: size * 0.31)
                .offset(y: -size * 0.055)

            pot
                .offset(y: size * 0.17)
                .zIndex(1)

            face
                .offset(y: size * 0.11)
                .zIndex(2)
        }
        .frame(width: size, height: size)
    }

    private var leaves: some View {
        ZStack {
            Ellipse()
                .fill(leafGradient)
                .frame(width: size * 0.27, height: size * 0.155)
                .rotationEffect(.degrees((settings.sleepMode ? -39 : -28) + (leavesSway ? -1.2 : 0.9)))
                .offset(x: -size * 0.12, y: settings.sleepMode ? size * 0.040 : size * 0.004)

            Ellipse()
                .fill(leafGradient)
                .frame(width: size * 0.33, height: size * 0.17)
                .rotationEffect(.degrees((settings.sleepMode ? 41 : 28) + (leavesSway ? 1.3 : -0.9)))
                .offset(x: size * 0.135, y: settings.sleepMode ? size * 0.025 : -size * 0.002)
        }
    }

    private var pot: some View {
        let potShape = RoundedRectangle(cornerRadius: size * 0.20, style: .continuous)

        return potShape
            .fill(potGradient)
            .frame(width: size * 0.72, height: size * 0.58)
            .overlay(
                LinearGradient(
                    colors: [Color.white.opacity(colorScheme == .dark ? 0.12 : 0.18), Color.white.opacity(0.00)],
                    startPoint: .topLeading,
                    endPoint: .center
                )
                .clipShape(potShape)
            )
            .overlay(
                LinearGradient(
                    colors: [Color.black.opacity(0.00), Color.black.opacity(colorScheme == .dark ? 0.16 : 0.11)],
                    startPoint: .center,
                    endPoint: .bottomTrailing
                )
                .clipShape(potShape)
            )
            .overlay(
                potShape
                    .stroke(Color.white.opacity(colorScheme == .dark ? 0.10 : 0.14), lineWidth: 1)
                    .clipShape(potShape)
            )
    }

    private var face: some View {
        VStack(spacing: size * 0.07) {
            HStack(spacing: size * 0.14) {
                eye
                eye
            }
            .offset(settings.sleepMode || isBlinking ? .zero : gazeOffset)
            .animation(.easeInOut(duration: 0.42), value: gazeOffset)

            if settings.sleepMode {
                Capsule()
                    .fill(faceColor)
                    .frame(width: min(15, size * 0.16), height: 2)
            } else if petState.isFocusPaused {
                VStack(spacing: 1) {
                    timerText
                    Text("paused")
                        .font(.system(size: min(10, max(9, size * 0.105)), weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.66))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            } else if petState.isFocusRunning {
                timerText
                    .offset(y: -3)
            } else {
                Capsule()
                    .fill(Color.black.opacity(colorScheme == .dark ? 0.15 : 0.12))
                    .frame(width: min(15, max(14, size * 0.15)), height: 2)
            }
        }
    }

    private var timerText: some View {
        Text(petState.focusTimeLabel)
            .font(.system(size: min(14, max(13, size * 0.15)), weight: .semibold, design: .rounded))
            .foregroundStyle(Color.white.opacity(colorScheme == .dark ? 0.88 : 0.90))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    @ViewBuilder
    private var eye: some View {
        if settings.sleepMode || isBlinking {
            Capsule()
                .fill(faceColor)
                .frame(
                    width: size * 0.11,
                    height: size * (settings.sleepMode ? 0.024 : 0.018)
                )
        } else {
            Circle()
                .fill(faceColor)
                .frame(width: size * 0.060, height: size * 0.060)
        }
    }

    private var faceColor: Color {
        if settings.sleepMode {
            return colorScheme == .dark
                ? Color(red: 0.08, green: 0.13, blue: 0.10)
                : Color(red: 0.24, green: 0.31, blue: 0.26)
        }

        return Color.primary.opacity(isHovered ? 0.92 : (colorScheme == .dark ? 0.82 : 0.70))
    }

    private var stemColor: Color {
        settings.sleepMode
            ? (colorScheme == .dark ? Color(red: 0.13, green: 0.21, blue: 0.16) : Color(red: 0.34, green: 0.46, blue: 0.35))
            : (colorScheme == .dark ? Color(red: 0.20, green: 0.48, blue: 0.28) : Color(red: 0.20, green: 0.54, blue: 0.30))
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
