// The iOS side of the iPhone Duo window placement (SOP R11.65): whether the
// app is on an iPhone Duo display, and which side of the screen its window
// is on in split screen. Read on request and pushed to Dart whenever a
// scene's geometry changes.
import Flutter
import UIKit

final class DuoWindowWatcher: NSObject, DuoWindowHostApi {
  private let flutterApi: DuoWindowFlutterApi
  private let messenger: FlutterBinaryMessenger
  private var observers: [NSObjectProtocol] = []
  private var geometry: [NSKeyValueObservation] = []
  private var last: DuoReading?

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    flutterApi = DuoWindowFlutterApi(binaryMessenger: messenger)
    super.init()
    let names: [Notification.Name] = [
      UIScene.didActivateNotification,
      UIScene.willEnterForegroundNotification,
      UIWindow.didBecomeKeyNotification,
    ]
    for name in names {
      observers.append(
        NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) {
          [weak self] _ in
          self?.watchScenes()
          self?.push()
        })
    }
    watchScenes()
  }

  func stop() {
    observers.forEach { NotificationCenter.default.removeObserver($0) }
    observers.removeAll()
    geometry.forEach { $0.invalidate() }
    geometry.removeAll()
  }

  func read() throws -> DuoReading {
    let reading = current()
    last = reading
    return reading
  }

  /// Moving to the other side of split screen, or the split ending, changes
  /// the scene's effective geometry (observable from iOS 16). Dart also
  /// reads again whenever its window size changes.
  private func watchScenes() {
    guard #available(iOS 16.0, *) else { return }
    geometry.forEach { $0.invalidate() }
    geometry = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .map { scene in
        scene.observe(\.effectiveGeometry, options: [.new]) { [weak self] _, _ in
          DispatchQueue.main.async { self?.push() }
        }
      }
  }

  private func push() {
    let reading = current()
    if let last = last, last.duoDisplay == reading.duoDisplay, last.side == reading.side {
      return
    }
    last = reading
    // Nothing to do if Dart is not listening yet; it reads on start.
    flutterApi.changed(reading: reading) { _ in }
  }

  private func current() -> DuoReading {
    Self.reading(for: flutterWindow())
  }

  /// The window this Flutter instance draws in: the window whose
  /// FlutterViewController runs on this plugin's engine, so an app with two
  /// windows reads each one's own side. Falls back to the key window of the
  /// foremost scene. Never UIScreen.main, which Apple advises against on a
  /// phone with two displays.
  private func flutterWindow() -> UIWindow? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    for scene in scenes {
      for window in scene.windows {
        if let root = window.rootViewController, hostsThisEngine(root) {
          return window
        }
      }
    }
    let order: [UIScene.ActivationState] = [.foregroundActive, .foregroundInactive, .background]
    for state in order {
      for scene in scenes where scene.activationState == state {
        if let window = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first {
          return window
        }
      }
    }
    return nil
  }

  private func hostsThisEngine(_ controller: UIViewController) -> Bool {
    if let flutter = controller as? FlutterViewController {
      let engine: FlutterEngine? = flutter.engine
      if let engineMessenger = engine?.binaryMessenger,
        (engineMessenger as AnyObject) === (messenger as AnyObject)
      {
        return true
      }
    }
    if let presented = controller.presentedViewController, hostsThisEngine(presented) {
      return true
    }
    return controller.children.contains { hostsThisEngine($0) }
  }

  /// The screen, not the window, tells an iPhone Duo display apart: its
  /// shorter side is 466 or 669 points, wider than any other iPhone's 440,
  /// even when the app's own window is only half the screen. Only the phone
  /// idiom counts, so an iPad is never taken for a Duo. The side comes from
  /// the window's frame in that screen's coordinates.
  static func reading(for window: UIWindow?) -> DuoReading {
    guard let window = window, let scene = window.windowScene else {
      return DuoReading(duoDisplay: false, side: .full)
    }
    let screen = scene.screen
    let bounds = screen.bounds
    let phone = scene.traitCollection.userInterfaceIdiom == .phone
    let duo = phone && min(bounds.width, bounds.height) >= 460
    let frame = window.convert(window.bounds, to: screen.coordinateSpace)
    let tolerance: CGFloat = 1
    let touchesLeft = frame.minX <= bounds.minX + tolerance
    let touchesRight = frame.maxX >= bounds.maxX - tolerance
    let side: NavSide
    if touchesLeft == touchesRight {
      side = .full
    } else {
      side = touchesRight ? .right : .left
    }
    return DuoReading(duoDisplay: duo, side: side)
  }
}
