import UIKit
import WebKit

final class WebViewController: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private let webView: WKWebView
    private let bar = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
    private let base = "https://m.youtube.com"
    private let bg = UIColor(red: 0.03, green: 0.03, blue: 0.05, alpha: 1)
    private let barInset: CGFloat = 90
    private let allowedHosts = ["youtube.com", "youtu.be", "google.com", "gstatic.com",
                                "googleusercontent.com", "ggpht.com", "googlevideo.com"]

    init() {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.allowsPictureInPictureMediaPlayback = true
        cfg.websiteDataStore = .default()
        let ucc = WKUserContentController()
        ucc.addUserScript(WKUserScript(source: Styles.js, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        cfg.userContentController = ucc
        webView = WKWebView(frame: .zero, configuration: cfg)
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = bg

        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.isOpaque = false
        webView.backgroundColor = bg
        webView.scrollView.backgroundColor = bg
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.contentInset.bottom = barInset
        webView.scrollView.verticalScrollIndicatorInsets.bottom = barInset
        webView.allowsBackForwardNavigationGestures = true
        webView.navigationDelegate = self
        webView.uiDelegate = self
        // Safari-подобный UA: Google реже режет вход во встроенном WebView
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1"
        view.addSubview(webView)

        setupBar()

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // Тёмная тема YouTube через cookie, затем загрузка
        let props: [HTTPCookiePropertyKey: Any] = [
            .domain: ".youtube.com", .path: "/", .name: "PREF", .value: "f6=400",
            .secure: "TRUE", .expires: Date(timeIntervalSinceNow: 31_536_000)
        ]
        if let c = HTTPCookie(properties: props) {
            webView.configuration.websiteDataStore.httpCookieStore.setCookie(c) { [weak self] in self?.go("/") }
        } else {
            go("/")
        }
    }

    private func setupBar() {
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.layer.cornerRadius = 30
        bar.layer.cornerCurve = .continuous
        bar.clipsToBounds = true
        bar.layer.borderWidth = 0.5
        bar.layer.borderColor = UIColor.white.withAlphaComponent(0.18).cgColor

        let stack = UIStackView()
        stack.distribution = .fillEqually
        stack.translatesAutoresizingMaskIntoConstraints = false
        let items = [("house.fill", "/"), ("bolt.fill", "/shorts"),
                     ("play.square.stack.fill", "/feed/subscriptions"),
                     ("person.crop.circle.fill", "/feed/you")]
        for (icon, path) in items {
            let b = UIButton(type: .system)
            b.setImage(UIImage(systemName: icon), for: .normal)
            b.tintColor = UIColor.white.withAlphaComponent(0.85)
            b.addAction(UIAction { [weak self] _ in self?.go(path) }, for: .touchUpInside)
            stack.addArrangedSubview(b)
        }
        bar.contentView.addSubview(stack)
        view.addSubview(bar)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: bar.contentView.topAnchor),
            stack.bottomAnchor.constraint(equalTo: bar.contentView.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: bar.contentView.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: bar.contentView.trailingAnchor, constant: -8),
            bar.heightAnchor.constraint(equalToConstant: 60),
            bar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            bar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            bar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10)
        ])
    }

    private func go(_ path: String) {
        if let url = URL(string: base + path) { webView.load(URLRequest(url: url)) }
    }

    // Внешние ссылки — в Safari, остальное внутри приложения
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url, let host = url.host?.lowercased(),
              url.scheme == "http" || url.scheme == "https" else {
            decisionHandler(.allow); return
        }
        let ok = allowedHosts.contains { host == $0 || host.hasSuffix("." + $0) }
        if ok { decisionHandler(.allow) } else {
            UIApplication.shared.open(url)
            decisionHandler(.cancel)
        }
    }

    // target=_blank открываем в том же окне
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if action.targetFrame == nil { webView.load(action.request) }
        return nil
    }
}
