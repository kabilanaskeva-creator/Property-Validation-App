import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../services/voice_recorder_service.dart';

class VoiceNoteAttachment {
  final String id;
  final String title;
  final String fileName;
  final String? filePath;
  final String sizeLabel;
  final int durationMs;
  final String recordedAt;
  final bool noiseSuppressed;

  const VoiceNoteAttachment({
    required this.id,
    required this.title,
    required this.fileName,
    required this.filePath,
    required this.sizeLabel,
    required this.durationMs,
    required this.recordedAt,
    this.noiseSuppressed = true,
  });
}

/// WhatsApp-style single-tap mic voice recording & audio upload field
/// with live waveform metering, noise suppression badge, and inline playback.
class WhatsAppVoiceRecorderField extends StatefulWidget {
  final List<VoiceNoteAttachment> voiceNotes;
  final bool isLocked;
  final bool isDark;
  final VoiceRecorderService? recorderService;
  final ValueChanged<VoiceNoteAttachment> onVoiceRecorded;
  final ValueChanged<String> onDeleteVoiceNote;
  final VoidCallback? onPickExistingAudio;

  const WhatsAppVoiceRecorderField({
    super.key,
    required this.voiceNotes,
    required this.isLocked,
    required this.isDark,
    required this.onVoiceRecorded,
    required this.onDeleteVoiceNote,
    this.onPickExistingAudio,
    this.recorderService,
  });

  @override
  State<WhatsAppVoiceRecorderField> createState() =>
      _WhatsAppVoiceRecorderFieldState();
}

class _WhatsAppVoiceRecorderFieldState
    extends State<WhatsAppVoiceRecorderField> {
  static const int _waveformCount = 20;

  late final VoiceRecorderService _recorder;
  final List<double> _liveWaveBars = List<double>.filled(
    _waveformCount,
    0.16,
    growable: true,
  );

  bool _isRecording = false;
  bool _isStartingOrStopping = false;
  int _elapsedMs = 0;
  Timer? _recordingTimer;

  // Playback state
  String? _playingId;
  bool _isPlaying = false;
  int _playPositionMs = 0;
  int _playDurationMs = 0;
  Timer? _playbackTimer;

  @override
  void initState() {
    super.initState();
    _recorder = widget.recorderService ?? MethodChannelVoiceRecorderService();
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _playbackTimer?.cancel();
    if (_isRecording) {
      unawaited(_recorder.cancelRecording().catchError((_) {}));
    }
    if (_isPlaying || _playingId != null) {
      unawaited(_recorder.stopAudio().catchError((_) {}));
    }
    super.dispose();
  }

  String _formatDuration(int ms) {
    final totalSeconds = (ms / 1000).floor().clamp(0, 3599);
    final mins = totalSeconds ~/ 60;
    final secs = totalSeconds % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _currentClockTime() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  void _showFeedback(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : const Color(0xFF1E40AF),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _startRecording() async {
    if (widget.isLocked || _isRecording || _isStartingOrStopping) return;

    // Stop any active playback before capturing mic
    if (_isPlaying || _playingId != null) {
      await _stopPlayback();
    }

    setState(() => _isStartingOrStopping = true);
    try {
      final started = await _recorder.startRecording(
        fileNamePrefix: 'site_voice',
      );
      if (!mounted) return;
      if (!started) {
        setState(() => _isStartingOrStopping = false);
        _showFeedback('Could not start microphone recording', isError: true);
        return;
      }

      setState(() {
        _isStartingOrStopping = false;
        _isRecording = true;
        _elapsedMs = 0;
        for (int i = 0; i < _liveWaveBars.length; i++) {
          _liveWaveBars[i] = 0.18;
        }
      });

      _recordingTimer?.cancel();
      _recordingTimer = Timer.periodic(const Duration(milliseconds: 120), (
        timer,
      ) async {
        if (!mounted || !_isRecording) {
          timer.cancel();
          return;
        }
        double amp = 0.25;
        try {
          amp = await _recorder.getAmplitude();
        } catch (_) {}
        if (!mounted || !_isRecording) return;
        setState(() {
          _elapsedMs += 120;
          _liveWaveBars.removeAt(0);
          final shaped = (0.15 + amp * 0.85).clamp(0.15, 1.0);
          _liveWaveBars.add(shaped);
        });
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _isStartingOrStopping = false;
        _isRecording = false;
      });
      _showFeedback(
        e.message ?? 'Microphone permission or recording error',
        isError: true,
      );
    } on MissingPluginException {
      if (!mounted) return;
      setState(() {
        _isStartingOrStopping = false;
        _isRecording = false;
      });
      _showFeedback(
        'Voice recording is supported on Android & iOS devices',
        isError: true,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isStartingOrStopping = false;
        _isRecording = false;
      });
      _showFeedback('Unable to start recording: $e', isError: true);
    }
  }

  Future<void> _stopAndSaveRecording() async {
    if (!_isRecording || _isStartingOrStopping) return;

    _recordingTimer?.cancel();
    _recordingTimer = null;

    setState(() => _isStartingOrStopping = true);
    try {
      final result = await _recorder.stopRecording();
      if (!mounted) return;
      setState(() {
        _isRecording = false;
        _isStartingOrStopping = false;
      });

      if (result == null || result.path.isEmpty) {
        _showFeedback('Recording was too short or empty', isError: true);
        return;
      }

      final durationMs = result.durationMs > 0 ? result.durationMs : _elapsedMs;
      final noteNumber = widget.voiceNotes.length + 1;
      final note = VoiceNoteAttachment(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: 'Voice Recording $noteNumber',
        fileName: result.name,
        filePath: result.path,
        sizeLabel: _formatBytes(result.sizeBytes),
        durationMs: durationMs,
        recordedAt: _currentClockTime(),
        noiseSuppressed: result.noiseSuppressed,
      );

      widget.onVoiceRecorded(note);
      _showFeedback(
        '🎙️ Saved clear voice note (${_formatDuration(durationMs)})',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isRecording = false;
        _isStartingOrStopping = false;
      });
      _showFeedback('Error saving recording: $e', isError: true);
    }
  }

  Future<void> _cancelRecording() async {
    if (!_isRecording) return;
    _recordingTimer?.cancel();
    _recordingTimer = null;
    try {
      await _recorder.cancelRecording();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _elapsedMs = 0;
    });
  }

  Future<void> _togglePlay(VoiceNoteAttachment note) async {
    if (note.filePath == null || note.filePath!.isEmpty) {
      _showFeedback('Audio file is not stored on this device');
      return;
    }

    try {
      if (_playingId == note.id && _isPlaying) {
        await _recorder.pauseAudio();
        _playbackTimer?.cancel();
        if (mounted) setState(() => _isPlaying = false);
        return;
      }

      if (_playingId == note.id && !_isPlaying && _playPositionMs > 0) {
        await _recorder.resumeAudio();
        if (mounted) setState(() => _isPlaying = true);
        _startPlaybackPoll();
        return;
      }

      final state = await _recorder.playAudio(note.filePath!);
      if (!mounted) return;
      setState(() {
        _playingId = note.id;
        _isPlaying = state.isPlaying;
        _playDurationMs = state.durationMs > 0
            ? state.durationMs
            : note.durationMs;
        _playPositionMs = state.positionMs;
      });
      _startPlaybackPoll();
    } catch (e) {
      _showFeedback('Unable to play audio: $e', isError: true);
    }
  }

  void _startPlaybackPoll() {
    _playbackTimer?.cancel();
    _playbackTimer = Timer.periodic(const Duration(milliseconds: 200), (
      timer,
    ) async {
      if (!mounted || !_isPlaying) {
        timer.cancel();
        return;
      }
      try {
        final state = await _recorder.getPlaybackState();
        if (!mounted) return;
        if (!state.isPlaying) {
          timer.cancel();
          setState(() {
            _isPlaying = false;
            _playPositionMs = 0;
          });
        } else {
          setState(() {
            _playPositionMs = state.positionMs;
            if (state.durationMs > 0) {
              _playDurationMs = state.durationMs;
            }
          });
        }
      } catch (_) {
        timer.cancel();
      }
    });
  }

  Future<void> _stopPlayback() async {
    _playbackTimer?.cancel();
    _playbackTimer = null;
    try {
      await _recorder.stopAudio();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _playingId = null;
      _isPlaying = false;
      _playPositionMs = 0;
      _playDurationMs = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final cardBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final borderColor = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFCBD5E1);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: _isRecording
              ? const Color(0xFF16A34A)
              : (widget.isLocked ? borderColor : const Color(0xFF93C5FD)),
          width: _isRecording ? 1.5 : 1.1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Field Title + Noise Suppression Badge
          Row(
            children: [
              Icon(
                Icons.mic_rounded,
                size: 16.sp,
                color: _isRecording
                    ? const Color(0xFF16A34A)
                    : const Color(0xFF1E40AF),
              ),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  'Voice Recording (Someone Talk / Site Note)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF1E293B),
                  ),
                ),
              ),
              SizedBox(width: 6.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.5.h),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF064E3B).withValues(alpha: 0.45)
                      : const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(color: const Color(0xFF86EFAC)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.graphic_eq_rounded,
                      size: 11.sp,
                      color: const Color(0xFF15803D),
                    ),
                    SizedBox(width: 3.w),
                    Text(
                      'Noise-Free',
                      style: TextStyle(
                        fontSize: 9.5.sp,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? const Color(0xFF6EE7B7)
                            : const Color(0xFF15803D),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),

          // WhatsApp-style Recorder Bar
          _isRecording
              ? _buildActiveRecordingBar(isDark)
              : _buildIdleRecorderBar(isDark),

          // Recorded / Uploaded Voice Notes List
          if (widget.voiceNotes.isNotEmpty) ...[
            SizedBox(height: 12.h),
            ...widget.voiceNotes.map(
              (note) => _buildVoiceBubble(note, isDark),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIdleRecorderBar(bool isDark) {
    final pillBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final pillBorder = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFE2E8F0);

    return Row(
      children: [
        Expanded(
          child: Container(
            constraints: BoxConstraints(minHeight: 46.h),
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: pillBg,
              borderRadius: BorderRadius.circular(24.r),
              border: Border.all(color: pillBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.isLocked ? null : _startRecording,
                    child: Text(
                      widget.isLocked
                          ? 'Voice recordings locked'
                          : 'Tap mic to record without noise...',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: isDark
                            ? Colors.grey[400]
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                ),
                if (widget.onPickExistingAudio != null)
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(
                      minWidth: 28.r,
                      minHeight: 28.r,
                    ),
                    style: IconButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size(28.r, 28.r),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    tooltip: 'Upload audio file',
                    onPressed: widget.isLocked
                        ? null
                        : widget.onPickExistingAudio,
                    icon: Icon(
                      Icons.attach_file_rounded,
                      size: 19.sp,
                      color: widget.isLocked
                          ? Colors.grey
                          : const Color(0xFF64748B),
                    ),
                  ),
              ],
            ),
          ),
        ),
        SizedBox(width: 8.w),
        // WhatsApp-style circular green Mic button
        Material(
          color: widget.isLocked
              ? const Color(0xFF94A3B8)
              : const Color(0xFF16A34A),
          shape: const CircleBorder(),
          elevation: widget.isLocked ? 0 : 2,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: widget.isLocked || _isStartingOrStopping
                ? null
                : _startRecording,
            child: SizedBox(
              width: 46.r,
              height: 46.r,
              child: _isStartingOrStopping
                  ? Padding(
                      padding: EdgeInsets.all(13.r),
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      Icons.mic_rounded,
                      color: Colors.white,
                      size: 23.sp,
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveRecordingBar(bool isDark) {
    final pillBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    return Row(
      children: [
        Expanded(
          child: Container(
            constraints: BoxConstraints(minHeight: 46.h),
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: pillBg,
              borderRadius: BorderRadius.circular(24.r),
              border: Border.all(color: const Color(0xFF86EFAC), width: 1.2),
            ),
            child: Row(
              children: [
                // Cancel / Discard button (WhatsApp trash icon)
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(minWidth: 28.r, minHeight: 28.r),
                  style: IconButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size(28.r, 28.r),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  tooltip: 'Discard recording',
                  onPressed: _isStartingOrStopping ? null : _cancelRecording,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20.sp,
                    color: const Color(0xFFDC2626),
                  ),
                ),
                SizedBox(width: 4.w),
                // Blinking red mic indicator
                Container(
                  width: 8.r,
                  height: 8.r,
                  decoration: BoxDecoration(
                    color: (_elapsedMs ~/ 500).isEven
                        ? const Color(0xFFDC2626)
                        : const Color(0xFFFCA5A5),
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: 6.w),
                // Live Elapsed Timer
                Text(
                  _formatDuration(_elapsedMs),
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                SizedBox(width: 8.w),
                // Live Voice Waveform
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final barW = 2.2.w;
                      final minGap = 1.5.w;
                      final maxWidth = constraints.maxWidth;
                      final maxFit = maxWidth.isFinite && maxWidth > 0
                          ? ((maxWidth + minGap) / (barW + minGap))
                              .floor()
                              .clamp(1, _liveWaveBars.length)
                          : _liveWaveBars.length;
                      final visibleBars = _liveWaveBars.sublist(
                        _liveWaveBars.length - maxFit,
                      );
                      return SizedBox(
                        height: 24.h,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: visibleBars.map((level) {
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 90),
                              width: barW,
                              height: (4.h + level * 18.h).clamp(4.0, 22.0),
                              decoration: BoxDecoration(
                                color: const Color(0xFF16A34A),
                                borderRadius: BorderRadius.circular(2.r),
                              ),
                            );
                          }).toList(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: 8.w),
        // WhatsApp-style Send / Save Recording Button
        Material(
          color: const Color(0xFF16A34A),
          shape: const CircleBorder(),
          elevation: 2,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: _isStartingOrStopping ? null : _stopAndSaveRecording,
            child: SizedBox(
              width: 46.r,
              height: 46.r,
              child: _isStartingOrStopping
                  ? Padding(
                      padding: EdgeInsets.all(13.r),
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 21.sp,
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVoiceBubble(VoiceNoteAttachment note, bool isDark) {
    final isCurrent = _playingId == note.id;
    final isCurrentPlaying = isCurrent && _isPlaying;
    final totalMs = isCurrent && _playDurationMs > 0
        ? _playDurationMs
        : note.durationMs;
    final progress = (isCurrent && totalMs > 0)
        ? (_playPositionMs / totalMs).clamp(0.0, 1.0)
        : 0.0;

    final bubbleBg = isDark
        ? const Color(0xFF1E293B)
        : const Color(0xFFEFF6FF);
    final borderColor = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFBFDBFE);

    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: bubbleBg,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          // Play / Pause Circular Button
          Material(
            color: const Color(0xFF1E40AF),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => _togglePlay(note),
              child: SizedBox(
                width: 36.r,
                height: 36.r,
                child: Icon(
                  isCurrentPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 21.sp,
                ),
              ),
            ),
          ),
          SizedBox(width: 10.w),

          // Title + Static Waveform Progress + Meta
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        note.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF1E293B),
                        ),
                      ),
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      isCurrent && _playPositionMs > 0
                          ? '${_formatDuration(_playPositionMs)} / ${_formatDuration(totalMs)}'
                          : _formatDuration(totalMs),
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1E40AF),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 5.h),
                // Decorative clickable waveform bar
                LayoutBuilder(
                  builder: (context, constraints) {
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (details) async {
                        if (!isCurrent || totalMs <= 0) {
                          await _togglePlay(note);
                          return;
                        }
                        final ratio = (details.localPosition.dx /
                                math.max(1.0, constraints.maxWidth))
                            .clamp(0.0, 1.0);
                        final targetMs = (totalMs * ratio).round();
                        await _recorder.seekAudio(targetMs);
                        if (mounted) {
                          setState(() => _playPositionMs = targetMs);
                        }
                      },
                      child: SizedBox(
                        height: 16.h,
                        child: Builder(
                          builder: (context) {
                            final barW = 2.2.w;
                            final minGap = 1.5.w;
                            final maxWidth = constraints.maxWidth;
                            final barCount =
                                maxWidth.isFinite && maxWidth > 0
                                    ? ((maxWidth + minGap) / (barW + minGap))
                                        .floor()
                                        .clamp(4, 24)
                                    : 24;
                            return Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: List.generate(barCount, (index) {
                                final ratio = index / barCount;
                                final active = ratio <= progress;
                                // Deterministic wave silhouette per bar
                                final amp = 0.25 +
                                    0.75 *
                                        ((math.sin(index * 0.85) + 1) / 2);
                                return Container(
                                  width: barW,
                                  height: (4.h + amp * 11.h).clamp(4.0, 15.0),
                                  decoration: BoxDecoration(
                                    color: active
                                        ? const Color(0xFF1E40AF)
                                        : (isDark
                                              ? const Color(0xFF475569)
                                              : const Color(0xFF93C5FD)),
                                    borderRadius: BorderRadius.circular(2.r),
                                  ),
                                );
                              }),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
                SizedBox(height: 3.h),
                Row(
                  children: [
                    if (note.noiseSuppressed) ...[
                      Icon(
                        Icons.verified_outlined,
                        size: 11.sp,
                        color: const Color(0xFF16A34A),
                      ),
                      SizedBox(width: 3.w),
                      Text(
                        'Noise-Free',
                        style: TextStyle(
                          fontSize: 9.5.sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF16A34A),
                        ),
                      ),
                      SizedBox(width: 6.w),
                    ],
                    Expanded(
                      child: Text(
                        '${note.sizeLabel} · ${note.recordedAt}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.sp,
                          color: isDark
                              ? Colors.grey[400]
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (!widget.isLocked) ...[
            SizedBox(width: 4.w),
            IconButton(
              padding: EdgeInsets.zero,
              constraints: BoxConstraints(minWidth: 26.r, minHeight: 26.r),
              style: IconButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size(26.r, 26.r),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              tooltip: 'Remove voice recording',
              icon: Icon(
                Icons.close_rounded,
                size: 17.sp,
                color: Colors.redAccent,
              ),
              onPressed: () async {
                if (_playingId == note.id) {
                  await _stopPlayback();
                }
                widget.onDeleteVoiceNote(note.id);
              },
            ),
          ],
        ],
      ),
    );
  }
}
