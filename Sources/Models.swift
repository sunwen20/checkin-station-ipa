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
    let keywords: [String]
    let success: [String]
    let note: String

    static let all: [Site] = [
        Site(id: "wps", name: "WPS", sub: "网页签到 · 自动点", kind: .web,
             url: "https://personal-act.wps.cn/rubik2/portal/HD2025031821201822/YM2025031821202008?cs_from=&position=pc_rwzx_wpssq",
             scheme: nil,
             keywords: ["点击签到", "立即签到", "签到"],
             success: ["已连续签到", "签到成功", "今日已签到", "已签到"],
             note: "第一次在里面登录一次 WPS 账号，之后一直免登录"),
        Site(id: "jd", name: "京东", sub: "App · 刮卡领京豆", kind: .app, url: nil,
             scheme: "openapp.jdmobile://", keywords: [], success: [],
             note: "打开后：我的 → 刮卡领京豆 → 立即刮卡"),
        Site(id: "byd", name: "比亚迪", sub: "App · 积分签到", kind: .app, url: nil,
             scheme: "bydauto://", keywords: [], success: [],
             note: "打开后：我的 → 右上角「已签到」点进去，页面里再点一下签到"),
        Site(id: "ithome", name: "IT之家", sub: "App · 领金币", kind: .app, url: nil,
             scheme: "ithome://", keywords: [], success: [],
             note: "打开后：我 → 金币任务，页面自动签到"),
        Site(id: "bilibili", name: "B站", sub: "App · 每日任务", kind: .app, url: nil,
             scheme: "bilibili://", keywords: [], success: [],
             note: "已取消签到，看视频就算每日任务，打开一次即可"),
        Site(id: "doubao", name: "豆包", sub: "App · 活动中心", kind: .app, url: nil,
             scheme: nil, keywords: [], success: [],
             note: "从桌面打开，活动中心/弹窗里点签到"),
        Site(id: "xunlei", name: "迅雷", sub: "App · 会员签到", kind: .app, url: nil,
             scheme: "thunder://", keywords: [], success: [],
             note: "打开后进会员/福利入口签到")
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
        case .fail: return "失败"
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

final class Store: ObservableObject {
    @Published var states: [String: CheckState] = [:]
    @Published var details: [String: String] = [:]
    @Published var activeSite: Site? = nil

    let sites = Site.all

    func set(_ id: String, _ state: CheckState, _ detail: String = "") {
        states[id] = state
        details[id] = detail
    }

    func state(_ id: String) -> CheckState {
        states[id] ?? .idle
    }

    func runWeb(_ site: Site) {
        activeSite = site
    }

    func openApp(_ site: Site) {
        guard let scheme = site.scheme, let url = URL(string: scheme) else {
            set(site.id, .fail, "这个 App 没有可用的跳转链接，从桌面打开一下")
            return
        }
        let app = UIApplication.shared
        if app.canOpenURL(url) {
            app.open(url, options: [:]) { ok in
                DispatchQueue.main.async {
                    if ok {
                        self.set(site.id, .opened, site.note)
                    } else {
                        self.set(site.id, .fail, "系统不让跳转，直接从桌面打开")
                    }
                }
            }
        } else {
            set(site.id, .fail, "跳转链接没被识别，从桌面打开这个 App 就行")
        }
    }

    func runAll() {
        guard let first = sites.first(where: { $0.kind == .web && state($0.id) != .ok }) else {
            return
        }
        runWeb(first)
    }
}
