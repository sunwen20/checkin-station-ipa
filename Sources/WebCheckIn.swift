import SwiftUI
import WebKit

final class WebRunner: NSObject, ObservableObject, WKNavigationDelegate {
    let webView: WKWebView
    private var site: Site?
    private var onFinish: ((CheckState, String) -> Void)?
    private var started = false
    private var clickTried = 0

    override init() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        webView = WKWebView(frame: .zero, configuration: config)
        super.init()
        webView.navigationDelegate = self
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1"
    }

    func start(site: Site, onFinish: @escaping (CheckState, String) -> Void) {
        self.site = site
        self.onFinish = onFinish
        self.started = false
        self.clickTried = 0
        guard let s = site.url, let url = URL(string: s) else {
            onFinish(.fail, "地址配置错了")
            return
        }
        webView.load(URLRequest(url: url))
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard !started else { return }
        started = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
            self?.probe()
        }
    }

    private func bodyText(_ completion: @escaping (String) -> Void) {
        webView.evaluateJavaScript("document.body ? document.body.innerText : ''") { value, _ in
            completion((value as? String) ?? "")
        }
    }

    private func probe() {
        bodyText { text in
            if text.contains("请先登录") || text.contains("请登录") || text.contains("登录后") {
                self.onFinish?(.waitLogin, "在这个页面里登录一次 WPS，登录完会自动继续")
                self.pollLogin()
                return
            }
            self.tryClick()
        }
    }

    private func pollLogin() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) { [weak self] in
            guard let self = self else { return }
            self.bodyText { text in
                if text.contains("请先登录") || text.contains("请登录") {
                    self.pollLogin()
                } else {
                    self.tryClick()
                }
            }
        }
    }

    private func tryClick() {
        let kws = (site?.keywords ?? ["签到"]).map { "\"\($0)\"" }.joined(separator: ",")
        let js = """
        (function(){
          var kws = [\(kws)];
          var nodes = Array.prototype.slice.call(document.querySelectorAll('button,a,div,span,li,p'));
          var best = null;
          for (var i = 0; i < nodes.length; i++) {
            var e = nodes[i];
            var t = (e.innerText || '').replace(/\\s+/g, '');
            if (!t || t.length > 12) continue;
            for (var j = 0; j < kws.length; j++) {
              if (t === kws[j] || t.indexOf(kws[j]) >= 0) {
                var r = e.getBoundingClientRect();
                if (r.width < 20 || r.height < 12) continue;
                if (best === null || r.width * r.height < best.area) {
                  best = {el: e, area: r.width * r.height};
                }
                break;
              }
            }
          }
          if (best) { best.el.click(); return 'clicked:' + (best.el.innerText || '').slice(0, 8); }
          return 'notfound';
        })()
        """
        webView.evaluateJavaScript(js) { result, error in
            let r = (result as? String) ?? ""
            if error != nil || r == "notfound" {
                self.clickTried += 1
                if self.clickTried < 3 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { self.tryClick() }
                } else {
                    self.verify(clicked: false)
                }
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                    self.verify(clicked: true)
                }
            }
        }
    }

    private func verify(clicked: Bool) {
        bodyText { text in
            let marks = self.site?.success ?? ["签到成功"]
            let hit = marks.first(where: { text.contains($0) })
            if hit != nil {
                self.onFinish?(.ok, "签到完成")
            } else if clicked {
                self.onFinish?(.fail, "点过了，但没读到成功提示，看一眼页面")
            } else {
                self.onFinish?(.fail, "没找到签到按钮，可能改版了")
            }
        }
    }
}

struct WebSheet: View {
    let site: Site
    let onResult: (CheckState, String) -> Void

    @StateObject private var runner = WebRunner()
    @Environment(\.presentationMode) private var presentation

    var body: some View {
        NavigationView {
            WebViewContainer(webView: runner.webView)
                .navigationTitle(site.name)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("关闭") { presentation.wrappedValue.dismiss() }
                    }
                }
        }
        .onAppear {
            runner.start(site: site) { state, msg in
                onResult(state, msg)
                if state == .ok {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                        presentation.wrappedValue.dismiss()
                    }
                }
            }
        }
    }
}

struct WebViewContainer: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView {
        webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
