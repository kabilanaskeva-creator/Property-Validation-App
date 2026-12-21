import 'package:employee/providers/employee_provider.dart';
import 'package:employee/screens/employees/employee_detail_screen.dart';
import 'package:employee/services/voice_recorder_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeVoiceRecorderService implements VoiceRecorderService {
  bool isRecording = false;
  bool isPlaying = false;
  bool cancelled = false;
  String? playingPath;

  @override
  Future<bool> startRecording({String fileNamePrefix = 'site_voice'}) async {
    isRecording = true;
    cancelled = false;
    return true;
  }

  @override
  Future<RecordedVoiceResult?> stopRecording() async {
    isRecording = false;
    return const RecordedVoiceResult(
      path: '/tmp/site_voice_clear.m4a',
      name: 'site_voice_clear.m4a',
      sizeBytes: 24576,
      durationMs: 4200,
      noiseSuppressed: true,
      hardwareNoiseSuppressor: true,
    );
  }

  @override
  Future<void> cancelRecording() async {
    isRecording = false;
    cancelled = true;
  }

  @override
  Future<double> getAmplitude() async => 0.65;

  @override
  Future<VoicePlaybackState> playAudio(String path) async {
    isPlaying = true;
    playingPath = path;
    return VoicePlaybackState(
      isPlaying: true,
      positionMs: 1000,
      durationMs: 4200,
      path: path,
    );
  }

  @override
  Future<void> pauseAudio() async {
    isPlaying = false;
  }

  @override
  Future<void> resumeAudio() async {
    isPlaying = true;
  }

  @override
  Future<void> seekAudio(int positionMs) async {}

  @override
  Future<void> stopAudio() async {
    isPlaying = false;
    playingPath = null;
  }

  @override
  Future<VoicePlaybackState> getPlaybackState() async {
    return VoicePlaybackState(
      isPlaying: isPlaying,
      positionMs: isPlaying ? 1500 : 0,
      durationMs: 4200,
      path: playingPath,
    );
  }
}

void main() {
  Future<void> pumpRoute(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets(
    'WhatsApp-style voice recording records, saves noise-free note, plays, and persists in draft',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.devicePixelRatio = 1.0;
      });

      final provider = EmployeeProvider();
      final task = provider.allTasks.first;
      provider.advanceTaskStage(task.id);
      provider.advanceTaskStage(task.id);
      final currentTask = provider.allTasks.firstWhere((t) => t.id == task.id);
      final fakeRecorder = _FakeVoiceRecorderService();

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (context, _) => MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => EmployeeDetailScreen(
                            task: currentTask,
                            provider: provider,
                            voiceRecorderService: fakeRecorder,
                          ),
                        ),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await pumpRoute(tester);

      // Scroll to Voice Recording field
      final micFinder = find.byIcon(Icons.mic_rounded).last;
      await tester.ensureVisible(micFinder);
      await pumpRoute(tester);

      expect(
        find.text('Voice Recording (Someone Talk / Site Note)'),
        findsOneWidget,
      );
      expect(find.text('Noise-Free'), findsOneWidget);

      // Tap mic to start recording
      await tester.tap(micFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
      expect(fakeRecorder.isRecording, isTrue);
      expect(find.byTooltip('Discard recording'), findsOneWidget);

      // Tap Send to stop and save noise-free voice note
      await tester.tap(find.byIcon(Icons.send_rounded).first);
      await pumpRoute(tester);

      expect(fakeRecorder.isRecording, isFalse);
      expect(find.text('Voice Recording 1'), findsOneWidget);
      expect(find.text('Audio: 1'), findsOneWidget);
      expect(find.text('Evidence: 1 / min 1 (any type)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Play recorded note
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pump();
      expect(fakeRecorder.isPlaying, isTrue);
      expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

      // Pause recorded note
      await tester.tap(find.byIcon(Icons.pause_rounded));
      await tester.pump();
      expect(fakeRecorder.isPlaying, isFalse);

      // Save draft and reopen to verify voice note persists
      await tester.ensureVisible(find.text('Save Draft'));
      await tester.tap(find.text('Save Draft'));
      await pumpRoute(tester);

      await tester.tap(find.text('Open'));
      await pumpRoute(tester);
      await tester.ensureVisible(find.text('Voice Recording 1'));
      expect(find.text('Voice Recording 1'), findsOneWidget);
      expect(find.text('Audio: 1'), findsOneWidget);

      // Delete voice note
      await tester.tap(find.byTooltip('Remove voice recording'));
      await pumpRoute(tester);
      expect(find.text('Voice Recording 1'), findsNothing);
      expect(find.text('Audio: 0'), findsOneWidget);

      provider.dispose();
    },
  );
}
