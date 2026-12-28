// The iOS side of the comfort signals (SOP R11.57): Reduce Transparency, Low
// Power Mode and the thermal state, read on request and pushed to Dart
// whenever one changes. It also starts the iPhone Duo window placement
// (SOP R11.65, DuoWindowWatcher.swift).
import Flutter
import UIKit

public class ThreefoldUiPlugin: NSObject, FlutterPlugin, ComfortSignalsHostApi {
  private let messenger: FlutterBinaryMessenger
  private let flutterApi: ComfortSignalsFlutterApi
  private var observers: [NSObjectProtocol] = []
  private let duoWindow: DuoWindowWatcher

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    self.flutterApi = ComfortSignalsFlutterApi(binaryMessenger: messenger)
    self.duoWindow = DuoWindowWatcher(messenger: messenger)
    super.init()
    let names: [Notification.Name] = [
      UIAccessibility.reduceTransparencyStatusDidChangeNotification,
      .NSProcessInfoPowerStateDidChange,
      ProcessInfo.thermalStateDidChangeNotification,
    ]
    // Power and thermal notifications arrive on any thread; Flutter channels
    // must be used from the main thread.
    for name in names {
      observers.append(
        NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) {
          [weak self] _ in self?.push()
        })
    }
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = ThreefoldUiPlugin(messenger: registrar.messenger())
    ComfortSignalsHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance)
    DuoWindowHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance.duoWindow)
    registrar.publish(instance)
  }

  public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
    observers.forEach { NotificationCenter.default.removeObserver($0) }
    observers.removeAll()
    ComfortSignalsHostApiSetup.setUp(binaryMessenger: messenger, api: nil)
    duoWindow.stop()
    DuoWindowHostApiSetup.setUp(binaryMessenger: messenger, api: nil)
  }

  func read() throws -> ComfortReading {
    current()
  }

  private func current() -> ComfortReading {
    ComfortReading(
      reduceTransparency: UIAccessibility.isReduceTransparencyEnabled,
      lowPowerMode: ProcessInfo.processInfo.isLowPowerModeEnabled,
      thermal: Self.level(ProcessInfo.processInfo.thermalState))
  }

  private func push() {
    // Nothing to do if Dart is not listening yet; it reads on start.
    flutterApi.changed(reading: current()) { _ in }
  }

  private static func level(_ state: ProcessInfo.ThermalState) -> ThermalLevel {
    switch state {
    case .nominal: return .nominal
    case .fair: return .fair
    case .serious: return .serious
    case .critical: return .critical
    @unknown default: return .critical
    }
  }
}
