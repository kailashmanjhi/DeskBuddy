import SwiftUI

struct PetView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var petState: PetState

    var body: some View {
        switch settings.selectedBuddy {
        case .blob:
            BlobBuddyView(settings: settings, petState: petState)
        case .sprout:
            SproutBuddyView(settings: settings, petState: petState)
        }
    }
}
