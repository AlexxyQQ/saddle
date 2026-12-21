import CallKit
import CoreBluetooth
import CoreTelephony
import Flutter
import MediaPlayer
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  /// Belongs to the app, not the window: when iOS relaunches Saddle into the background
  /// for a Bluetooth event no scene connects, and Dart still has to start.
  let engine = FlutterEngine(name: "saddle")

  private let linkedDisplays = LinkedVehicleDisplays()
  private let vehicleSearch = VehicleSearchCentral()
  private let notificationSharing = NotificationSharingCentral()
  private let calls = PhoneCallMonitor()
  private let nowPlaying = NowPlayingMonitor()
  private lazy var phone = PhoneStatusChannel(calls: calls)

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    engine.run()
    GeneratedPluginRegistrant.register(with: engine)
    if let registrar = engine.registrar(forPlugin: "LinkedVehicleDisplays") {
      linkedDisplays.register(with: registrar.messenger())
    }
    if let registrar = engine.registrar(forPlugin: "SaddleVehicleSearch") {
      vehicleSearch.register(with: registrar.messenger())
    }
    vehicleSearch.launch(options: launchOptions)
    if let registrar = engine.registrar(forPlugin: "SaddleNotificationSharing") {
      notificationSharing.register(with: registrar.messenger())
    }
    if let registrar = engine.registrar(forPlugin: "SaddlePhone") {
      phone.register(with: registrar.messenger())
      calls.register(with: registrar.messenger())
    }
    if let registrar = engine.registrar(forPlugin: "SaddleNowPlaying") {
      nowPlaying.register(with: registrar.messenger())
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

/// Shows the app's engine in a window. Apps built with the iOS 27 SDK are terminated at
/// launch unless they adopt the scene lifecycle.
final class SceneDelegate: FlutterSceneDelegate {
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    if let windowScene = scene as? UIWindowScene,
      let engine = (UIApplication.shared.delegate as? AppDelegate)?.engine
    {
      engine.viewController = nil
      let window = UIWindow(windowScene: windowScene)
      let controller = FlutterViewController(engine: engine, nibName: nil, bundle: nil)
      controller.view.backgroundColor = UIColor(named: "LaunchBackgroundColor")
      window.rootViewController = controller
      self.window = window
      window.makeKeyAndVisible()
    }
    super.scene(scene, willConnectTo: session, options: connectionOptions)
  }
}

/// `saddle/phone`: the phone status the vehicle cluster shows. iOS has no public
/// signal-strength API, so a phone with a cellular data radio reports full bars and
/// one without reports none. Network types use Android's TelephonyManager codes so
/// the Dart side maps both platforms the same way.
final class PhoneStatusChannel {
  static let channelName = "saddle/phone"

  private let calls: PhoneCallMonitor
  private let network = CTTelephonyNetworkInfo()

  init(calls: PhoneCallMonitor) {
    self.calls = calls
  }

  func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "status", let self else {
        result(FlutterMethodNotImplemented)
        return
      }
      result(self.status())
    }
  }

  private func status() -> [String: Int] {
    let device = UIDevice.current
    device.isBatteryMonitoringEnabled = true
    let level = device.batteryLevel
    let network = networkType()
    return [
      "battery": level < 0 ? 0 : Int((level * 100).rounded()),
      "signal": network == 0 ? 0 : 4,
      "network": network,
      "missedCalls": calls.missed,
    ]
  }

  private func networkType() -> Int {
    let radios = network.serviceCurrentRadioAccessTechnology ?? [:]
    let data = network.dataServiceIdentifier.flatMap { radios[$0] }
    guard let radio = data ?? radios.values.first else { return 0 }
    switch radio {
    case CTRadioAccessTechnologyNR, CTRadioAccessTechnologyNRNSA: return 20
    case CTRadioAccessTechnologyLTE: return 13
    case CTRadioAccessTechnologyeHRPD: return 14
    case CTRadioAccessTechnologyHSDPA: return 8
    case CTRadioAccessTechnologyHSUPA: return 9
    case CTRadioAccessTechnologyWCDMA: return 3
    case CTRadioAccessTechnologyCDMAEVDORevB: return 12
    case CTRadioAccessTechnologyCDMAEVDORevA: return 6
    case CTRadioAccessTechnologyCDMAEVDORev0: return 5
    case CTRadioAccessTechnologyCDMA1x: return 7
    case CTRadioAccessTechnologyEdge: return 2
    case CTRadioAccessTechnologyGPRS: return 1
    default: return 0
    }
  }
}

/// `saddle/notifications` on iOS: call state from CallKit's call observer, sent as
/// the same `phone` events Android's telephony listener sends, with `outgoing` set
/// while the only live calls are ones the phone placed. iOS never exposes the other
/// party's name or number to other apps (CXCall has neither, and no entitlement a
/// sideloaded app can get changes that), and no app can answer or end a call, so the
/// cluster shows "Unknown" for an incoming call, "Outgoing call" for an outgoing one,
/// and its call buttons do nothing. Needs no entitlement, so it works when
/// sideloaded and under LiveContainer.
final class PhoneCallMonitor: NSObject, CXCallObserverDelegate, FlutterStreamHandler {
  static let eventChannelName = "saddle/notifications"

  private let observer = CXCallObserver()
  private var sink: FlutterEventSink?
  private var lastState = "idle"
  private var lastOutgoing = false
  private var ringing = Set<UUID>()
  private(set) var missed = 0

  override init() {
    super.init()
    observer.setDelegate(self, queue: .main)
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(seen),
      name: UIApplication.willEnterForegroundNotification,
      object: nil
    )
  }

  func register(with messenger: FlutterBinaryMessenger) {
    FlutterEventChannel(name: Self.eventChannelName, binaryMessenger: messenger)
      .setStreamHandler(self)
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError?
  {
    sink = events
    (lastState, lastOutgoing) = state()
    events(event())
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    return nil
  }

  func callObserver(_ callObserver: CXCallObserver, callChanged call: CXCall) {
    if !call.isOutgoing && !call.hasConnected && !call.hasEnded {
      ringing.insert(call.uuid)
    } else if ringing.remove(call.uuid) != nil && call.hasEnded && !call.hasConnected {
      missed = min(missed + 1, 255)
    }
    let (next, outgoing) = state()
    guard next != lastState || outgoing != lastOutgoing else { return }
    lastState = next
    lastOutgoing = outgoing
    sink?(event())
  }

  private func event() -> [String: Any] {
    ["type": "phone", "state": lastState, "outgoing": lastOutgoing]
  }

  /// Bringing the app back from the background counts as seeing the missed calls,
  /// like clearing them in the phone app does on Android. Not `didBecomeActive`:
  /// the incoming-call screen only makes the app inactive, and returning from it
  /// would clear the call it just missed.
  @objc private func seen() {
    missed = 0
  }

  /// The phone state, and whether every live call is one the phone placed.
  private func state() -> (String, Bool) {
    let live = observer.calls.filter { !$0.hasEnded }
    if live.contains(where: { $0.hasConnected || $0.isOutgoing }) {
      return ("offhook", live.allSatisfy { $0.isOutgoing })
    }
    return (live.isEmpty ? "idle" : "ringing", false)
  }
}

/// `saddle/now_playing` on iOS: the track in the system Music app, the same
/// `title` / `artist` / `playing` map Android sends from its media sessions. iOS
/// exposes no other app's now-playing info: `MPNowPlayingInfoCenter` only holds
/// this app's own, so Spotify, YouTube Music and other players are never seen.
/// Reading the Music app's queue needs media library access (the
/// `NSAppleMusicUsageDescription` prompt) but no entitlement, so it works when
/// sideloaded and under LiveContainer, whose host declares that purpose string.
/// The system posts no change while the app is suspended, so a short poll also
/// catches up whenever a Bluetooth event keeps the app running in the background.
final class NowPlayingMonitor: NSObject, FlutterStreamHandler {
  static let eventChannelName = "saddle/now_playing"
  private static let pollInterval: TimeInterval = 3

  private var sink: FlutterEventSink?
  private var player: MPMusicPlayerController?
  private var poll: Timer?
  private var last: NSDictionary?
  private var sent = false

  func register(with messenger: FlutterBinaryMessenger) {
    FlutterEventChannel(name: Self.eventChannelName, binaryMessenger: messenger)
      .setStreamHandler(self)
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError?
  {
    sink = events
    switch MPMediaLibrary.authorizationStatus() {
    case .authorized:
      begin()
    case .notDetermined:
      send(nil)
      MPMediaLibrary.requestAuthorization { [weak self] status in
        DispatchQueue.main.async {
          guard let self, self.sink != nil, status == .authorized else { return }
          self.begin()
        }
      }
    default:
      send(nil)
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    end()
    sink = nil
    return nil
  }

  private func begin() {
    guard player == nil else { return }
    let music = MPMusicPlayerController.systemMusicPlayer
    player = music
    music.beginGeneratingPlaybackNotifications()
    let center = NotificationCenter.default
    center.addObserver(
      self, selector: #selector(changed),
      name: .MPMusicPlayerControllerNowPlayingItemDidChange, object: music)
    center.addObserver(
      self, selector: #selector(changed),
      name: .MPMusicPlayerControllerPlaybackStateDidChange, object: music)
    center.addObserver(
      self, selector: #selector(changed),
      name: UIApplication.willEnterForegroundNotification, object: nil)
    poll = Timer.scheduledTimer(withTimeInterval: Self.pollInterval, repeats: true) {
      [weak self] _ in self?.changed()
    }
    changed()
  }

  private func end() {
    NotificationCenter.default.removeObserver(self)
    player?.endGeneratingPlaybackNotifications()
    player = nil
    poll?.invalidate()
    poll = nil
    last = nil
    sent = false
  }

  @objc private func changed() {
    guard let player else { return }
    guard let item = player.nowPlayingItem,
      let title = item.title?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty
    else {
      send(nil)
      return
    }
    let playing: Bool
    switch player.playbackState {
    case .playing, .seekingForward, .seekingBackward: playing = true
    default: playing = false
    }
    send([
      "title": title,
      "artist": item.artist ?? item.albumArtist ?? "",
      "playing": playing,
    ])
  }

  private func send(_ event: NSDictionary?) {
    guard !sent || event != last else { return }
    sent = true
    last = event
    sink?(event)
  }
}

final class LinkedVehicleDisplays: NSObject, CBCentralManagerDelegate {
  static let channelName = "saddle/bluetooth"
  private static let service = CBUUID(string: "5456534D-5647-5341-5342-454E544F5251")

  private var manager: CBCentralManager?
  private var waiting: [FlutterResult] = []

  func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "connectedDevices", let self else {
        result(FlutterMethodNotImplemented)
        return
      }
      self.connectedDevices(result: result)
    }
  }

  private func connectedDevices(result: @escaping FlutterResult) {
    guard CBCentralManager.authorization == .allowedAlways else {
      result([])
      return
    }
    guard let manager else {
      waiting.append(result)
      manager = CBCentralManager(
        delegate: self,
        queue: nil,
        options: [CBCentralManagerOptionShowPowerAlertKey: false]
      )
      return
    }
    switch manager.state {
    case .poweredOn:
      result(devices(from: manager))
    case .unknown, .resetting:
      waiting.append(result)
    default:
      result([])
    }
  }

  func centralManagerDidUpdateState(_ central: CBCentralManager) {
    guard central.state != .unknown, central.state != .resetting else { return }
    let found = central.state == .poweredOn ? devices(from: central) : []
    let pending = waiting
    waiting = []
    pending.forEach { $0(found) }
  }

  private func devices(from central: CBCentralManager) -> [[String: String]] {
    central.retrieveConnectedPeripherals(withServices: [Self.service]).map { peripheral in
      ["address": peripheral.identifier.uuidString, "name": peripheral.name ?? ""]
    }
  }
}

/// `saddle/vehicle_search` on iOS: keeps a pending connection to the paired vehicle.
///
/// CoreBluetooth never times out `connect(_:)`, so while background search is on the
/// system itself watches for the vehicle (at no cost to the app) and links the moment
/// it powers on, waking Saddle in the background via the `bluetooth-central` mode.
/// The central uses state preservation and restoration, so if iOS ends the app while it
/// waits, iOS relaunches it into the background when the vehicle connects; Dart then
/// starts and its own link attaches to the already-connected peripheral.
///
/// Needs no entitlement, so it works when sideloaded. iOS does not restore an app the
/// user force-quit from the app switcher, and under LiveContainer the host app's
/// background modes and relaunch apply; see docs/adr/0010-background-vehicle-search.md.
final class VehicleSearchCentral: NSObject, CBCentralManagerDelegate {
  static let channelName = "saddle/vehicle_search"
  private static let restoreIdentifier = "com.aayushpandey.saddle.vehicle-search"
  private static let notificationIdentifier = "saddle.vehicle-search"
  private static let configKey = "saddle.vehicleSearch"

  private var manager: CBCentralManager?
  private var peripheral: CBPeripheral?
  private var channel: FlutterMethodChannel?
  private var config: [String: Any] {
    get { UserDefaults.standard.dictionary(forKey: Self.configKey) ?? [:] }
    set { UserDefaults.standard.set(newValue, forKey: Self.configKey) }
  }

  func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(FlutterMethodNotImplemented)
        return
      }
      switch call.method {
      case "update":
        guard let arguments = call.arguments as? [String: Any] else {
          result(FlutterError(code: "invalid_arguments", message: "update needs a map", details: nil))
          return
        }
        self.config = arguments.filter { !($0.value is NSNull) }
        self.apply()
        result(true)
      case "takeStopRequest":
        result(false)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.channel = channel
  }

  /// Recreates the central at launch when iOS relaunched Saddle to restore it, or when
  /// search is on; never on a fresh install, where it would prompt for Bluetooth.
  func launch(options: [UIApplication.LaunchOptionsKey: Any]?) {
    let restored = (options?[.bluetoothCentrals] as? [String])?.contains(Self.restoreIdentifier) ?? false
    if restored || (wanted != nil && CBCentralManager.authorization == .allowedAlways) {
      ensureManager()
    }
  }

  private var wanted: UUID? {
    let config = self.config
    guard config["persistent"] as? Bool == true, config["active"] as? Bool == true,
      let address = config["address"] as? String
    else { return nil }
    return UUID(uuidString: address)
  }

  private func ensureManager() {
    guard manager == nil else { return }
    manager = CBCentralManager(
      delegate: self,
      queue: nil,
      options: [
        CBCentralManagerOptionShowPowerAlertKey: false,
        CBCentralManagerOptionRestoreIdentifierKey: Self.restoreIdentifier,
      ]
    )
  }

  private func apply() {
    guard let wanted else {
      release()
      return
    }
    guard CBCentralManager.authorization == .allowedAlways else { return }
    ensureManager()
    guard let manager, manager.state == .poweredOn else { return }
    if let current = peripheral, current.identifier != wanted {
      manager.cancelPeripheralConnection(current)
      peripheral = nil
    }
    if peripheral == nil {
      peripheral = manager.retrievePeripherals(withIdentifiers: [wanted]).first
    }
    guard let peripheral else { return }
    if peripheral.state == .disconnected {
      manager.connect(peripheral, options: nil)
    }
  }

  private func release() {
    if let manager, let peripheral, manager.state == .poweredOn {
      manager.cancelPeripheralConnection(peripheral)
    }
    peripheral = nil
    withdrawNotice()
  }

  func centralManager(_ central: CBCentralManager, willRestoreState dict: [String: Any]) {
    let restored = dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral] ?? []
    peripheral = restored.first { $0.identifier == wanted }
  }

  func centralManagerDidUpdateState(_ central: CBCentralManager) {
    if central.state == .poweredOn {
      apply()
    }
  }

  func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
    guard peripheral.identifier == wanted else { return }
    channel?.invokeMethod("nearby", arguments: nil)
    postNotice()
  }

  func centralManager(
    _ central: CBCentralManager,
    didDisconnectPeripheral peripheral: CBPeripheral,
    error: Error?
  ) {
    withdrawNotice()
    if peripheral.identifier == wanted {
      apply()
    }
  }

  func centralManager(
    _ central: CBCentralManager,
    didFailToConnect peripheral: CBPeripheral,
    error: Error?
  ) {
    if peripheral.identifier == wanted {
      apply()
    }
  }

  /// A plain local notification stands in for Android's ongoing one: iOS has no
  /// persistent status notification without Live Activities.
  private func postNotice() {
    guard UIApplication.shared.applicationState != .active,
      let title = config["connectedTitle"] as? String
    else { return }
    let content = UNMutableNotificationContent()
    content.title = title
    if let hint = config["hint"] as? String, !hint.isEmpty {
      content.body = hint
    }
    let request = UNNotificationRequest(
      identifier: Self.notificationIdentifier,
      content: content,
      trigger: nil
    )
    UNUserNotificationCenter.current().add(request) { _ in }
  }

  private func withdrawNotice() {
    let center = UNUserNotificationCenter.current()
    center.removeDeliveredNotifications(withIdentifiers: [Self.notificationIdentifier])
    center.removePendingNotificationRequests(withIdentifiers: [Self.notificationIdentifier])
  }
}

/// `saddle/notification_sharing`: asks iOS to share its notifications with the vehicle
/// over ANCS, so the cluster itself can read the caller's name. Saddle never sees the
/// notifications; it only requests the access and reports whether it is granted.
///
/// Dart sends the address while the vehicle is connected and nil otherwise. Connecting
/// a second central to a linked peripheral joins the existing link, and letting go of it
/// leaves other centrals connected. Needs no entitlement.
/// See docs/adr/0015-caller-names-over-ancs.md.
final class NotificationSharingCentral: NSObject, CBCentralManagerDelegate {
  static let channelName = "saddle/notification_sharing"

  private var manager: CBCentralManager?
  private var channel: FlutterMethodChannel?
  private var peripheral: CBPeripheral?
  private var wanted: UUID?

  func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "share", let self else {
        result(FlutterMethodNotImplemented)
        return
      }
      let address = (call.arguments as? [String: Any])?["address"] as? String
      self.wanted = address.flatMap { UUID(uuidString: $0) }
      self.apply()
      result(nil)
    }
    self.channel = channel
  }

  private func apply() {
    if let current = peripheral, current.identifier != wanted {
      if let manager, manager.state == .poweredOn {
        manager.cancelPeripheralConnection(current)
      }
      peripheral = nil
    }
    guard let wanted, peripheral == nil, CBCentralManager.authorization == .allowedAlways else {
      return
    }
    guard let manager else {
      manager = CBCentralManager(
        delegate: self,
        queue: nil,
        options: [CBCentralManagerOptionShowPowerAlertKey: false]
      )
      return
    }
    guard manager.state == .poweredOn,
      let found = manager.retrievePeripherals(withIdentifiers: [wanted]).first
    else { return }
    peripheral = found
    manager.connect(found, options: [CBConnectPeripheralOptionRequiresANCS: true])
  }

  private func report(_ peripheral: CBPeripheral, authorized: Bool) {
    guard peripheral.identifier == wanted else { return }
    channel?.invokeMethod("authorized", arguments: authorized)
  }

  func centralManagerDidUpdateState(_ central: CBCentralManager) {
    if central.state == .poweredOn {
      apply()
    } else {
      peripheral = nil
    }
  }

  func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
    report(peripheral, authorized: peripheral.ancsAuthorized)
  }

  func centralManager(
    _ central: CBCentralManager,
    didUpdateANCSAuthorizationFor peripheral: CBPeripheral
  ) {
    report(peripheral, authorized: peripheral.ancsAuthorized)
  }

  func centralManager(
    _ central: CBCentralManager,
    didDisconnectPeripheral peripheral: CBPeripheral,
    error: Error?
  ) {
    ended(peripheral)
  }

  func centralManager(
    _ central: CBCentralManager,
    didFailToConnect peripheral: CBPeripheral,
    error: Error?
  ) {
    ended(peripheral)
  }

  private func ended(_ peripheral: CBPeripheral) {
    report(peripheral, authorized: false)
    if self.peripheral === peripheral {
      self.peripheral = nil
    }
  }
}
