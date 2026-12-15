import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var store = Store()

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 12) {
                    header
                    ForEach(store.sites) { site in
                        SiteCard(site: site, store: store)
                    }
                    Text("iPhone 系统限制：只有 WPS 的网页签到能自动点，其它只能一键跳到 App，你自己按一下签到。")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 6)
                        .padding(.horizontal, 8)
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("签到台")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("检测") {
                        store.refreshDetect()
                        store.showCheck = true
                    }
                }
            }
            .fullScreenCover(item: $store.webSite) { site in
                WebSheet(site: site,
                         onResult: { result, msg in store.webFinished(site, result, msg) },
                         onClose: { store.webClosed(site) })
            }
            .sheet(isPresented: $store.showCheck) {
                CheckView(store: store)
            }
            .alert(isPresented: Binding(get: { store.alertItem != nil },
                                        set: { if !$0 { store.alertItem = nil } })) {
                Alert(title: Text(store.alertItem?.title ?? ""),
                      message: Text(store.alertItem?.message ?? ""),
                      dismissButton: .default(Text("好")))
            }
        }
        .navigationViewStyle(.stack)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("今天").font(.system(size: 13, weight: .medium)).foregroundColor(.secondary)
                Spacer()
                Text("v1.4").font(.system(size: 12)).foregroundColor(.secondary)
            }
            Text(store.lastAction)
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .lineLimit(2)
            Button(action: { store.runAll() }) {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                    Text("一键签到").font(.system(size: 17, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.blue)
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct SiteCard: View {
    let site: Site
    @ObservedObject var store: Store

    var body: some View {
        Button(action: { store.act(site) }) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color(.systemGray6))
                        .frame(width: 42, height: 42)
                    Text(String(site.name.prefix(1)))
                        .font(.system(size: 17, weight: .semibold))
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(site.name).font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                    Text(store.details[site.id] ?? site.sub)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 6)

                VStack(alignment: .trailing, spacing: 4) {
                    Text(store.state(site.id).label)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(store.state(site.id).color)
                    Text(site.kind == .web ? "自动" : (store.found[site.id] != nil ? "可跳" : "手动"))
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct CheckView: View {
    @ObservedObject var store: Store
    @Environment(\.presentationMode) private var presentation

    var body: some View {
        NavigationView {
            List {
                Section(header: Text("哪些能一键跳过去")) {
                    ForEach(store.sites) { s in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.name).font(.system(size: 15))
                                Text(store.found[s.id] ?? "没找到可用链接")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            if s.kind == .web {
                                Text("自动").font(.system(size: 12)).foregroundColor(.green)
                            } else if store.found[s.id] != nil {
                                Text("可跳").font(.system(size: 12)).foregroundColor(.teal)
                            } else {
                                Text("需手动").font(.system(size: 12)).foregroundColor(.orange)
                            }
                        }
                    }
                }
                Section(footer: Text("显示“需手动”的 App 没向系统登记跳转链接，任何 App 都没法直接打开它，只能从桌面/资源库点。")) {
                    Button("重新检测") { store.refreshDetect() }
                }
            }
            .navigationTitle("跳转检测")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("关闭") { presentation.wrappedValue.dismiss() }
                }
            }
        }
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
