import SwiftUI

struct StrataAboutView: View {
    private let repository = URL(string: "https://github.com/pyaesonephyogameacc2003-arch/Zn-Launcher")!
    var body: some View {
        List {
            Section {
                VStack(spacing: 10) {
                    if let icon = UIImage(contentsOfFile: Bundle.main.bundleURL.appendingPathComponent("AppIcon60x60@2x.png").path) {
                        Image(uiImage: icon).resizable().frame(width: 80, height: 80).clipShape(RoundedRectangle(cornerRadius: 19))
                    }
                    Text("ZN’s Launcher").font(.largeTitle.bold())
                    Text("Pyae Sone Phyo · Astra").font(.subheadline).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity).padding(.vertical, 14)
            }
            Section("Project") {
                Link(destination: repository) { Label("Source code", systemImage: "chevron.left.forwardslash.chevron.right") }
                Link(destination: repository.appendingPathComponent("issues")) { Label("Report an issue", systemImage: "ladybug") }
            }
            Section("Credits") {
                Text("Designed by Pyae Sone Phyo × ChatGPT Astra")
                Link("LiveContainer", destination: URL(string: "https://github.com/LiveContainer/LiveContainer")!)
                Link("SideStore", destination: URL(string: "https://github.com/SideStore/SideStore")!)
                Link("StikJIT", destination: URL(string: "https://github.com/StikDebug/StikJIT")!)
                Link("LiveExec32", destination: URL(string: "https://github.com/LiveContainer/LiveExec32")!)
                Link("StosSign", destination: URL(string: "https://github.com/stossy11/StosSign")!)
                Link("Licenses & third-party notices", destination: repository.appendingPathComponent("blob/zn-development/THIRD_PARTY_NOTICES.md"))
            }
        }.navigationTitle("About ZN’s Launcher").navigationBarTitleDisplayMode(.inline)
    }
}

struct StrataCreditsButton: View {
    var location = "znlauncher.about.button"
    @State private var showingAbout = false
    var body: some View {
        Button { showingAbout = true } label: {
            Label("About ZN’s Launcher", systemImage: "info.circle").frame(maxWidth: .infinity, alignment: .leading)
        }.accessibilityIdentifier(location)
        .sheet(isPresented: $showingAbout) {
            NavigationView {
                StrataAboutView().toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showingAbout = false } } }
            }.navigationViewStyle(.stack)
        }
    }
}
