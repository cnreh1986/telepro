import Foundation
import Combine

@MainActor
final class SettingsRouter: ObservableObject {
    @Published var section: SettingsView.Section = .general
    @Published var selectedScriptID: UUID?
    @Published var focusScriptTitle: Bool = false

    func showGeneral() {
        section = .general
        focusScriptTitle = false
    }

    func showScripts(selecting scriptID: UUID? = nil, focusTitle: Bool = false) {
        section = .scripts
        selectedScriptID = scriptID
        focusScriptTitle = focusTitle
    }
}
