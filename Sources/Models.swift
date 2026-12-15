import SwiftUI
import UIKit

enum SiteKind {
    case web
    case app
}

struct Site: Identifiable {
    let id: String
    let name: String
    let sub: String
    let kind: SiteKind
    let url: String?
    let scheme: String?
    let bundles: [String]
    let keywords: [String]
    let success: [String]
    let note: String

    static let all: [Site] = [
        Site(id: "wps", name: "WPS", sub: "网页签到 · 全自动", kind: .web,
             url: "https://personal-act.wps.cn/rubik2/portal/HD2025031821201822/YM2025031821202008?cs_from=&position=pc_rwzx_wpssq",
             scheme: nil, bundles: [],
             keywords: ["点击签到", "立即签到", "签到"],
             success: ["已连续签到", "签到成功", "今日已签到", "已签到", "已经签到"],
             note: "第一次在里面登录一次，之后一直免登录"),
        Site(id: "jd", name: "京东", sub: "跳 App · 刮卡领京豆", kind: .app, url: nil,
             scheme: "openapp.jdmobile://", bundles: ["com.jingdong.app.mall"],
             keywords: [], success: [],
             note: "我的 → 刮卡领京豆 → 立即刮卡"),
        Site(id: "byd", name: "比亚迪", sub: "跳 App · 积分签到", kind: .app, url: nil,
             scheme: "bydauto://", bundles: ["com.byd.bydapp", "com.byd.aio", "com.byd.auto"],
             keywords: [], success: [],
             note: "我的 → 右上角签到"),
        Site(id: "ithome", name: "IT之家", sub: "跳 App · 领金币", kind: .app, url: nil,
             scheme: "ithome://", bundles: ["com.ruanmei.ithome"],
             keywords: [], success: [],
             note: "我 → 金币任务"),
        Site(id: "bilibili", name: "B站", sub: "跳 App · 每日任务", kind: .app, url: nil,
             scheme: "bilibili://", bundles: ["tv.danmaku.bili"],
             keywords: [], success: [],
             note: "看个视频就算完成"),
        Site(id: "doubao", name: "豆包", sub: "跳 App · 活动中心", kind: .app, url: nil,
             scheme: nil, bundles: ["com.larus.nova", "com.bytedance.doubao"],
             keywords: [], success: [],
             note: "活动中心里点签到"),
        Site(id: "xunlei", name: "迅雷", sub: "跳 App · 会员签到", kind: .app, url: nil,
             scheme: "thunder://", bundles: ["com.xunlei.Thunder", "com.xunlei.thunder", "com.xunlei.iphone"],
             keywords: [], success: [],
             note: "会员/福利入口")
    ]
}

enum CheckState {
    case idle
    case running
    case ok
    case waitLogin
    case fail
    case opened

    var label: String {
        switch self {
        case .idle: return "未签到"
        case .running: return "进行中"
        case .ok: return "已签到"
        case .waitLogin: return "待登录"
        case .fail: return "看提示"
        case .opened: return "已打开"
        }
    }

    var color: Color {
        switch self {
        case .idle: return Color.gray
        case .running: return Color.orange
        case .ok: return Color.green
        case .waitLogin: return Color.blue
        case .fail: return Color.red
        case .opened: return Color.teal
        }
    }
}

struct AlertItem: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

final class Store: ObservableObject {
    @Published var states: [String: CheckState] = [:]
    @Published var details: [String: String] = [:]
    @Published var webSite: Site? = nil
    @Published var alertItem: AlertItem? = nil
    @Published var lastAction: String = "就绪，点下面大按钮"
    @Published var showPicker: Bool = false
    @Published var bindings: [String: String] = [:]

    let sites = Site.all

    init() {
        var b: [String: String] = [:]
        for s in sites {
            if let v = UserDefaults.standard.string(forKey: "bind." + s.id), !v.isEmpty {
                b[s.id] = v
            }
        }
        bindings = b
    }

    func set(_ id: String, _ state: CheckState, _ detail: String = "") {
        states[id] = state
        details[id] = detail
    }

    func state(_ id: String) -> CheckState {
        states[id] ?? .idle
    }

    func bind(siteId: String, bundleId: String, name: String) {
        bindings[siteId] = bundleId
        UserDefaults.standard.set(bundleId, forKey: "bind." + siteId)
        set(siteId, .idle, "已绑定：" + name)
        lastAction = "绑定好了：" + name
    }

    func act(_ site: Site) {
        if site.kind == .web {
            startWeb(site)
        } else {
            openApp(site)
        }
    }

    func startWeb(_ site: Site) {
        if state(site.id) == .ok {
            lastAction = site.name + " 今天已经签过了"
            return
        }
        lastAction = "正在打开 " + site.name + " 网页…"
        set(site.id, .running, "网页加载中…")
        webSite = site
    }

    func openApp(_ site: Site) {
        lastAction = "正在打开 " + site.name + "…"
        var candidates: [String] = []
        if let b = bindings[site.id], !b.isEmpty { candidates.append(b) }
        candidates.append(contentsOf: site.bundles)

        let ids = AppLauncher.installedIds()
        for bid in candidates where ids.contains(bid) {
            if AppLauncher.launch(bundleId: bid) {
                set(site.id, .opened, site.note)
                lastAction = "已打开 " + site.name
                return
            }
        }

        if let s = site.scheme, let url = URL(string: s) {
            var done = false
            UIApplication.shared.open(url, options: [:]) { ok in
                DispatchQueue.main.async {
                    if ok {
                        self.set(site.id, .opened, site.note)
                        self.lastAction = "已跳到 " + site.name
                    } else if !done {
                        self.failOpen(site)
                    }
                    done = true
                }
            }
            return
        }

        failOpen(site)
    }

    func failOpen(_ site: Site) {
        set(site.id, .fail, "没找到这个 App")
        lastAction = site.name + "：没找到，点右上角「绑定」选一次"
        alertItem = AlertItem(title: site.name + " 没打开",
                              message: "点右上角「绑定」，在列表里找到「" + site.name + "」选一次，以后每次就能直接跳过去。")
    }

    func runAll() {
        guard let wps = sites.first(where: { $0.kind == .web }) else { return }
        if state(wps.id) == .ok {
            lastAction = "WPS 今天已经签过了"
            alertItem = AlertItem(title: "WPS 已完成", message: manualMessage())
            return
        }
        lastAction = "一键：先跑 WPS"
        startWeb(wps)
    }

    func webFinished(_ site: Site, _ result: CheckState, _ msg: String) {
        set(site.id, result, msg)
        if result == .ok {
            lastAction = site.name + " 自动签到完成"
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                self.webSite = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.alertItem = AlertItem(title: "WPS 签好了", message: self.manualMessage())
                }
            }
        } else {
            lastAction = site.name + "：" + msg
        }
    }

    func webClosed(_ site: Site) {
        if state(site.id) == .running || state(site.id) == .waitLogin {
            set(site.id, .idle, "关了，下次再试")
        }
        webSite = nil
    }

    func manualMessage() -> String {
        let rest = sites.filter { $0.kind == .app }
        let names = rest.map { $0.name }.joined(separator: " → ")
        return "iPhone 不让一个 App 在后台替别的 App 点按钮，剩下 " + String(rest.count) + " 个要点一下跳过去、自己按一次：\n\n" + names + "\n\n哪一行跳不过去，就点右上角「绑定」把 App 选上。"
    }
}
