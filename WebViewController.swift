import UIKit
import WebKit

final class WebViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, UITextFieldDelegate {
    private let webView: WKWebView
    private let bottomBar = GlassView()
    private let titlePill = GlassView()
    private let searchButton = GlassView()
    private let searchField = GlassView()
    private let textField = UITextField()
    private var observers: [NSKeyValueObservation] = []
    private var onShorts = false
    private var searching = false
    private let haptic = UIImpactFeedbackGenerator(style: .light)

    private let base = "https://m.youtube.com"
    private let bg = UIColor(red: 0.03, green: 0.03, blue: 0.05, alpha: 1)
    private let purple = UIColor(red: 0.62, green: 0.36, blue: 1.0, alpha: 1)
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
        configureWebView()
        buildBottomBar()
        buildTopBar()
        haptic.prepare()

        observers.append(webView.observe(\.url, options: [.new]) { [weak self] wv, _ in
            DispatchQueue.main.async { self?.urlChanged(wv.url) }
        })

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

    // MARK: - Web view

    private func configureWebView() {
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
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1"
        view.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func go(_ path: String) {
        if let url = URL(string: base + path) { webView.load(URLRequest(url: url)) }
    }

    private func urlChanged(_ url: URL?) {
        let s = url?.path.hasPrefix("/shorts") ?? false
        guard s != onShorts else { return }
        onShorts = s
        updateTitleVisibility(animated: true)
    }

    // MARK: - Bottom bar

    private func buildBottomBar() {
        bottomBar.translatesAutoresizingMaskIntoConstraints = false
        let stack = UIStackView()
        stack.distribution = .fillEqually
        stack.translatesAutoresizingMaskIntoConstraints = false
        let items = [("house.fill", "/"), ("bolt.fill", "/shorts"),
                     ("play.square.stack.fill", "/feed/subscriptions"),
                     ("person.crop.circle.fill", "/feed/you")]
        for (icon, path) in items {
            let b = UIButton(type: .system)
            b.setImage(UIImage(systemName: icon), for: .normal)
            b.tintColor = UIColor.white.withAlphaComponent(0.9)
            b.addAction(UIAction { [weak self] _ in
                self?.haptic.impactOccurred()
                self?.go(path)
            }, for: .touchUpInside)
            stack.addArrangedSubview(b)
        }
        bottomBar.contentView.addSubview(stack)
        view.addSubview(bottomBar)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: bottomBar.contentView.topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomBar.contentView.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: bottomBar.contentView.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: bottomBar.contentView.trailingAnchor, constant: -8),
            bottomBar.heightAnchor.constraint(equalToConstant: 60),
            bottomBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            bottomBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            bottomBar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10)
        ])
    }

    // MARK: - Top bar (название + поиск)

    private func buildTopBar() {
        // Название
        let label = UILabel()
        label.text = "GlassTube"
        var font = UIFont.systemFont(ofSize: 19, weight: .heavy)
        if let d = font.fontDescriptor.withDesign(.rounded) { font = UIFont(descriptor: d, size: 19) }
        label.font = font
        label.textColor = purple
        label.translatesAutoresizingMaskIntoConstraints = false
        titlePill.translatesAutoresizingMaskIntoConstraints = false
        titlePill.contentView.addSubview(label)
        titlePill.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(homeTapped)))

        // Кнопка поиска
        searchButton.translatesAutoresizingMaskIntoConstraints = false
        let sb = UIButton(type: .system)
        sb.setImage(UIImage(systemName: "magnifyingglass",
                            withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)), for: .normal)
        sb.tintColor = .white
        sb.translatesAutoresizingMaskIntoConstraints = false
        sb.addAction(UIAction { [weak self] _ in self?.setSearch(true) }, for: .touchUpInside)
        searchButton.contentView.addSubview(sb)

        // Строка поиска
        searchField.translatesAutoresizingMaskIntoConstraints = false
        searchField.alpha = 0
        searchField.isHidden = true
        let icon = UIImageView(image: UIImage(systemName: "magnifyingglass"))
        icon.tintColor = UIColor.white.withAlphaComponent(0.6)
        icon.translatesAutoresizingMaskIntoConstraints = false
        textField.translatesAutoresizingMaskIntoConstraints = false
        textField.attributedPlaceholder = NSAttributedString(
            string: "Поиск", attributes: [.foregroundColor: UIColor.white.withAlphaComponent(0.45)])
        textField.textColor = .white
        textField.tintColor = purple
        textField.returnKeyType = .search
        textField.keyboardAppearance = .dark
        textField.autocapitalizationType = .none
        textField.autocorrectionType = .no
        textField.delegate = self
        let close = UIButton(type: .system)
        close.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        close.tintColor = UIColor.white.withAlphaComponent(0.6)
        close.translatesAutoresizingMaskIntoConstraints = false
        close.addAction(UIAction { [weak self] _ in self?.setSearch(false) }, for: .touchUpInside)
        searchField.contentView.addSubview(icon)
        searchField.contentView.addSubview(textField)
        searchField.contentView.addSubview(close)

        view.addSubview(titlePill)
        view.addSubview(searchButton)
        view.addSubview(searchField)

        let top = view.safeAreaLayoutGuide.topAnchor
        NSLayoutConstraint.activate([
            titlePill.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            titlePill.topAnchor.constraint(equalTo: top, constant: 6),
            titlePill.heightAnchor.constraint(equalToConstant: 40),
            label.leadingAnchor.constraint(equalTo: titlePill.contentView.leadingAnchor, constant: 16),
            label.trailingAnchor.constraint(equalTo: titlePill.contentView.trailingAnchor, constant: -16),
            label.centerYAnchor.constraint(equalTo: titlePill.contentView.centerYAnchor),

            searchButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
            searchButton.topAnchor.constraint(equalTo: top, constant: 6),
            searchButton.widthAnchor.constraint(equalToConstant: 40),
            searchButton.heightAnchor.constraint(equalToConstant: 40),
            sb.topAnchor.constraint(equalTo: searchButton.contentView.topAnchor),
            sb.bottomAnchor.constraint(equalTo: searchButton.contentView.bottomAnchor),
            sb.leadingAnchor.constraint(equalTo: searchButton.contentView.leadingAnchor),
            sb.trailingAnchor.constraint(equalTo: searchButton.contentView.trailingAnchor),

            searchField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            searchField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
            searchField.topAnchor.constraint(equalTo: top, constant: 4),
            searchField.heightAnchor.constraint(equalToConstant: 44),
            icon.leadingAnchor.constraint(equalTo: searchField.contentView.leadingAnchor, constant: 16),
            icon.centerYAnchor.constraint(equalTo: searchField.contentView.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 18),
            close.trailingAnchor.constraint(equalTo: searchField.contentView.trailingAnchor, constant: -10),
            close.centerYAnchor.constraint(equalTo: searchField.contentView.centerYAnchor),
            close.widthAnchor.constraint(equalToConstant: 32),
            close.heightAnchor.constraint(equalToConstant: 32),
            textField.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 8),
            textField.trailingAnchor.constraint(equalTo: close.leadingAnchor, constant: -6),
            textField.topAnchor.constraint(equalTo: searchField.contentView.topAnchor),
            textField.bottomAnchor.constraint(equalTo: searchField.contentView.bottomAnchor)
        ])
    }

    @objc private func homeTapped() {
        haptic.impactOccurred()
        go("/")
    }

    private func updateTitleVisibility(animated: Bool) {
        let visible = !(onShorts || searching)
        titlePill.isUserInteractionEnabled = visible
        let change = { self.titlePill.alpha = visible ? 1 : 0 }
        if animated { UIView.animate(withDuration: 0.2, animations: change) } else { change() }
    }

    private func setSearch(_ on: Bool) {
        searching = on
        searchButton.isUserInteractionEnabled = !on
        if on {
            searchField.isHidden = false
            searchField.transform = CGAffineTransform(scaleX: 0.9, y: 0.9)
        }
        UIView.animate(withDuration: 0.25, animations: {
            self.searchField.alpha = on ? 1 : 0
            self.searchField.transform = on ? .identity : CGAffineTransform(scaleX: 0.9, y: 0.9)
            self.searchButton.alpha = on ? 0 : 1
        }, completion: { _ in
            if !on { self.searchField.isHidden = true }
        })
        updateTitleVisibility(animated: true)
        if on {
            textField.text = ""
            textField.becomeFirstResponder()
        } else {
            textField.resignFirstResponder()
        }
    }

    func textFieldShouldReturn(_ tf: UITextField) -> Bool {
        let q = (tf.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !q.isEmpty {
            var c = URLComponents(string: base + "/results")
            c?.queryItems = [URLQueryItem(name: "search_query", value: q)]
            if let url = c?.url { webView.load(URLRequest(url: url)) }
        }
        setSearch(false)
        return true
    }

    // MARK: - Navigation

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

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if action.targetFrame == nil { webView.load(action.request) }
        return nil
    }
}
