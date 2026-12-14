import Cocoa
import FlutterMacOS
import XCTest
@testable import Raft

class RunnerTests: XCTestCase {

  func testExample() {
    // If you add code to the Runner application, consider adding tests here.
    // See https://developer.apple.com/documentation/xctest for more information about using XCTest.
  }

  func testIntegratedTitleBarLeavesWindowMovesToFlutter() {
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 800, height: 600),
      styleMask: [.titled, .closable, .miniaturizable, .resizable],
      backing: .buffered, defer: true)
    let messenger = TitleBarMessengerStub()
    let titleBar = RaftTitleBar(window: window, messenger: messenger)
    // #402: the system moved the window on a drag in the band even when the
    // press went only to Flutter, so a drag in a header text field moved it.
    XCTAssertFalse(window.isMovable)

    messenger.call("setIntegrated", ["enabled": false, "height": 48])
    XCTAssertTrue(window.isMovable)

    messenger.call("setIntegrated", ["enabled": true, "height": 48])
    XCTAssertFalse(window.isMovable)
    withExtendedLifetime(titleBar) {}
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
}

private final class TitleBarMessengerStub: NSObject, FlutterBinaryMessenger {
  private var handlers: [String: FlutterBinaryMessageHandler] = [:]

  func call(_ method: String, _ arguments: Any?) {
    let message = FlutterStandardMethodCodec.sharedInstance()
      .encode(FlutterMethodCall(methodName: method, arguments: arguments))
    handlers["app.raft/titlebar"]?(message) { _ in }
  }

  func send(onChannel channel: String, message: Data?) {}

  func send(onChannel channel: String, message: Data?, binaryReply callback: FlutterBinaryReply?) {}

  func setMessageHandlerOnChannel(_ channel: String,
    binaryMessageHandler handler: FlutterBinaryMessageHandler?) -> FlutterBinaryMessengerConnection {
    handlers[channel] = handler
    return 1
  }

  func cleanUpConnection(_ connection: FlutterBinaryMessengerConnection) {}
}
