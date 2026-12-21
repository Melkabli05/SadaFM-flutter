import AVFAudio
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var voiceNoteAudio: VoiceNoteAudio?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    installNativeTabs(on: engineBridge)
    voiceNoteAudio = VoiceNoteAudio(messenger: engineBridge.applicationRegistrar.messenger())
    let audioOutput = FlutterMethodChannel(name: "sadafm/room_audio_output",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    audioOutput.setMethodCallHandler { call, result in
      guard call.method == "routes" else { result(FlutterMethodNotImplemented); return }
      // Reading the current route does not change the LiveKit audio session.
      guard let port = AVAudioSession.sharedInstance().currentRoute.outputs.first else {
        result(nil)
        return
      }
      let kind: String
      switch port.portType {
      case .builtInSpeaker: kind = "speaker"
      case .builtInReceiver: kind = "earpiece"
      case .headphones, .headsetMic, .usbAudio: kind = "headphones"
      case .bluetoothA2DP, .bluetoothLE, .bluetoothHFP: kind = "bluetooth"
      default: kind = "other"
      }
      var current = ["kind": kind]
      if kind != "speaker" && kind != "earpiece" { current["name"] = port.portName }
      result(["current": current])
    }
    let resources = FlutterMethodChannel(name: "sadafm/public_resources",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    resources.setMethodCallHandler { call, result in
      guard call.method == "open" else { result(FlutterMethodNotImplemented); return }
      let path: String
      switch call.arguments as? String {
      case "privacy": path = "/privacy"
      case "about": path = "/about"
      default: result(false); return
      }
      guard let url = URL(string: "https://sadafm.com" + path) else { result(false); return }
      UIApplication.shared.open(url) { opened in result(opened) }
    }
    let sharing = FlutterMethodChannel(name: "sadafm/profile_sharing",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    sharing.setMethodCallHandler { call, result in
      guard call.method == "share" else { result(FlutterMethodNotImplemented); return }
      guard let args = call.arguments as? [String: Any],
            let id = args["profileId"] as? String,
            id.range(of: "\\A[A-Za-z0-9_-]{1,128}\\z", options: .regularExpression) != nil,
            let url = URL(string: "https://sadafm.com/people/" + id),
            let presenter = UIApplication.shared.connectedScenes
              .compactMap({ $0 as? UIWindowScene })
              .filter({ $0.activationState == .foregroundActive })
              .flatMap({ $0.windows })
              .first(where: { $0.isKeyWindow })?.rootViewController,
            presenter.presentedViewController == nil,
            let view = presenter.viewIfLoaded, view.window != nil,
            !view.bounds.isEmpty else { result(false); return }
      let activity = UIActivityViewController(activityItems: [url], applicationActivities: nil)
      if let popover = activity.popoverPresentationController {
        let x = (args["anchorX"] as? NSNumber)?.doubleValue ?? .nan
        let y = (args["anchorY"] as? NSNumber)?.doubleValue ?? .nan
        let point = CGPoint(x: x, y: y)
        let bounds = view.bounds
        let center = x.isFinite && y.isFinite && bounds.insetBy(dx: 1, dy: 1).contains(point)
          ? point : CGPoint(x: bounds.midX, y: bounds.midY)
        popover.sourceView = view
        popover.sourceRect = CGRect(x: center.x, y: center.y, width: 1, height: 1)
      }
      presenter.present(activity, animated: true) { result(true) }
    }
    let push = FlutterMethodChannel(name: "sadafm/push_consent",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    push.setMethodCallHandler { call, result in
      let key = "sadafm.pushConsent"
      switch call.method {
      case "read":
        result(UserDefaults.standard.dictionary(forKey: key))
      case "write":
        if let data = call.arguments as? [String: String] {
          UserDefaults.standard.set(data, forKey: key)
        } else {
          UserDefaults.standard.removeObject(forKey: key)
        }
        result(nil)
      case "register":
        UIApplication.shared.registerForRemoteNotifications()
        result(nil)
      case "clearNotifications":
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    let quizzes = FlutterMethodChannel(name: "sadafm/quiz_rotation",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    quizzes.setMethodCallHandler { call, result in
      guard call.method == "read" || call.method == "write" else {
        result(FlutterMethodNotImplemented); return
      }
      let args = call.arguments as? [String: Any]
      let value = call.method == "read" ? call.arguments as? String : args?["key"] as? String
      guard let key = value, !key.isEmpty, key.count <= 1024 else {
        result(FlutterError(code: "invalid_key", message: nil, details: nil)); return
      }
      let storageKey = "sadafm.quizRotation." + key
      if call.method == "read" {
        result(UserDefaults.standard.dictionary(forKey: storageKey) ?? [:])
      } else {
        guard let used = args?["used"] as? [String], let last = args?["last"] as? [String],
              used.count <= 100, last.count <= 20 else {
          result(FlutterError(code: "invalid_history", message: nil, details: nil)); return
        }
        UserDefaults.standard.set(["used": used, "last": last], forKey: storageKey)
        result(nil)
      }
    }
    let pins = FlutterMethodChannel(name: "sadafm/dm_pins",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    pins.setMethodCallHandler { call, result in
      let defaults = UserDefaults.standard
      switch call.method {
      case "read":
        guard let account = call.arguments as? String, !account.isEmpty else {
          result(FlutterError(code: "invalid_account", message: nil, details: nil)); return
        }
        result(defaults.stringArray(forKey: "sadafm.dmPins." + account) ?? [])
      case "set":
        guard let args = call.arguments as? [String: Any],
              let account = args["account"] as? String, !account.isEmpty,
              let conversation = args["conversation"] as? String, !conversation.isEmpty,
              let pinned = args["pinned"] as? Bool else {
          result(FlutterError(code: "invalid_pin", message: nil, details: nil)); return
        }
        let key = "sadafm.dmPins." + account
        var next = Set(defaults.stringArray(forKey: key) ?? [])
        if pinned { next.insert(conversation) } else { next.remove(conversation) }
        defaults.set(Array(next), forKey: key)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    let channel = FlutterMethodChannel(
      name: "sadafm/device_timezone",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      if call.method == "currentIanaTimezone" {
        result(TimeZone.current.identifier)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

/// Foreground-only DM audio. Capture and playback never use the room session.
private final class VoiceNoteAudio: NSObject, AVAudioPlayerDelegate {
  private let channel: FlutterMethodChannel
  private let maxBytes = 5 * 1024 * 1024
  private var recorder: AVAudioRecorder?
  private var recordingURL: URL?
  private var player: AVAudioPlayer?
  private var playbackResult: FlutterResult?
  private var previousSession: (AVAudioSession.Category, AVAudioSession.Mode, AVAudioSession.CategoryOptions)?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "sadafm/voice_notes", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { result(FlutterMethodNotImplemented); return }
      do {
        switch call.method {
        case "requestMicrophonePermission":
          AVAudioSession.sharedInstance().requestRecordPermission { granted in
            DispatchQueue.main.async { result(granted) }
          }
        case "startRecording":
          try self.startRecording()
          result(nil)
        case "stopRecording":
          result(try self.stopRecording())
        case "cancelRecording":
          self.cancelRecording()
          result(nil)
        case "play":
          guard let data = call.arguments as? FlutterStandardTypedData else {
            throw AudioError.unavailable
          }
          try self.play(data.data, result: result)
        case "releaseForRoom":
          self.cancelAll()
          try self.restoreSessionForRoom()
          result(nil)
        case "stopPlayback":
          self.finishPlayback()
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      } catch {
        self.cancelRecording()
        result(FlutterError(code: "audio_unavailable", message: nil, details: nil))
      }
    }
    if let files = try? FileManager.default.contentsOfDirectory(at: FileManager.default.temporaryDirectory,
        includingPropertiesForKeys: nil) {
      for file in files where file.lastPathComponent.hasPrefix("dm-recording-") {
        try? FileManager.default.removeItem(at: file)
      }
    }
    NotificationCenter.default.addObserver(
      self, selector: #selector(applicationInactive),
      name: UIApplication.willResignActiveNotification, object: nil)
    NotificationCenter.default.addObserver(
      self, selector: #selector(interruption),
      name: AVAudioSession.interruptionNotification, object: nil)
  }

  deinit {
    NotificationCenter.default.removeObserver(self)
    channel.setMethodCallHandler(nil)
    cancelAll()
  }

  private enum AudioError: Error { case unavailable }

  private func activate(_ category: AVAudioSession.Category) throws {
    let session = AVAudioSession.sharedInstance()
    try restoreSessionForRoom()
    previousSession = (session.category, session.mode, session.categoryOptions)
    do {
      try session.setCategory(category, mode: .default)
      try session.setActive(true)
    } catch {
      restoreSession()
      throw error
    }
  }

  private func restoreSession() {
    try? restoreSessionForRoom()
  }

  private func restoreSessionForRoom() throws {
    guard let previous = previousSession else { return }
    let session = AVAudioSession.sharedInstance()
    try session.setActive(false, options: .notifyOthersOnDeactivation)
    try session.setCategory(previous.0, mode: previous.1, options: previous.2)
    // Keep the snapshot on failure so the room handoff can retry, or fail closed.
    previousSession = nil
  }

  private func startRecording() throws {
    guard recorder == nil, player == nil,
          AVAudioSession.sharedInstance().recordPermission == .granted else {
      throw AudioError.unavailable
    }
    try activate(.record)
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("dm-recording-\(UUID().uuidString).m4a")
    recordingURL = url
    let settings: [String: Any] = [
      AVFormatIDKey: kAudioFormatMPEG4AAC,
      AVSampleRateKey: 44100,
      AVNumberOfChannelsKey: 1,
      AVEncoderBitRateKey: 64000
    ]
    let next = try AVAudioRecorder(url: url, settings: settings)
    recorder = next
    guard next.record(forDuration: 120) else { throw AudioError.unavailable }
  }

  private func stopRecording() throws -> [String: Any] {
    guard let current = recorder, let url = recordingURL else { throw AudioError.unavailable }
    recorder = nil
    recordingURL = nil
    defer {
      try? FileManager.default.removeItem(at: url)
      restoreSession()
    }
    current.stop()
    let size = try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? NSNumber
    guard let size, size.intValue > 0, size.intValue <= maxBytes else { throw AudioError.unavailable }
    let duration = Int((try AVAudioPlayer(contentsOf: url).duration * 1000).rounded())
    guard duration > 0, duration <= 120000 else { throw AudioError.unavailable }
    return ["bytes": FlutterStandardTypedData(bytes: try Data(contentsOf: url)), "durationMs": duration]
  }

  private func cancelRecording() {
    recorder?.stop()
    recorder = nil
    if let url = recordingURL {
      try? FileManager.default.removeItem(at: url)
      recordingURL = nil
      restoreSession()
    }
  }

  private func play(_ data: Data, result: @escaping FlutterResult) throws {
    guard recorder == nil, !data.isEmpty, data.count <= maxBytes else {
      throw AudioError.unavailable
    }
    finishPlayback()
    playbackResult = result
    do {
      try activate(.playback)
      let next = try AVAudioPlayer(data: data)
      player = next
      next.delegate = self
      guard next.play() else { throw AudioError.unavailable }
    } catch {
      finishPlayback(error: true)
    }
  }

  private func finishPlayback(error: Bool = false) {
    player?.stop()
    player = nil
    if let result = playbackResult {
      playbackResult = nil
      restoreSession()
      result(error ? FlutterError(code: "playback_unavailable", message: nil, details: nil) : nil)
    }
  }

  func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    if self.player === player { finishPlayback(error: !flag) }
  }

  func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
    if self.player === player { finishPlayback(error: true) }
  }

  @objc private func applicationInactive(_ note: Notification) { cancelAll() }

  private func cancelAll() {
    cancelRecording()
    finishPlayback()
  }

  @objc private func interruption(_ note: Notification) {
    if note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.began.rawValue {
      // AVAudioSession posts from system threads as well as the main thread.
      // Serialize state changes with the Flutter method-channel handler.
      DispatchQueue.main.async { [weak self] in self?.cancelAll() }
    }
  }
}

private func installNativeTabs(on engineBridge: FlutterImplicitEngineBridge) {
  let availability = FlutterMethodChannel(
    name: "sadafm/native_tabs",
    binaryMessenger: engineBridge.applicationRegistrar.messenger()
  )
  var available = false
  if #available(iOS 26.0, *),
     Bundle.main.object(forInfoDictionaryKey: "UIDesignRequiresCompatibility") as? Bool != true,
     let sdk = Bundle.main.object(forInfoDictionaryKey: "DTSDKName") as? String,
     let sdkMajor = Int(sdk.drop(while: { !$0.isNumber }).prefix(while: { $0.isNumber })),
     sdkMajor >= 26,
     let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SadaNativeTabs") {
    registrar.register(
      NativeTabBarFactory(messenger: registrar.messenger()),
      withId: "sadafm/native_tabs/bar"
    )
    available = true
  }
  let canShowNativeTabs = available
  availability.setMethodCallHandler { call, result in
    if call.method == "isAvailable" {
      result(canShowNativeTabs)
    } else {
      result(FlutterMethodNotImplemented)
    }
  }
}

private final class NativeTabBarFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    NativeTabBar(frame: frame, viewId: viewId, arguments: args, messenger: messenger)
  }
}

/// UIKit owns the control and its rendering; Flutter owns tab selection and routes.
private final class NativeTabBar: NSObject, FlutterPlatformView, UITabBarDelegate {
  private struct Item: Equatable {
    let id: String
    let label: String
    let icon: String
    let selectedIcon: String
    let badge: String?

    init?(_ raw: [String: Any]) {
      guard let id = raw["id"] as? String, !id.isEmpty,
            let label = raw["label"] as? String, !label.isEmpty,
            let icon = raw["icon"] as? String,
            let selectedIcon = raw["selectedIcon"] as? String else { return nil }
      self.id = id
      self.label = label
      self.icon = icon
      self.selectedIcon = selectedIcon
      self.badge = raw["badge"] as? String
    }
  }

  private let bar: UITabBar
  private let channel: FlutterMethodChannel
  private var model: [Item] = []
  private var committedId: String?
  private var reportedId: String?

  init(frame: CGRect, viewId: Int64, arguments: Any?, messenger: FlutterBinaryMessenger) {
    bar = UITabBar(frame: frame)
    channel = FlutterMethodChannel(name: "sadafm/native_tabs/bar/\(viewId)", binaryMessenger: messenger)
    super.init()
    bar.delegate = self
    _ = apply(arguments)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update" else { result(FlutterMethodNotImplemented); return }
      guard let self, self.apply(call.arguments) else {
        result(FlutterError(code: "invalid_tabs", message: "Invalid tab state.", details: nil))
        return
      }
      result(nil)
    }
  }

  deinit {
    channel.setMethodCallHandler(nil)
  }

  func view() -> UIView { bar }

  private func apply(_ arguments: Any?) -> Bool {
    guard let state = arguments as? [String: Any],
          let values = state["items"] as? [[String: Any]],
          (1...5).contains(values.count),
          let selectedId = state["selectedId"] as? String else { return false }
    let next = values.compactMap { Item($0) }
    guard next.count == values.count,
          Set(next.map(\.id)).count == next.count,
          let selectedIndex = next.firstIndex(where: { $0.id == selectedId }) else { return false }

    bar.semanticContentAttribute = (state["rtl"] as? Bool).map {
      $0 ? .forceRightToLeft : .forceLeftToRight
    } ?? .unspecified
    bar.overrideUserInterfaceStyle = (state["dark"] as? Bool).map {
      $0 ? .dark : .light
    } ?? .unspecified

    if next.map(\.id) != model.map(\.id) {
      let items = next.enumerated().map { index, item in
        let tab = UITabBarItem(title: item.label, image: UIImage(systemName: item.icon), tag: index)
        tab.selectedImage = UIImage(systemName: item.selectedIcon) ?? tab.image
        tab.badgeValue = item.badge
        tab.accessibilityIdentifier = "sada-nav-\(item.id)"
        return tab
      }
      bar.setItems(items, animated: false)
    } else if let items = bar.items {
      for (index, item) in next.enumerated() where item != model[index] {
        let tab = items[index]
        if item.label != model[index].label { tab.title = item.label }
        if item.icon != model[index].icon { tab.image = UIImage(systemName: item.icon) }
        if item.selectedIcon != model[index].selectedIcon || item.icon != model[index].icon {
          tab.selectedImage = UIImage(systemName: item.selectedIcon) ?? tab.image
        }
        if item.badge != model[index].badge { tab.badgeValue = item.badge }
      }
    }
    model = next
    committedId = selectedId
    reportedId = nil
    if let items = bar.items, bar.selectedItem !== items[selectedIndex] {
      bar.selectedItem = items[selectedIndex]
    }
    return true
  }

  func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
    guard model.indices.contains(item.tag) else { return }
    let id = model[item.tag].id
    guard id != committedId, id != reportedId else { return }
    reportedId = id
    channel.invokeMethod("select", arguments: id)
  }
}
