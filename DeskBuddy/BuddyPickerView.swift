import SwiftUI

struct BuddyPickerView: View {
    @ObservedObject var settings: SettingsStore
    let onSelect: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            VStack(spacing: 6) {
                ForEach(BuddyType.allCases) { buddy in
                    BuddyPickerRow(
                        buddy: buddy,
                        isSelected: settings.selectedBuddy == buddy
                    ) {
                        settings.selectedBuddy = buddy
                        onSelect()
                    }
                }
            }
        }
        .padding(14)
        .frame(width: 236)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Choose Buddy")
                .font(.system(size: 14, weight: .semibold, design: .rounded))

            Text("Appearance only")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 2)
    }
}

private struct BuddyPickerRow: View {
    let buddy: BuddyType
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                BuddyPreview(type: buddy)
                    .frame(width: 36, height: 36)

                Text(buddy.displayName)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.primary)

                Spacer(minLength: 8)

                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .background {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(isHovered ? Color.primary.opacity(0.08) : Color.clear)
            }
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { isHovered = $0 }
    }
}

private struct BuddyPreview: View {
    let type: BuddyType

    var body: some View {
        ZStack {
            switch type {
            case .blob:
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(LinearGradient(
                        colors: [Color(red: 0.24, green: 0.76, blue: 1.00), Color(red: 0.06, green: 0.42, blue: 0.92)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))

                HStack(spacing: 5) {
                    Circle().fill(Color.black.opacity(0.70)).frame(width: 3.2, height: 3.2)
                    Circle().fill(Color.black.opacity(0.70)).frame(width: 3.2, height: 3.2)
                }
                .offset(y: -1)

                Capsule()
                    .fill(Color.black.opacity(0.16))
                    .frame(width: 8, height: 1.4)
                    .offset(y: 7)
            case .sprout:
                Capsule()
                    .fill(Color(red: 0.42, green: 0.82, blue: 0.40))
                    .frame(width: 15, height: 8)
                    .rotationEffect(.degrees(-34))
                    .offset(x: -6, y: -10)
                Capsule()
                    .fill(Color(red: 0.42, green: 0.82, blue: 0.40))
                    .frame(width: 15, height: 8)
                    .rotationEffect(.degrees(34))
                    .offset(x: 6, y: -10)
                Capsule()
                    .fill(Color(red: 0.26, green: 0.66, blue: 0.34))
                    .frame(width: 3, height: 16)
                    .offset(y: -2)
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(LinearGradient(
                        colors: [Color(red: 0.54, green: 0.86, blue: 0.54), Color(red: 0.22, green: 0.66, blue: 0.44)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 26, height: 22)
                    .offset(y: 7)
                HStack(spacing: 4) {
                    Circle().fill(Color.black.opacity(0.62)).frame(width: 2.8, height: 2.8)
                    Circle().fill(Color.black.opacity(0.62)).frame(width: 2.8, height: 2.8)
                }
                .offset(y: 5)
            }
        }
        .background(Color.clear)
    }
}
