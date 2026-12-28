import Carbon
import Cocoa
import FlutterMacOS
import WebKit

func desktopBrowserAllowsNavigation(_ url: URL?, blockedHosts: Set<String>,
                                    mainFrame: Bool) -> Bool {
  guard let url, let scheme = url.scheme?.lowercased() else { return false }
  if !mainFrame && (scheme == "blob" || scheme == "data" ||
      ["about:blank", "about:srcdoc"].contains(url.absoluteString.lowercased())) {
    return true
  }
  guard scheme == "https" || scheme == "http",
        let host = url.host?.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ".")),
        !host.isEmpty, url.user == nil, url.password == nil else { return false }
  return !blockedHosts.contains(host)
}

func desktopBrowserCloseShortcut(_ character: String?, latinFallback: () -> String?) -> Bool {
  guard let character = character?.lowercased() else { return false }
  if character.utf8.allSatisfy({ $0 < 128 }) {
    return character == "w"
  }
  return latinFallback()?.lowercased() == "w"
}

struct DesktopBrowserMediaSuspension {
  private(set) var muted = false

  mutating func setMuted(_ next: Bool, apply: (Bool) -> Void) {
    guard next != muted else { return }
    muted = next
    apply(next)
  }
}

struct DesktopBrowserDownloadAuthorization {
  var now: () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }
  private var input: (time: TimeInterval, link: URL?)?
  private var pending: (url: URL, navigation: AnyObject?)?

  mutating func clicked(_ link: URL?) {
    clear()
    input = (now(), link)
  }

  mutating func authorize(_ url: URL, currentPage: URL?, requiresLink: Bool) {
    if let currentPage, var target = URLComponents(url: url, resolvingAgainstBaseURL: false),
       target.fragment != nil {
      target.fragment = nil
      var current = URLComponents(url: currentPage, resolvingAgainstBaseURL: false)
      current?.fragment = nil
      if target == current {
        clear()
        return
      }
    }
    guard let input, fresh, pending == nil, !requiresLink || input.link == url else { return }
    pending = (url, nil)
  }

  mutating func started(_ url: URL?, navigation: AnyObject?) {
    guard fresh, let pending, pending.navigation == nil, pending.url == url,
          let navigation else {
      clear()
      return
    }
    self.pending = (pending.url, navigation)
  }

  mutating func redirected(_ url: URL?, navigation: AnyObject?) {
    guard let active = pending?.navigation, active === navigation else { return }
    guard fresh, let url else { clear(); return }
    pending = (url, active)
  }

  mutating func failed(_ navigation: AnyObject?) {
    if let active = pending?.navigation, active === navigation { clear() }
  }

  mutating func consume(_ url: URL) -> Bool {
    guard fresh else { clear(); return false }
    guard pending?.url == url else { return false }
    clear()
    return true
  }

  mutating func clear() {
    input = nil
    pending = nil
  }

  private var fresh: Bool {
    guard let input else { return false }
    return now() - input.time <= 1
  }
}

private final class BrowserDownloadClickHandler: NSObject, WKScriptMessageHandler {
  static let name = "raftBrowserDownloadClick"
  static let world = WKContentWorld.world(name: "raftBrowserDownloads")
  static let source = """
    window.addEventListener('click', event => {
      if (!event.isTrusted || event.defaultPrevented) return;
      const path = event.composedPath();
      const editable = node => node?.isContentEditable ||
          node instanceof HTMLInputElement &&
            !['button', 'submit', 'image', 'reset'].includes(node.type) ||
          node instanceof HTMLTextAreaElement || node instanceof HTMLSelectElement;
      if (path.some(editable) ||
          event.detail === 0 && editable(document.activeElement)) return;
      const link = path.find(node => node instanceof HTMLAnchorElement && node.hasAttribute('href'));
      window.webkit.messageHandlers.raftBrowserDownloadClick.postMessage(link ? link.href : '');
    }, true);
    """

  weak var view: DesktopBrowserWebView?

  func userContentController(_ controller: WKUserContentController,
                             didReceive message: WKScriptMessage) {
    guard message.frameInfo.isMainFrame, let link = message.body as? String else { return }
    view?.observeDownloadClick(link)
  }
}

final class DesktopBrowserViewFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger
  private var sessions: [Int64: BrowserSession] = [:]

  private final class BrowserSession {
    let dataStore = WKWebsiteDataStore.nonPersistent()
    let views = NSHashTable<DesktopBrowserWebView>.weakObjects()
  }

  static func register(with registry: FlutterPluginRegistry) {
    let registrar = registry.registrar(forPlugin: "RaftDesktopBrowser")
    let factory = DesktopBrowserViewFactory(messenger: registrar.messenger)
    registrar.register(
      factory,
      withId: "app.raft/desktop_browser"
    )
    let channel = FlutterMethodChannel(
      name: "app.raft/desktop_browser",
      binaryMessenger: registrar.messenger
    )
    channel.setMethodCallHandler { [weak factory] call, result in
      guard call.method == "retireBrowserSession",
            let session = call.arguments as? NSNumber else {
        result(FlutterMethodNotImplemented)
        return
      }
      factory?.sessions.removeValue(forKey: session.int64Value)?.views.allObjects
        .forEach { $0.retire() }
      result(nil)
    }
  }

  private init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
  }

  func createArgsCodec() -> (FlutterMessageCodec & NSObjectProtocol)? {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withViewIdentifier viewId: Int64, arguments args: Any?) -> NSView {
    guard let args = args as? [String: Any],
          let id = (args["session"] as? NSNumber)?.int64Value,
          let blockedHosts = args["blockedHosts"] as? [String] else { return NSView() }
    let session = sessions[id] ?? BrowserSession()
    sessions[id] = session
    let configuration = WKWebViewConfiguration()
    configuration.websiteDataStore = session.dataStore
    configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
    let channel = FlutterMethodChannel(
      name: "app.raft/desktop_browser/\(viewId)",
      binaryMessenger: messenger
    )
    let view = DesktopBrowserWebView(
      configuration: configuration,
      blockedHosts: Set(blockedHosts.map { $0.lowercased() }),
      channel: channel
    )
    session.views.add(view)
    return view
  }
}

final class DesktopBrowserWebView: WKWebView, WKNavigationDelegate, WKUIDelegate {
  private let channel: FlutterMethodChannel
  private let blockedHosts: Set<String>
  private var observations: [NSKeyValueObservation] = []
  private var retryURL: URL?
  private var downloads = DesktopBrowserDownloadAuthorization()
  private var media = DesktopBrowserMediaSuspension()

  init(configuration: WKWebViewConfiguration, blockedHosts: Set<String>, channel: FlutterMethodChannel) {
    self.channel = channel
    self.blockedHosts = blockedHosts
    let clickHandler = BrowserDownloadClickHandler()
    configuration.userContentController.add(clickHandler,
      contentWorld: BrowserDownloadClickHandler.world, name: BrowserDownloadClickHandler.name)
    configuration.userContentController.addUserScript(WKUserScript(
      source: BrowserDownloadClickHandler.source, injectionTime: .atDocumentStart,
      forMainFrameOnly: true, in: BrowserDownloadClickHandler.world
    ))
    super.init(frame: .zero, configuration: configuration)
    clickHandler.view = self
    navigationDelegate = self
    uiDelegate = self
    observations = [
      observe(\.url) { [weak self] _, _ in self?.report() },
      observe(\.title) { [weak self] _, _ in self?.report() },
      observe(\.isLoading) { [weak self] _, _ in self?.report() },
      observe(\.canGoBack) { [weak self] _, _ in self?.report() },
      observe(\.canGoForward) { [weak self] _, _ in self?.report() },
    ]
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { result(FlutterMethodNotImplemented); return }
      switch call.method {
      case "load":
        guard let raw = call.arguments as? String,
              let url = URL(string: raw),
              self.allows(url) else {
          result(FlutterError(code: "invalid_url", message: nil, details: nil))
          return
        }
        self.downloads.clear()
        self.load(URLRequest(url: url))
      case "back":
        self.downloads.clear()
        self.goBack()
      case "forward":
        self.downloads.clear()
        self.goForward()
      case "reload":
        self.downloads.clear()
        if let retryURL = self.retryURL {
          self.load(URLRequest(url: retryURL))
        } else {
          self.reload()
        }
      case "setMuted":
        guard let muted = call.arguments as? Bool else {
          result(FlutterError(code: "invalid_mute", message: nil, details: nil))
          return
        }
        self.setMuted(muted)
      default:
        result(FlutterMethodNotImplemented)
        return
      }
      result(nil)
    }
  }

  required init?(coder: NSCoder) { return nil }

  func retire() {
    let hadKeyboard = ownsKeyboard
    let hostWindow = window
    observations.removeAll()
    navigationDelegate = nil
    uiDelegate = nil
    channel.setMethodCallHandler(nil)
    stopLoading()
    downloads.clear()
    pauseAllMediaPlayback(completionHandler: nil)
    setMuted(false)
    configuration.userContentController.removeScriptMessageHandler(
      forName: BrowserDownloadClickHandler.name, contentWorld: BrowserDownloadClickHandler.world
    )
    isHidden = true
    if hadKeyboard {
      RaftFlutterResponderRestorer.restoreRenderViewIfNeeded(in: hostWindow)
    }
  }

  override func removeFromSuperview() {
    let hadKeyboard = ownsKeyboard
    let hostWindow = window
    super.removeFromSuperview()
    if hadKeyboard {
      RaftFlutterResponderRestorer.restoreRenderViewIfNeeded(in: hostWindow)
    }
  }

  deinit {
    channel.setMethodCallHandler(nil)
  }

  private func allows(_ url: URL?) -> Bool {
    desktopBrowserAllowsNavigation(url, blockedHosts: blockedHosts, mainFrame: true)
  }

  private func setMuted(_ muted: Bool) {
    media.setMuted(muted) { suspended in
      if suspended { downloads.clear() }
      setAllMediaPlaybackSuspended(suspended, completionHandler: nil)
    }
  }

  private func report() {
    var fields: [String: Any] = [
      "type": "browserState",
      "title": title ?? "",
      "back": canGoBack,
      "forward": canGoForward,
      "loading": isLoading,
    ]
    if allows(url) { fields["url"] = url?.absoluteString }
    channel.invokeMethod("event", arguments: fields)
  }

  func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
               decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
    let mainFrame = action.targetFrame?.isMainFrame != false
    let url = action.request.url
    let allowed = desktopBrowserAllowsNavigation(url, blockedHosts: blockedHosts,
                                                 mainFrame: mainFrame)
    if mainFrame && allowed, let url {
      let currentPage = action.shouldPerformDownload ? nil : webView.url
      switch action.navigationType {
      case .linkActivated: downloads.authorize(url, currentPage: currentPage, requiresLink: true)
      case .formSubmitted, .other:
        downloads.authorize(url, currentPage: currentPage, requiresLink: false)
      default: break
      }
    }
    if action.shouldPerformDownload {
      if mainFrame { openDownload(url) }
      decisionHandler(.cancel)
      return
    }
    decisionHandler(allowed ? .allow : .cancel)
  }

  func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
               decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
    let url = response.response.url
    guard desktopBrowserAllowsNavigation(url, blockedHosts: blockedHosts,
                                         mainFrame: response.isForMainFrame) else {
      decisionHandler(.cancel)
      return
    }
    guard response.isForMainFrame else { decisionHandler(.allow); return }
    let disposition = (response.response as? HTTPURLResponse)?
      .value(forHTTPHeaderField: "Content-Disposition")?.split(separator: ";").first?
      .trimmingCharacters(in: .whitespacesAndNewlines)
    guard response.canShowMIMEType, disposition?.lowercased() != "attachment" else {
      openDownload(url)
      decisionHandler(.cancel)
      return
    }
    downloads.clear()
    decisionHandler(.allow)
  }

  func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
               for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
    if action.targetFrame == nil {
      openExternal(action.request.url)
    }
    return nil
  }

  private func openExternal(_ url: URL?) {
    if let url, allows(url) {
      channel.invokeMethod("event", arguments: ["type": "openExternal", "url": url.absoluteString])
    }
  }

  private func openDownload(_ url: URL?) {
    guard !media.muted, let url, allows(url), downloads.consume(url) else { return }
    openExternal(url)
  }

  private var ownsKeyboard: Bool {
    guard let responder = window?.firstResponder as? NSView else { return false }
    return responder === self || responder.isDescendant(of: self)
  }

  fileprivate func observeDownloadClick(_ link: String) {
    guard !media.muted, !isHiddenOrHasHiddenAncestor else { return }
    downloads.clicked(link.isEmpty ? nil : URL(string: link))
  }

  func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
    downloads.started(webView.url, navigation: navigation)
    retryURL = nil
    channel.invokeMethod("event", arguments: ["type": "navigationStarted"])
  }

  func webView(_ webView: WKWebView,
               didReceiveServerRedirectForProvisionalNavigation navigation: WKNavigation!) {
    downloads.redirected(webView.url, navigation: navigation)
  }

  func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
    downloads.clear()
    channel.invokeMethod("event", arguments: ["type": "failed"])
  }

  func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
    downloads.failed(navigation)
    reportFailure(error)
  }

  func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
    reportFailure(error)
  }

  private func reportFailure(_ error: Error) {
    let failure = error as NSError
    if (failure.domain == NSURLErrorDomain && failure.code == NSURLErrorCancelled) ||
       (failure.domain == "WebKitErrorDomain" && failure.code == 102) { return }
    let failedURL = failure.userInfo[NSURLErrorFailingURLErrorKey] as? URL
    retryURL = allows(failedURL) ? failedURL : nil
    var event = ["type": "failed"]
    if let retryURL { event["url"] = retryURL.absoluteString }
    channel.invokeMethod("event", arguments: event)
  }

  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    let modifiers = event.modifierFlags.intersection([.command, .control, .shift, .option])
    if modifiers == .command,
       ownsKeyboard,
       desktopBrowserCloseShortcut(event.charactersIgnoringModifiers,
                                  latinFallback: { self.latinKey(event.keyCode) }) {
      if !event.isARepeat {
        channel.invokeMethod("event", arguments: ["type": "closeTab"])
      }
      return true
    }
    return super.performKeyEquivalent(with: event)
  }

  private func latinKey(_ keyCode: UInt16) -> String? {
    guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
          let data = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData),
          let bytes = CFDataGetBytePtr(Unmanaged<CFData>.fromOpaque(data).takeUnretainedValue())
    else { return nil }
    let layout = UnsafeRawPointer(bytes).assumingMemoryBound(to: UCKeyboardLayout.self)
    var deadKey: UInt32 = 0
    var count = 0
    var characters = [UniChar](repeating: 0, count: 4)
    let result = UCKeyTranslate(layout, keyCode, UInt16(kUCKeyActionDown), 0,
                                UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysMask),
                                &deadKey, characters.count, &count, &characters)
    return result == noErr ? String(decoding: characters.prefix(count), as: UTF16.self) : nil
  }
}
