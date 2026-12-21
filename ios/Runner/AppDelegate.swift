import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var audioRecorder: AVAudioRecorder?
  private var audioPlayer: AVAudioPlayer?
  private var recordingUrl: URL?
  private var recordingStartTime: Date?
  private var currentPlayingPath: String?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let controller = window?.rootViewController as? FlutterViewController {
      setupVoiceChannel(messenger: controller.binaryMessenger)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    setupVoiceChannel(messenger: engineBridge.applicationRegistrar.messenger())
  }

  private func setupVoiceChannel(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "com.example.employee/voice_recorder",
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      switch call.method {
      case "startRecording":
        let args = call.arguments as? [String: Any]
        let prefix = args?["fileNamePrefix"] as? String ?? "voice_note"
        self.startRecording(prefix: prefix, result: result)
      case "stopRecording":
        self.stopRecording(result: result)
      case "cancelRecording":
        self.cancelRecording()
        result(true)
      case "getAmplitude":
        self.audioRecorder?.updateMeters()
        let power = self.audioRecorder?.averagePower(forChannel: 0) ?? -60.0
        let normalized = max(0.0, min(1.0, Double((power + 55.0) / 55.0)))
        result(normalized)
      case "playAudio":
        guard let args = call.arguments as? [String: Any],
              let path = args["path"] as? String else {
          result(FlutterError(code: "INVALID_PATH", message: "Audio path is required", details: nil))
          return
        }
        self.playAudio(path: path, result: result)
      case "pauseAudio":
        self.audioPlayer?.pause()
        result(true)
      case "resumeAudio":
        self.audioPlayer?.play()
        result(true)
      case "seekAudio":
        let args = call.arguments as? [String: Any]
        let ms = args?["positionMs"] as? Int ?? 0
        self.audioPlayer?.currentTime = TimeInterval(ms) / 1000.0
        result(true)
      case "stopAudio":
        self.audioPlayer?.stop()
        self.audioPlayer = nil
        self.currentPlayingPath = nil
        result(true)
      case "getPlaybackState":
        let isPlaying = self.audioPlayer?.isPlaying ?? false
        let posMs = Int((self.audioPlayer?.currentTime ?? 0) * 1000)
        let durMs = Int((self.audioPlayer?.duration ?? 0) * 1000)
        result([
          "isPlaying": isPlaying,
          "positionMs": posMs,
          "durationMs": durMs,
          "path": self.currentPlayingPath as Any
        ])
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func startRecording(prefix: String, result: @escaping FlutterResult) {
    let session = AVAudioSession.sharedInstance()
    session.requestRecordPermission { [weak self] granted in
      DispatchQueue.main.async {
        guard let self = self else { return }
        if !granted {
          result(FlutterError(code: "PERMISSION_DENIED", message: "Microphone permission is required", details: nil))
          return
        }
        do {
          try session.setCategory(.playAndRecord, mode: .voiceChat, options: [.defaultToSpeaker, .allowBluetooth])
          try session.setActive(true)
          let fileName = "\(Int(Date().timeIntervalSince1970 * 1000))_\(prefix).m4a"
          let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
          let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 16000,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
          ]
          let recorder = try AVAudioRecorder(url: url, settings: settings)
          recorder.isMeteringEnabled = true
          recorder.record()
          self.audioRecorder = recorder
          self.recordingUrl = url
          self.recordingStartTime = Date()
          result(["started": true, "hardwareNoiseSuppressor": true])
        } catch {
          result(FlutterError(code: "RECORD_ERROR", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  private func stopRecording(result: FlutterResult) {
    guard let recorder = audioRecorder, let url = recordingUrl else {
      result(nil)
      return
    }
    let durationMs = max(500, Int(Date().timeIntervalSince(recordingStartTime ?? Date()) * 1000))
    recorder.stop()
    audioRecorder = nil
    recordingUrl = nil
    let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
    let size = (attrs?[.size] as? NSNumber)?.int64Value ?? 0
    result([
      "path": url.path,
      "name": url.lastPathComponent,
      "size": size,
      "durationMs": durationMs,
      "noiseSuppressed": true,
      "hardwareNoiseSuppressor": true
    ])
  }

  private func cancelRecording() {
    audioRecorder?.stop()
    audioRecorder = nil
    if let url = recordingUrl {
      try? FileManager.default.removeItem(at: url)
    }
    recordingUrl = nil
  }

  private func playAudio(path: String, result: FlutterResult) {
    do {
      audioPlayer?.stop()
      let player = try AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
      player.prepareToPlay()
      player.play()
      audioPlayer = player
      currentPlayingPath = path
      result([
        "isPlaying": true,
        "durationMs": Int(player.duration * 1000),
        "positionMs": 0,
        "path": path
      ])
    } catch {
      result(FlutterError(code: "PLAY_ERROR", message: error.localizedDescription, details: nil))
    }
  }
}
