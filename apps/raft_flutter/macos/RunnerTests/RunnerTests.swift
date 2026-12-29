import Cocoa
import FlutterMacOS
import WebKit
import XCTest
@testable import Rafft

class RunnerTests: XCTestCase {

  func testExample() {
    // If you add code to the Runner application, consider adding tests here.
    // See https://developer.apple.com/documentation/xctest for more information about using XCTest.
  }

  func testChildEngineLifetimeGuardExtendsEngineUntilDrainCompletes() {
    weak var weakController: FlutterViewController?
    weak var weakEngine: FlutterEngine?
    var scheduledDelay: TimeInterval?
    var scheduledRelease: (() -> Void)?

    autoreleasepool {
      let controller = FlutterViewController(project: FlutterDartProject())
      weakController = controller
      weakEngine = controller.engine
      RaftChildEngineLifetimeGuard.attach(to: controller, drainDelay: 0.5) { delay, release in
        scheduledDelay = delay
        scheduledRelease = release
      }
    }

    XCTAssertNil(weakController, "The guard must not retain the FlutterViewController")
    XCTAssertNotNil(
      weakEngine, "The FlutterEngine must outlive its controller until queued frame commits drain")
    XCTAssertNil(
      weakEngine?.viewController,
      "The controller must detach from the engine before the delayed release runs")
    XCTAssertEqual(scheduledDelay, 0.5)
    XCTAssertNotNil(scheduledRelease)

    autoreleasepool {
      scheduledRelease?()
      scheduledRelease = nil
    }

    XCTAssertNil(weakEngine, "The FlutterEngine must deallocate once the drain window ends")
  }

  func testChildEngineLifetimeGuardAttachIsIdempotent() {
    weak var weakEngine: FlutterEngine?
    var scheduleCount = 0
    var pendingReleases: [() -> Void] = []

    autoreleasepool {
      let controller = FlutterViewController(project: FlutterDartProject())
      weakEngine = controller.engine
      let schedule: (TimeInterval, @escaping () -> Void) -> Void = { _, release in
        scheduleCount += 1
        pendingReleases.append(release)
      }
      RaftChildEngineLifetimeGuard.attach(to: controller, scheduleRelease: schedule)
      RaftChildEngineLifetimeGuard.attach(to: controller, scheduleRelease: schedule)
    }

    XCTAssertEqual(scheduleCount, 1)
    XCTAssertNotNil(weakEngine)

    autoreleasepool {
      pendingReleases.forEach { $0() }
      pendingReleases.removeAll()
    }

    XCTAssertNil(weakEngine)
  }

  func testChildEngineLifetimeGuardDefaultSchedulerReleasesEngineOnMainRunLoop() {
    weak var weakController: FlutterViewController?
    weak var weakEngine: FlutterEngine?

    autoreleasepool {
      let controller = FlutterViewController(project: FlutterDartProject())
      weakController = controller
      weakEngine = controller.engine
      RaftChildEngineLifetimeGuard.attach(to: controller, drainDelay: 0.05)
    }

    XCTAssertNil(weakController)
    XCTAssertNotNil(weakEngine)

    let released = expectation(description: "FlutterEngine released by the RunLoop.main timer")
    Timer.scheduledTimer(withTimeInterval: 0.01, repeats: true) { timer in
      if weakEngine == nil {
        timer.invalidate()
        released.fulfill()
      }
    }
    wait(for: [released], timeout: 1.0)
  }

  func testBrowserSubframePolicy() {
    let blocked: Set<String> = ["raft.test"]
    for address in ["http://public.test/", "https://public.test/", "about:blank",
                    "about:srcdoc", "blob:https://public.test/id", "data:text/html,example"] {
      XCTAssertTrue(desktopBrowserAllowsNavigation(URL(string: address),
                                                    blockedHosts: blocked, mainFrame: false), address)
    }
    for address in ["https://raft.test./", "https://user:pass@public.test/", "raft://channel/id",
                    "file:///example.html", "about:config", "javascript:void(0)"] {
      XCTAssertFalse(desktopBrowserAllowsNavigation(URL(string: address),
                                                     blockedHosts: blocked, mainFrame: false), address)
    }
    XCTAssertFalse(desktopBrowserAllowsNavigation(URL(string: "about:blank"),
                                                   blockedHosts: blocked, mainFrame: true))
  }

  func testBrowserCloseShortcutUsesActiveLatinLayout() {
    XCTAssertTrue(desktopBrowserCloseShortcut("W", latinFallback: { nil }))
    XCTAssertFalse(desktopBrowserCloseShortcut("z", latinFallback: { "w" }))
    XCTAssertTrue(desktopBrowserCloseShortcut("ц", latinFallback: { "w" }))
    XCTAssertFalse(desktopBrowserCloseShortcut("\u{1b}", latinFallback: { "w" }))
  }

  func testBrowserMediaSuspensionCallsOnlyForTransitions() {
    var media = DesktopBrowserMediaSuspension()
    var calls: [Bool] = []
    XCTAssertFalse(media.muted)
    for requested in [false, true, true, false, false, true, false] {
      media.setMuted(requested) { calls.append($0) }
    }
    XCTAssertEqual(calls, [true, false, true, false])
    XCTAssertFalse(media.muted)
  }

  func testFragmentClickCannotAuthorizeALaterDownloadRedirect() throws {
    let page = try XCTUnwrap(URL(string: "https://public.test/page"))
    let fragment = try XCTUnwrap(URL(string: "\(page.absoluteString)#"))
    let timerTarget = try XCTUnwrap(URL(string: "https://public.test/go"))
    let download = try XCTUnwrap(URL(string: "https://public.test/file"))
    let navigation = NSObject()
    var now: TimeInterval = 0
    var authorization = DesktopBrowserDownloadAuthorization()
    authorization.now = { now }

    authorization.clicked(fragment)
    authorization.authorize(fragment, currentPage: page, requiresLink: true)
    XCTAssertFalse(authorization.consume(fragment))

    now = 5
    authorization.authorize(timerTarget, currentPage: fragment, requiresLink: false)
    authorization.started(timerTarget, navigation: navigation)
    authorization.redirected(download, navigation: navigation)
    XCTAssertFalse(authorization.consume(download))
  }

  func testBrowserDownloadClickCanBeConsumedOnlyOnce() throws {
    let target = try XCTUnwrap(URL(string: "https://public.test/export"))
    let download = try XCTUnwrap(URL(string: "https://cdn.test/file"))
    let navigation = NSObject()
    var now: TimeInterval = 0
    var authorization = DesktopBrowserDownloadAuthorization()
    authorization.now = { now }

    authorization.clicked(download)
    authorization.authorize(download, currentPage: nil, requiresLink: true)
    XCTAssertTrue(authorization.consume(download))
    XCTAssertFalse(authorization.consume(download))

    authorization.clicked(target)
    authorization.authorize(target, currentPage: nil, requiresLink: true)
    authorization.started(target, navigation: navigation)
    now = 0.5
    authorization.redirected(download, navigation: navigation)
    XCTAssertTrue(authorization.consume(download))
    XCTAssertFalse(authorization.consume(download))

    authorization.clicked(target)
    authorization.authorize(target, currentPage: nil, requiresLink: true)
    authorization.started(target, navigation: navigation)
    now = 5
    authorization.redirected(download, navigation: navigation)
    XCTAssertFalse(authorization.consume(download))

    authorization.clicked(target)
    authorization.authorize(target, currentPage: nil, requiresLink: true)
    now = 7
    XCTAssertFalse(authorization.consume(target))
  }

  func testCopyRoutingPolicyAllowsFlutterRespondersAndDefersToNativeControls() {
    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 320, height: 240),
      styleMask: [.titled],
      backing: .buffered,
      defer: false
    )
    let controllerView = NSView(frame: NSRect(x: 0, y: 0, width: 320, height: 240))
    let renderView = NSView(frame: controllerView.bounds)
    let webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
    let textView = NSTextView(frame: NSRect(x: 0, y: 0, width: 100, height: 40))
    let textInputPluginView = NSView(frame: .zero)
    controllerView.addSubview(renderView)
    controllerView.addSubview(webView)
    controllerView.addSubview(textView)
    controllerView.addSubview(textInputPluginView)
    window.contentView = controllerView

    XCTAssertTrue(
      AppDelegate.shouldRouteCopyToFlutter(
        firstResponder: renderView,
        window: window,
        controllerView: controllerView,
        renderView: renderView
      )
    )
    XCTAssertTrue(
      AppDelegate.shouldRouteCopyToFlutter(
        firstResponder: window,
        window: window,
        controllerView: controllerView,
        renderView: renderView
      )
    )
    XCTAssertTrue(
      AppDelegate.shouldRouteCopyToFlutter(
        firstResponder: controllerView,
        window: window,
        controllerView: controllerView,
        renderView: renderView
      )
    )
    XCTAssertTrue(
      AppDelegate.shouldRouteCopyToFlutter(
        firstResponder: nil,
        window: window,
        controllerView: controllerView,
        renderView: renderView
      )
    )
    XCTAssertFalse(
      AppDelegate.shouldRouteCopyToFlutter(
        firstResponder: webView,
        window: window,
        controllerView: controllerView,
        renderView: renderView
      )
    )
    XCTAssertFalse(
      AppDelegate.shouldRouteCopyToFlutter(
        firstResponder: textView,
        window: window,
        controllerView: controllerView,
        renderView: renderView
      )
    )
    XCTAssertFalse(
      AppDelegate.shouldRouteCopyToFlutter(
        firstResponder: textInputPluginView,
        window: window,
        controllerView: controllerView,
        renderView: renderView
      )
    )
  }

  func testAppDelegateCopyRoutesForRenderViewWindowAndControllerView() throws {
    let controller = FlutterViewController(project: FlutterDartProject())
    let window = TestCopyWindow(
      contentRect: NSRect(x: 0, y: 0, width: 320, height: 240),
      styleMask: [.titled],
      backing: .buffered,
      defer: false
    )
    window.contentViewController = controller
    window.orderBack(nil)
    defer { window.orderOut(nil) }

    let renderView = try XCTUnwrap(RaftFlutterResponderRestorer.renderView(for: window))
    let delegate = AppDelegate()
    delegate.keyWindowProvider = { window }
    let menuItem = NSMenuItem(
      title: "Copy",
      action: #selector(AppDelegate.copyFromFlutter(_:)),
      keyEquivalent: "c"
    )

    window.canCopyFromFlutter = true
    XCTAssertTrue(window.makeFirstResponder(renderView))
    XCTAssertTrue(delegate.validateMenuItem(menuItem))
    delegate.copyFromFlutter(menuItem)
    XCTAssertEqual(window.copyCount, 1)

    XCTAssertTrue(window.makeFirstResponder(nil))
    XCTAssertTrue(window.firstResponder === window)
    XCTAssertTrue(delegate.validateMenuItem(menuItem))
    delegate.copyFromFlutter(menuItem)
    XCTAssertEqual(window.copyCount, 2)

    XCTAssertTrue(window.makeFirstResponder(controller.view))
    XCTAssertTrue(delegate.validateMenuItem(menuItem))
    delegate.copyFromFlutter(menuItem)
    XCTAssertEqual(window.copyCount, 3)

    window.canCopyFromFlutter = false
    XCTAssertTrue(window.makeFirstResponder(nil))
    XCTAssertFalse(delegate.validateMenuItem(menuItem))
    delegate.copyFromFlutter(menuItem)
    XCTAssertEqual(window.copyCount, 3)
  }

  func testAppDelegateCopyDefersToNativeTextAndWebResponders() {
    let controller = FlutterViewController(project: FlutterDartProject())
    let window = TestCopyWindow(
      contentRect: NSRect(x: 0, y: 0, width: 320, height: 240),
      styleMask: [.titled],
      backing: .buffered,
      defer: false
    )
    window.contentViewController = controller
    window.orderBack(nil)
    defer { window.orderOut(nil) }

    let delegate = AppDelegate()
    delegate.keyWindowProvider = { window }
    let menuItem = NSMenuItem(
      title: "Copy",
      action: #selector(AppDelegate.copyFromFlutter(_:)),
      keyEquivalent: "c"
    )
    window.canCopyFromFlutter = true

    let textView = NSTextView(frame: NSRect(x: 0, y: 0, width: 120, height: 40))
    controller.view.addSubview(textView)
    XCTAssertTrue(window.makeFirstResponder(textView))
    XCTAssertNil(delegate.copyWindow(for: window))
    delegate.copyFromFlutter(menuItem)
    XCTAssertEqual(window.copyCount, 0)

    let webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 120, height: 80))
    controller.view.addSubview(webView)
    XCTAssertTrue(window.makeFirstResponder(webView))
    XCTAssertNil(delegate.copyWindow(for: window))
    delegate.copyFromFlutter(menuItem)
    XCTAssertEqual(window.copyCount, 0)
  }

  func testResponderRestorerRecoversRenderViewAfterMidResignRemoval() {
    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 320, height: 240),
      styleMask: [.titled],
      backing: .buffered,
      defer: false
    )
    window.autorecalculatesKeyViewLoop = false
    let container = NSView(frame: NSRect(x: 0, y: 0, width: 320, height: 240))
    let renderView = TestAcceptingView(frame: container.bounds)
    let textInputView = TestAcceptingView(frame: NSRect(x: 0, y: 0, width: 40, height: 20))
    container.addSubview(renderView)
    container.addSubview(textInputView)
    window.contentView = container
    window.orderBack(nil)
    defer { window.orderOut(nil) }

    let restorer = RaftFlutterResponderRestorer(window: window) { renderView }
    withExtendedLifetime(restorer) {
      XCTAssertTrue(window.makeFirstResponder(textInputView))
      renderView.canAccept = false
      _ = window.makeFirstResponder(renderView)
      XCTAssertFalse(window.firstResponder === renderView)
      textInputView.removeFromSuperview()
      XCTAssertTrue(window.firstResponder === window)
      renderView.canAccept = true

      let restored = expectation(description: "firstResponder restored after remove")
      DispatchQueue.main.async { restored.fulfill() }
      wait(for: [restored], timeout: 1.0)
      XCTAssertTrue(window.firstResponder === renderView)
    }
  }

  func testResponderRestorerRecoversRenderViewAfterHideAndWindowReset() {
    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 320, height: 240),
      styleMask: [.titled],
      backing: .buffered,
      defer: false
    )
    window.autorecalculatesKeyViewLoop = false
    let container = NSView(frame: NSRect(x: 0, y: 0, width: 320, height: 240))
    let renderView = TestAcceptingView(frame: container.bounds)
    let subview = TestAcceptingView(frame: NSRect(x: 0, y: 0, width: 40, height: 20))
    container.addSubview(renderView)
    container.addSubview(subview)
    window.contentView = container
    window.orderBack(nil)
    defer { window.orderOut(nil) }

    let restorer = RaftFlutterResponderRestorer(window: window) { renderView }
    withExtendedLifetime(restorer) {
      XCTAssertTrue(window.makeFirstResponder(subview))
      subview.isHidden = true

      let afterHide = expectation(description: "firstResponder restored after hide")
      DispatchQueue.main.async { afterHide.fulfill() }
      wait(for: [afterHide], timeout: 1.0)
      XCTAssertTrue(window.firstResponder === renderView)

      XCTAssertTrue(window.makeFirstResponder(nil))
      XCTAssertTrue(window.firstResponder === window)

      let afterReset = expectation(description: "firstResponder restored after window reset")
      DispatchQueue.main.async { afterReset.fulfill() }
      wait(for: [afterReset], timeout: 1.0)
      XCTAssertTrue(window.firstResponder === renderView)
    }
  }

  func testResponderRestorerRespectsNativeResponderDeclineAndHiddenWindow() {
    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 320, height: 240),
      styleMask: [.titled],
      backing: .buffered,
      defer: false
    )
    let container = NSView(frame: NSRect(x: 0, y: 0, width: 320, height: 240))
    let renderView = TestAcceptingView(frame: container.bounds)
    let nativeText = NSTextView(frame: NSRect(x: 0, y: 0, width: 100, height: 40))
    container.addSubview(renderView)
    container.addSubview(nativeText)
    window.contentView = container
    window.orderBack(nil)
    defer { window.orderOut(nil) }

    let restorer = RaftFlutterResponderRestorer(window: window) { renderView }
    withExtendedLifetime(restorer) {
      XCTAssertTrue(window.makeFirstResponder(nativeText))
      XCTAssertFalse(restorer.restoreNowIfNeeded())
      XCTAssertTrue(window.firstResponder === nativeText)

      XCTAssertTrue(window.makeFirstResponder(nil))
      renderView.canAccept = false
      XCTAssertFalse(restorer.restoreNowIfNeeded())
      XCTAssertTrue(window.firstResponder === window)

      renderView.canAccept = true
      window.orderOut(nil)
      XCTAssertFalse(restorer.restoreNowIfNeeded())
      XCTAssertTrue(window.firstResponder === window)
    }
  }

  func testDesktopBrowserWebViewRetireAndRemoveRestoreFlutterRenderView() throws {
    let controller = FlutterViewController(project: FlutterDartProject())
    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
      styleMask: [.titled],
      backing: .buffered,
      defer: false
    )
    window.contentViewController = controller
    window.orderBack(nil)
    defer { window.orderOut(nil) }

    let renderView = try XCTUnwrap(RaftFlutterResponderRestorer.renderView(for: window))
    let channel1 = FlutterMethodChannel(
      name: "app.raft/desktop_browser/test1",
      binaryMessenger: controller.engine.binaryMessenger
    )
    let browser1 = DesktopBrowserWebView(
      configuration: WKWebViewConfiguration(),
      blockedHosts: [],
      channel: channel1
    )
    browser1.frame = controller.view.bounds
    let descendant = TestAcceptingView(frame: NSRect(x: 0, y: 0, width: 40, height: 20))
    browser1.addSubview(descendant)
    controller.view.addSubview(browser1)
    XCTAssertTrue(window.makeFirstResponder(descendant))
    XCTAssertFalse(window.firstResponder === renderView)

    browser1.retire()
    XCTAssertTrue(window.firstResponder === renderView)

    let channel2 = FlutterMethodChannel(
      name: "app.raft/desktop_browser/test2",
      binaryMessenger: controller.engine.binaryMessenger
    )
    let browser2 = DesktopBrowserWebView(
      configuration: WKWebViewConfiguration(),
      blockedHosts: [],
      channel: channel2
    )
    browser2.frame = controller.view.bounds
    controller.view.addSubview(browser2)
    XCTAssertTrue(window.makeFirstResponder(browser2))
    XCTAssertFalse(window.firstResponder === renderView)

    browser2.removeFromSuperview()
    XCTAssertTrue(window.firstResponder === renderView)
  }
}

private final class TestCopyWindow: NSWindow, RaftCopyWindow {
  var canCopyFromFlutter = false
  var copyCount = 0

  func copyFromMenu() {
    copyCount += 1
  }
}

private final class TestAcceptingView: NSView {
  var canAccept = true
  override var acceptsFirstResponder: Bool { canAccept }
  override func becomeFirstResponder() -> Bool { canAccept }
}
