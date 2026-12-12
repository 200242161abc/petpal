import SwiftUI
import WidgetKit

@main
struct PetPalWidgetBundle: WidgetBundle {
    var body: some Widget {
        PetPalHomeWidget()
        PetPalLiveActivityWidget()
    }
}
