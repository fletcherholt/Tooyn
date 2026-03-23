import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            OrganizeTab()
                .tabItem {
                    Label("Organize Downloads", systemImage: "folder.badge.gearshape")
                }

            FindDeleteTab()
                .tabItem {
                    Label("Find & Delete", systemImage: "magnifyingglass")
                }
        }
        .frame(minWidth: 700, minHeight: 500)
    }
}
