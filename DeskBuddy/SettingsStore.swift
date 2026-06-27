import AppKit
import SwiftUI

enum BuddyType: String, CaseIterable, Identifiable {
    case blob
    case sprout

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .blob:
            return "Blob Buddy"
        case .sprout:
            return "Sprout Buddy"
        }
    }
}

final class SettingsStore: ObservableObject {
    static let shared = SettingsStore()

    private enum Keys {
        static let alwaysOnTop = "settings.alwaysOnTop"
        static let petSize = "settings.petSize"
        static let idleAnimationEnabled = "settings.idleAnimationEnabled"
        static let sleepMode = "settings.sleepMode"
        static let selectedBuddy = "settings.selectedBuddy"
        static let lastPetX = "window.lastPetX"
        static let lastPetY = "window.lastPetY"
    }

    @Published var alwaysOnTop: Bool {
        didSet { defaults.set(alwaysOnTop, forKey: Keys.alwaysOnTop) }
    }

    @Published var petSize: Double {
        didSet { defaults.set(petSize, forKey: Keys.petSize) }
    }

    @Published var idleAnimationEnabled: Bool {
        didSet { defaults.set(idleAnimationEnabled, forKey: Keys.idleAnimationEnabled) }
    }

    @Published var sleepMode: Bool {
        didSet { defaults.set(sleepMode, forKey: Keys.sleepMode) }
    }

    @Published var selectedBuddy: BuddyType {
        didSet { defaults.set(selectedBuddy.rawValue, forKey: Keys.selectedBuddy) }
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        if defaults.object(forKey: Keys.alwaysOnTop) == nil {
            defaults.set(true, forKey: Keys.alwaysOnTop)
        }

        if defaults.object(forKey: Keys.petSize) == nil {
            defaults.set(96.0, forKey: Keys.petSize)
        }

        if defaults.object(forKey: Keys.idleAnimationEnabled) == nil {
            defaults.set(true, forKey: Keys.idleAnimationEnabled)
        }

        alwaysOnTop = defaults.bool(forKey: Keys.alwaysOnTop)
        petSize = defaults.double(forKey: Keys.petSize)
        idleAnimationEnabled = defaults.bool(forKey: Keys.idleAnimationEnabled)
        sleepMode = defaults.bool(forKey: Keys.sleepMode)
        selectedBuddy = BuddyType(rawValue: defaults.string(forKey: Keys.selectedBuddy) ?? "") ?? .blob
    }

    var savedPetOrigin: NSPoint? {
        guard defaults.object(forKey: Keys.lastPetX) != nil,
              defaults.object(forKey: Keys.lastPetY) != nil else {
            return nil
        }

        return NSPoint(
            x: defaults.double(forKey: Keys.lastPetX),
            y: defaults.double(forKey: Keys.lastPetY)
        )
    }

    func savePetOrigin(_ origin: NSPoint) {
        defaults.set(origin.x, forKey: Keys.lastPetX)
        defaults.set(origin.y, forKey: Keys.lastPetY)
    }
}
