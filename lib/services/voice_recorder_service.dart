import 'package:flutter/services.dart';

class RecordedVoiceResult {
  final String path;
  final String name;
  final int sizeBytes;
  final int durationMs;
  final bool noiseSuppressed;
  final bool hardwareNoiseSuppressor;

  const RecordedVoiceResult({
    required this.path,
    required this.name,
    required this.sizeBytes,
    required this.durationMs,
    this.noiseSuppressed = true,
    this.hardwareNoiseSuppressor = false,
  });

  factory RecordedVoiceResult.fromMap(Map<Object?, Object?> map) {
    return RecordedVoiceResult(
      path: (map['path'] ?? '').toString(),
      name: (map['name'] ?? 'voice_note.m4a').toString(),
      sizeBytes: (map['size'] as num?)?.toInt() ?? 0,
      durationMs: (map['durationMs'] as num?)?.toInt() ?? 0,
      noiseSuppressed: map['noiseSuppressed'] != false,
      hardwareNoiseSuppressor: map['hardwareNoiseSuppressor'] == true,
    );
  }
}

class VoicePlaybackState {
  final bool isPlaying;
  final int positionMs;
  final int durationMs;
  final String? path;

  const VoicePlaybackState({
    required this.isPlaying,
    required this.positionMs,
    required this.durationMs,
    this.path,
  });

  factory VoicePlaybackState.fromMap(Map<Object?, Object?> map) {
    return VoicePlaybackState(
      isPlaying: map['isPlaying'] == true,
      positionMs: (map['positionMs'] as num?)?.toInt() ?? 0,
      durationMs: (map['durationMs'] as num?)?.toInt() ?? 0,
      path: map['path']?.toString(),
    );
  }
}

abstract class VoiceRecorderService {
  Future<bool> startRecording({String fileNamePrefix = 'site_voice'});
  Future<RecordedVoiceResult?> stopRecording();
  Future<void> cancelRecording();
  Future<double> getAmplitude();
  Future<VoicePlaybackState> playAudio(String path);
  Future<void> pauseAudio();
  Future<void> resumeAudio();
  Future<void> seekAudio(int positionMs);
  Future<void> stopAudio();
  Future<VoicePlaybackState> getPlaybackState();
}

class MethodChannelVoiceRecorderService implements VoiceRecorderService {
  static const MethodChannel _channel = MethodChannel(
    'com.example.employee/voice_recorder',
  );

  @override
  Future<bool> startRecording({String fileNamePrefix = 'site_voice'}) async {
    final res = await _channel.invokeMapMethod<String, dynamic>(
      'startRecording',
      {'fileNamePrefix': fileNamePrefix},
    );
    return res?['started'] == true;
  }

  @override
  Future<RecordedVoiceResult?> stopRecording() async {
    final res = await _channel.invokeMapMethod<String, dynamic>('stopRecording');
    if (res == null || res['path'] == null) return null;
    return RecordedVoiceResult.fromMap(res);
  }

  @override
  Future<void> cancelRecording() async {
    await _channel.invokeMethod<void>('cancelRecording');
  }

  @override
  Future<double> getAmplitude() async {
    final amp = await _channel.invokeMethod<num>('getAmplitude');
    return (amp?.toDouble() ?? 0.0).clamp(0.0, 1.0);
  }

  @override
  Future<VoicePlaybackState> playAudio(String path) async {
    final res = await _channel.invokeMapMethod<String, dynamic>(
      'playAudio',
      {'path': path},
    );
    return res == null
        ? const VoicePlaybackState(isPlaying: false, positionMs: 0, durationMs: 0)
        : VoicePlaybackState.fromMap(res);
  }

  @override
  Future<void> pauseAudio() async {
    await _channel.invokeMethod<void>('pauseAudio');
  }

  @override
  Future<void> resumeAudio() async {
    await _channel.invokeMethod<void>('resumeAudio');
  }

  @override
  Future<void> seekAudio(int positionMs) async {
    await _channel.invokeMethod<void>('seekAudio', {'positionMs': positionMs});
  }

  @override
  Future<void> stopAudio() async {
    await _channel.invokeMethod<void>('stopAudio');
  }

  @override
  Future<VoicePlaybackState> getPlaybackState() async {
    final res = await _channel.invokeMapMethod<String, dynamic>('getPlaybackState');
    return res == null
        ? const VoicePlaybackState(isPlaying: false, positionMs: 0, durationMs: 0)
        : VoicePlaybackState.fromMap(res);
  }
}
