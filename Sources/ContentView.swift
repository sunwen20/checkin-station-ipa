import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var store = Store()

    var body: some View {
        NavigationView {
            List {
                Section {
                    ForEach(store.sites) { site in
                        SiteRow(site: site, store: store)
                    }
                } header: {
                    Text("点「签到」开始，网页类的会自己在里面点")
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("签到台")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("一键签到") {
                        store.runAll()
                    }
                }
            }
            .sheet(item: $store.activeSite) { site in
                WebSheet(site: site) { state, msg in
                    store.set(site.id, state, msg)
                }
            }
        }
    }
}

struct SiteRow: View {
    let site: Site
    @ObservedObject var store: Store

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(.secondarySystemBackground))
                    .frame(width: 40, height: 40)
                Text(String(site.name.prefix(1)))
                    .font(.system(size: 17, weight: .semibold))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(site.name).font(.system(size: 16, weight: .semibold))
                Text(site.sub).font(.system(size: 12)).foregroundColor(.secondary)
                if let d = store.details[site.id], !d.isEmpty {
                    Text(d)
                        .font(.system(size: 11))
                        .foregroundColor(store.state(site.id).color)
                        .lineLimit(2)
                }
            }

            Spacer()

            Text(store.state(site.id).label)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(store.state(site.id).color)

            Button(site.kind == .web ? "签到" : "打开") {
                if site.kind == .web {
                    store.runWeb(site)
                } else {
                    store.openApp(site)
                }
            }
            .font(.system(size: 13, weight: .semibold))
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 4)
    }
}

@main
struct CheckInStationApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
