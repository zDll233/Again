import 'package:again/pages/components/empty_state.dart';
import 'package:again/pages/player/player_widget.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrapWithApp(Widget child, {Brightness brightness = Brightness.dark}) {
    final theme = buildAppleTheme(kDefaultThemeSeed, brightness);
    return ProviderScope(
      child: MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        ),
      ),
    );
  }

  testWidgets('桌面宽屏悬浮 Dock 在 1040px 与 600px 下无溢出且核心控件齐全',
      (tester) async {
    for (final width in [1040.0, 600.0]) {
      tester.view.physicalSize = Size(width, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(wrapWithApp(const PlayerWidget()));
      await tester.pump();

      expect(tester.takeException(), isNull,
          reason: '宽屏 ${width}px 下 Dock 不应出现布局溢出');
      expect(find.text('未播放'), findsOneWidget);
      expect(find.text('L⇄R'), findsOneWidget);
      expect(find.byKey(const Key('play_pause_button')), findsOneWidget);
      expect(find.byKey(const Key('prev_button')), findsOneWidget);
      expect(find.byKey(const Key('next_button')), findsOneWidget);
      expect(find.byKey(const Key('playback_mode_button')), findsOneWidget);
      expect(find.byKey(const Key('lyric_button')), findsOneWidget);
      expect(find.byKey(const Key('channel_swap_button')), findsOneWidget);
    }
  });

  testWidgets('桌面悬浮 Dock 支持浅色模式且正确提供 AppleColors', (tester) async {
    tester.view.physicalSize = const Size(1040, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    late AppleColors resolved;
    await tester.pumpWidget(
      wrapWithApp(
        Builder(builder: (context) {
          resolved = context.appleColors;
          return const PlayerWidget();
        }),
        brightness: Brightness.light,
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(resolved.canvas, AppleColors.light.canvas);
    expect(resolved.isDark, isFalse);
  });

  testWidgets('窄屏悬浮胶囊在 360px 下无溢出并保留核心播放控件', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrapWithApp(const PlayerWidget()));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('未播放'), findsOneWidget);
    expect(find.byKey(const Key('play_pause_button')), findsOneWidget);
    expect(find.byKey(const Key('next_button')), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('EmptyState 默认使用中文提示与圆润音符图标', (tester) async {
    await tester.pumpWidget(wrapWithApp(const EmptyState()));
    expect(find.text('暂无内容'), findsOneWidget);
    expect(find.byIcon(Icons.music_note_rounded), findsOneWidget);
  });
}
