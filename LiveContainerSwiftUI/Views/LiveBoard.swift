import SwiftUI

/// The launcher now opens directly into the iOS-style Home Screen.
/// Legacy interface modes remain in source for compatibility, but are no longer selectable.
struct LiveBoardRootView: View {
    @EnvironmentObject private var sharedModel: SharedModel
    @AppStorage("LiveBoardMode", store: LCUtils.appGroupUserDefault) private var mode = "ios"
    @State private var settingsPresented = false
    @State private var destinationPresented = false

    var body: some View {
        LCAppListView(openInterface: {})
            .onAppear {
                if mode != "ios" { mode = "ios" }
                StrataMemoryOverlay.shared.apply()
            }
            .preferredColorScheme(.dark)
            .onReceive(NotificationCenter.default.publisher(for: .strataOpenSettings)) { _ in
                NotificationCenter.default.post(name: LiveBoardControllerInput.pauseNotification, object: nil)
                settingsPresented = true
            }
            .fullScreenCover(isPresented: $settingsPresented, onDismiss: {
                NotificationCenter.default.post(name: LiveBoardControllerInput.resumeNotification, object: nil)
            }) {
                StrataSettingsApp(openInterface: {}, close: { settingsPresented = false })
                    .environmentObject(sharedModel)
            }
            .sheet(isPresented: $destinationPresented, onDismiss: {
                sharedModel.selectedTab = .apps
                NotificationCenter.default.post(name: LiveBoardControllerInput.resumeNotification, object: nil)
            }) {
                VStack(spacing: 0) {
                    HStack { Spacer(); Button("Done") { destinationPresented = false }.padding() }
                    switch sharedModel.selectedTab {
                    case .sources: LCSourcesView()
                    case .tweaks: LCTweaksView()
                    case .settings: LCSettingsView()
                    case .apps: EmptyView()
                    }
                }
            }
            .onChange(of: sharedModel.selectedTab) { tab in
                if tab != .apps { NotificationCenter.default.post(name: LiveBoardControllerInput.pauseNotification, object: nil) }
                if tab == .apps { destinationPresented = false }
                else { destinationPresented = true }
            }
    }
}
