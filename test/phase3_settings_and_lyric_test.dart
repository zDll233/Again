import 'dart:async';
import 'dart:io';

import 'package:again/common/const.dart';
import 'package:again/models/voice_item.dart';
import 'package:again/models/voice_work.dart';
import 'package:again/pages/components/ambient_cover_background.dart';
import 'package:again/pages/lyric/lrc_panel.dart';
import 'package:again/pages/settings/sections/advanced_text_settings_page.dart';
import 'package:again/pages/settings/settings_page.dart';
import 'package:again/services/audio/audio_notifier.dart';
import 'package:again/services/audio/audio_providers.dart';
import 'package:again/services/audio/audio_state.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:again/utils/json_storage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// 纯内存 JsonStorage: 在 FakeAsync Widget 测试中避免磁盘异步 I/O 阻塞
/// `pumpAndSettle` 以及 Windows 临时文件句柄占用问题。
class _MemoryJsonStorage extends JsonStorage {
  _MemoryJsonStorage([Map<String, dynamic>? initial])
      : _data = Map<String, dynamic>.from(initial ?? {});

  Map<String, dynamic> _data;

  @override
  Future<Map<String, dynamic>> read() async => Map<String, dynamic>.from(_data);

  @override
  Future<void> write(Map<String, dynamic> data) async {
    _data = Map<String, dynamic>.from(data);
  }

  @override
  Future<Map<String, dynamic>> mutate(
    FutureOr<Map<String, dynamic>> Function(Map<String, dynamic> old) update,
  ) async {
    final next = await update(Map<String, dynamic>.from(_data));
    _data = Map<String, dynamic>.from(next);
    return Map<String, dynamic>.from(_data);
  }
}

class _FakeAudioNotifier extends AudioNotifier {
  _FakeAudioNotifier(this._initial);

  final AudioState _initial;

  @override
  AudioState build() => _initial;

  @override
  void setChannelSwap(bool value, {bool persist = true}) {
    state = state.copyWith(channelSwap: value);
  }
}

void main() {
  late _MemoryJsonStorage testConfig;

  setUp(() {
    testConfig = _MemoryJsonStorage();
  });

  Widget buildApp(
    Widget home, {
    AudioState? audioState,
    ProviderContainer? parent,
  }) {
    final child = Consumer(
      builder: (context, ref, _) {
        final lightTheme = ref.watch(appLightThemeProvider);
        final darkTheme = ref.watch(appDarkThemeProvider);
        final mode = ref.watch(themeModeProvider).valueOrNull ?? ThemeMode.dark;
        return MaterialApp(
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: mode,
          home: home,
        );
      },
    );
    if (parent != null) {
      return UncontrolledProviderScope(container: parent, child: child);
    }
    return ProviderScope(
      overrides: [
        configJsonProvider.overrideWithValue(testConfig),
        if (audioState != null)
          audioProvider.overrideWith(() => _FakeAudioNotifier(audioState)),
      ],
      child: child,
    );
  }

  group('设置页: macOS 双栏 / iOS 分组 / 主题与强调色 / 高级文字子页', () {
    testWidgets('宽屏展示 macOS 双栏导航, 切换主题模式与强调色立即持久化', (tester) async {
      tester.view.physicalSize = const Size(1100, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildApp(const SettingsPage()));
      await tester.pumpAndSettle();

      // 左侧双栏导航分组存在
      expect(find.byKey(const Key('settings_nav_appearance')), findsOneWidget);
      expect(find.byKey(const Key('settings_nav_library')), findsOneWidget);
      expect(find.byKey(const Key('settings_nav_audio')), findsOneWidget);
      expect(find.byKey(const Key('settings_nav_lyrics')), findsOneWidget);
      expect(find.byKey(const Key('settings_nav_about')), findsOneWidget);
      if (Platform.isWindows) {
        expect(find.byKey(const Key('settings_nav_window')), findsOneWidget);
      }

      // 7 个苹果精选强调色圆点 + 自定义圆钮
      for (final preset in kAppleAccentPresets) {
        expect(
          find.byKey(Key('accent_preset_${preset.hex}')),
          findsOneWidget,
        );
      }
      expect(find.byKey(const Key('accent_custom_button')), findsOneWidget);

      // 切换主题模式为「浅色」
      await tester.tap(find.text('浅色'));
      await tester.pumpAndSettle();
      var saved = await testConfig.read();
      expect(saved['themeMode'], kThemeModeLight);

      // 选择「天蓝」强调色 (#0A84FF)
      await tester.tap(find.byKey(const Key('accent_preset_#0A84FF')));
      await tester.pumpAndSettle();
      saved = await testConfig.read();
      expect(saved['themeSeedColor'], '#0A84FF');

      // 切换到「播放与音频」分区, 验证使用 CupertinoSwitch
      await tester.tap(find.byKey(const Key('settings_nav_audio')));
      await tester.pumpAndSettle();
      expect(find.text('左右声道互换'), findsOneWidget);
      expect(find.byType(CupertinoSwitch), findsWidgets);

      expect(tester.takeException(), isNull);
    });

    testWidgets('点击「高级字体与颜色自定义」进入二级页并展示全部 9 个文字位置', (tester) async {
      tester.view.physicalSize = const Size(1024, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildApp(const SettingsPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('advanced_text_settings_entry')));
      await tester.pumpAndSettle();

      expect(find.byType(AdvancedTextSettingsPage), findsOneWidget);
      for (final label in const [
        '列表文字',
        '面板标题',
        '播放器时间',
        '音声标题',
        '歌词当前行',
        '歌词其他行',
        '歌词起始时间',
        '封面歌词当前行',
        '封面歌词其他行',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('窄屏 (360x800) 展示 iOS 分组列表且无溢出', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildApp(const SettingsPage()));
      await tester.pumpAndSettle();

      // 窄屏无侧边栏导航项, 直接纵向展示分组列表
      expect(find.byKey(const Key('settings_nav_appearance')), findsNothing);
      expect(find.text('主题外观'), findsOneWidget);
      expect(find.text('强调色'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('沉浸式歌词页与动态氛围背景', () {
    testWidgets('AmbientCoverBackground 不使用 BackdropFilter 且无封面时平滑兜底',
        (tester) async {
      await tester.pumpWidget(
        buildApp(
          const Scaffold(
            body: AmbientCoverBackground(coverPathOverride: ''),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BackdropFilter), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('桌面分栏歌词页: 展示封面弹簧缩放动效 (播放 1.0 / 暂停 0.90) 与曲目作品信息',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final tempDir =
          Directory.systemTemp.createTempSync('again_phase3_desktop_');
      addTearDown(() {
        try {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        } catch (_) {}
      });

      final audioPath = p.join(tempDir.path, '01 耳边轻语.mp3');
      File(audioPath).writeAsBytesSync(const []);
      final lrcPath = p.join(tempDir.path, '01 耳边轻语.lrc');
      File(lrcPath).writeAsStringSync('[00:00.00]第一句歌词\n[00:05.00]第二句歌词\n');

      final container = ProviderContainer(
        overrides: [
          configJsonProvider.overrideWithValue(testConfig),
          audioProvider.overrideWith(
            () => _FakeAudioNotifier(
              AudioState(
                playerState: AudioPlaybackState.playing,
                position: const Duration(seconds: 1),
                duration: const Duration(seconds: 60),
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final work = VoiceWork(
        title: '夏夜物语',
        directoryPath: tempDir.path,
        sourceId: 'RJ123456',
        category: 'ASMR',
        coverPath: '',
        createdAt: null,
      );
      final track = VoiceItem(
        title: '01 耳边轻语',
        filePath: audioPath,
        voiceWorkPath: tempDir.path,
      );
      container.read(voiceWorkProvider.notifier).setValues([work]);
      container.read(voiceWorkProvider.notifier).cacheSelectedIndexAndItem(0);
      container.read(voiceWorkProvider.notifier).cachePlayingState();
      container.read(voiceItemProvider.notifier).setValues([track]);
      container.read(voiceItemProvider.notifier).cacheSelectedIndexAndItem(0);
      container.read(voiceItemProvider.notifier).cachePlayingState();
      container.read(miscUIProvider.notifier).toggleShowLyricPanel();

      await tester.pumpWidget(
        buildApp(
          const Scaffold(body: LyricPanel()),
          parent: container,
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // 曲名 + 作品副标题 + 右上角收起按钮 + 宽屏默认启用 3D 倾斜封面动效
      expect(find.text('01 耳边轻语'), findsOneWidget);
      expect(find.text('夏夜物语'), findsOneWidget);
      expect(find.byKey(const Key('lyric_close_button')), findsOneWidget);
      expect(find.byKey(const Key('lyric_cover_tilt')), findsOneWidget);

      // 鼠标悬停封面触发 3D 倾斜动画, 无裁切或异常
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      final coverRect = tester.getRect(find.byKey(const Key('lyric_cover_tilt')));
      await gesture.moveTo(coverRect.topLeft + const Offset(16, 16));
      await tester.pump(const Duration(milliseconds: 200));
      await gesture.moveTo(Offset.zero);
      await tester.pump(const Duration(milliseconds: 200));

      // 播放态封面 scale == 1.0
      final playingScale = tester.widget<AnimatedScale>(
        find.byKey(const Key('lyric_cover_scale')),
      );
      expect(playingScale.scale, 1.0);

      // 切换到暂停态 -> 封面 scale == 0.90
      container
          .read(audioProvider.notifier)
          .updatePlayState(AudioPlaybackState.paused);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      final pausedScale = tester.widget<AnimatedScale>(
        find.byKey(const Key('lyric_cover_scale')),
      );
      expect(pausedScale.scale, 0.90);

      // 点击右上角收起按钮关闭歌词页
      await tester.tap(find.byKey(const Key('lyric_close_button')));
      await tester.pump();
      expect(container.read(miscUIProvider).showLyricPanel, isFalse);

      expect(tester.takeException(), isNull);
    });

    testWidgets('窄屏歌词页: 展示拖拽指示小胶囊、标题副标题与圆润队列按钮', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final tempDir =
          Directory.systemTemp.createTempSync('again_phase3_narrow_');
      addTearDown(() {
        try {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        } catch (_) {}
      });

      final audioPath = p.join(tempDir.path, '02 晚安故事.mp3');
      File(audioPath).writeAsBytesSync(const []);

      final container = ProviderContainer(
        overrides: [
          configJsonProvider.overrideWithValue(testConfig),
          audioProvider.overrideWith(
            () => _FakeAudioNotifier(
              AudioState(
                playerState: AudioPlaybackState.paused,
                position: const Duration(seconds: 12),
                duration: const Duration(seconds: 120),
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final work = VoiceWork(
        title: '月光枕边',
        directoryPath: tempDir.path,
        sourceId: 'RJ654321',
        category: 'ASMR',
        coverPath: '',
        createdAt: null,
      );
      final track = VoiceItem(
        title: '02 晚安故事',
        filePath: audioPath,
        voiceWorkPath: tempDir.path,
      );
      container.read(voiceWorkProvider.notifier).setValues([work]);
      container.read(voiceWorkProvider.notifier).cacheSelectedIndexAndItem(0);
      container.read(voiceWorkProvider.notifier).cachePlayingState();
      container.read(voiceItemProvider.notifier).setValues([track]);
      container.read(voiceItemProvider.notifier).cacheSelectedIndexAndItem(0);
      container.read(voiceItemProvider.notifier).cachePlayingState();

      await tester.pumpWidget(
        buildApp(
          const Scaffold(body: LyricPanel()),
          parent: container,
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byKey(const Key('lyric_drag_handle')), findsOneWidget);
      expect(find.byKey(const Key('queue_button')), findsOneWidget);
      expect(find.byKey(const Key('lyric_cover_tilt')), findsNothing);
      expect(find.text('02 晚安故事'), findsOneWidget);
      expect(find.text('月光枕边'), findsOneWidget);
      expect(find.byKey(const Key('play_pause_button')), findsOneWidget);

      final pausedScale = tester.widget<AnimatedScale>(
        find.byKey(const Key('lyric_cover_scale')),
      );
      expect(pausedScale.scale, 0.90);

      expect(tester.takeException(), isNull);
    });
  });
}
