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
    let schemes: [String]
    let keywords: [String]
    let success: [String]
    let note: String

    static let all: [Site] = [
        Site(id: "wps", name: "WPS", sub: "网页签到 · 全自动", kind: .web,
             url: "https://personal-act.wps.cn/rubik2/portal/HD2025031821201822/YM2025031821202008?cs_from=&position=pc_rwzx_wpssq",
             schemes: ["wps://"],
             keywords: ["点击签到", "立即签到", "签到"],
             success: ["已连续签到", "签到成功", "今日已签到", "已签到", "已经签到"],
             note: "第一次在里面登录一次，之后一直免登录"),
        Site(id: "jd", name: "京东", sub: "跳 App · 刮卡领京豆", kind: .app, url: nil,
             schemes: ["openapp.jdmobile://", "openjd://", "jd://"],
             keywords: [], success: [],
             note: "我的 → 刮卡领京豆 → 立即刮卡"),
        Site(id: "byd", name: "比亚迪", sub: "跳 App · 积分签到", kind: .app, url: nil,
             schemes: ["bydauto://", "byd://", "bydapp://", "bydautoapp://"],
             keywords: [], success: [],
             note: "我的 → 右上角签到"),
        Site(id: "ithome", name: "IT之家", sub: "跳 App · 领金币", kind: .app, url: nil,
             schemes: ["ithome://", "ithomeapp://", "ruanmei://"],
             keywords: [], success: [],
             note: "我 → 金币任务"),
        Site(id: "bilibili", name: "B站", sub: "跳 App · 每日任务", kind: .app, url: nil,
             schemes: ["bilibili://", "bilibilihd://"],
             keywords: [], success: [],
             note: "看个视频就算完成"),
        Site(id: "doubao", name: "豆包", sub: "跳 App · 活动中心", kind: .app, url: nil,
             schemes: ["doubao://", "doubaoweb://", "larus://", "nova://", "snssdk1128://"],
             keywords: [], success: [],
             note: "活动中心里点签到"),
        Site(id: "xunlei", name: "迅雷", sub: "跳 App · 会员签到", kind: .app, url: nil,
             schemes: ["thunder://", "xunlei://", "thunder4://", "xunleiapp://"],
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
    @Published var showCheck: Bool = false
    @Published var found: [String: String] = [:]

    let sites = Site.all

    init() {
        var f: [String: String] = [:]
        for s in sites where s.kind == .app {
            if let hit = Store.detect(s) {
                f[s.id] = hit
            }
        }
        found = f
    }

    static func detect(_ site: Site) -> String? {
        for s in site.schemes {
            if let u = URL(string: s), UIApplication.shared.canOpenURL(u) {
                return s
            }
        }
        return nil
    }

    func refreshDetect() {
        var f: [String: String] = [:]
        for s in sites where s.kind == .app {
            if let hit = Store.detect(s) { f[s.id] = hit }
        }
        found = f
        lastAction = "检测完：" + String(f.count) + " / 6 个能直接跳"
    }

    func set(_ id: String, _ state: CheckState, _ detail: String = "") {
        states[id] = state
        details[id] = detail
    }

    func state(_ id: String) -> CheckState {
        states[id] ?? .idle
    }

    func act(_ site: Site) {
        if site.kind == .web { startWeb(site) } else { openApp(site) }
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
        let candidate = found[site.id]
        let list = candidate != nil ? [candidate!] : site.schemes
        for s in list {
            if let u = URL(string: s), UIApplication.shared.canOpenURL(u) {
                UIApplication.shared.open(u, options: [:]) { ok in
                    DispatchQueue.main.async {
                        if ok {
                            self.found[site.id] = s
                            self.set(site.id, .opened, site.note)
                            self.lastAction = "已打开 " + site.name
                        } else {
                            self.failOpen(site)
                        }
                    }
                }
                return
            }
        }
        failOpen(site)
    }

    func failOpen(_ site: Site) {
        set(site.id, .fail, "这个 App 没登记跳转链接")
        lastAction = site.name + "：跳不过去，只能从桌面打开"
        alertItem = AlertItem(title: site.name + " 跳不过去",
                              message: "这个 App 没向系统登记可用的跳转链接（有些 App 就是这样）。钝开它的唯一办法是从桌面/资源库点开。\n\n这不是 bug，WPS 以外的那几个 App 本来就得你手动进一次。")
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
        return "iPhone 不让一个 App 在后台替别的 App 点按钮，剩下 " + String(rest.count) + " 个要自己打开、自己按一下：\n\n" + names + "\n\n能直接跳的就点行；跳不过的从桌面打开。"
    }
}
