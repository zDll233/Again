import 'dart:io';
import 'dart:ui';
import 'package:again/common/const.dart';
import 'package:again/pages/components/ambient_cover_background.dart';
import 'package:again/pages/components/initialization.dart';
import 'package:again/pages/components/list_lyric_switch.dart';
import 'package:again/pages/components/lyric_panel_overlay.dart';
import 'package:again/pages/player/player_widget.dart';
import 'package:again/pages/window_title_bar/move_window.dart';
import 'package:again/pages/window_title_bar/window_title_bar.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 视觉验证/截图用: --dart-define=OPAQUE_BG=true 时给窗口不透明画布背景。
const bool _opaqueBackground = bool.fromEnvironment('OPAQUE_BG');

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lightTheme = ref.watch(appLightThemeProvider);
    final darkTheme = ref.watch(appDarkThemeProvider);
    final themeMode = ref.watch(themeModeProvider).valueOrNull ?? ThemeMode.dark;
    final windowEffect =
        ref.watch(windowEffectProvider).valueOrNull ?? WINDOW_EFFECT_ACRYLIC;

    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final effectiveBrightness = switch (themeMode) {
      ThemeMode.dark => Brightness.dark,
      ThemeMode.light => Brightness.light,
      ThemeMode.system => platformBrightness,
    };

    // Android: 状态栏与导航栏图标亮度跟随当前主题
    if (Platform.isAndroid) {
      final overlayStyle = effectiveBrightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark;
      SystemChrome.setSystemUIOverlayStyle(
        overlayStyle.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
        ),
      );
    }

    // Windows 亚克力/透明模式下外层保持透明让系统材质透出;
    // 不透明模式、OPAQUE_BG 及 Android/其他平台按实际亮度使用纯色画布。
    final useTransparentCanvas = Platform.isWindows &&
        !_opaqueBackground &&
        windowEffect != WINDOW_EFFECT_OPAQUE;
    final outerCanvasColor = useTransparentCanvas
        ? Colors.transparent
        : (effectiveBrightness == Brightness.dark
            ? AppleColors.dark.canvas
            : AppleColors.light.canvas);

    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    // 歌词面板打开时: 胶囊隐藏 + 内容区铺满 (歌词界面自带完整控制区)
    final showLyric =
        ref.watch(miscUIProvider.select((state) => state.showLyricPanel));
    final filterExpanded =
        ref.watch(miscUIProvider.select((state) => state.filterExpanded));
    final canPop = !isNarrow || (!showLyric && !filterExpanded);
    return Initialization(
      child: ColoredBox(
        color: outerCanvasColor,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: themeMode,
          scrollBehavior: MyCustomScrollBehavior(),
          home: PopScope(
            canPop: canPop,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop || !isNarrow) return;
              if (showLyric) {
                ref.read(miscUIProvider.notifier).hideLyricPanel();
              } else if (filterExpanded) {
                ref.read(miscUIProvider.notifier).toggleFilterExpanded();
              }
            },
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: MoveWindow(
                child: Stack(
                  children: [
                    // 桌面沉浸式氛围背景: 打开歌词页时平滑淡入全铺整个窗口,
                    // 让透明顶栏与底部悬浮毛玻璃 Dock 漂浮在封面流光之上。
                    if (!isNarrow)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 420),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            child: showLyric
                                ? const AmbientCoverBackground(
                                    key: ValueKey('desktop_ambient_on'),
                                  )
                                : const SizedBox.shrink(
                                    key: ValueKey('desktop_ambient_off'),
                                  ),
                          ),
                        ),
                      ),
                    // 内容区: SafeArea 避开状态栏/导航条
                    SafeArea(
                      child: Column(
                        children: [
                          const WindowTitleBar(),
                          // 窄屏: 列表铺满, 悬浮胶囊盖在列表上方,
                          // 列表自身底部 padding 保证内容可滚到胶囊上方;
                          // 宽屏: 底部留出悬浮播放器 Dock 所需高度, 避免遮挡内容。
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                  bottom: isNarrow ? 0 : PLAYER_WIDGET_HEIGHT),
                              child: const ListLyricSwitch(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 悬浮播放器: 窄屏跑道胶囊 (内部自带左右留白),
                    // 宽屏底部悬浮圆角毛玻璃 Dock; 窄屏歌词界面打开时隐藏;
                    // 窄屏附加 SafeArea 底距避开系统导航条
                    // (注意: 此 context 在 MaterialApp 外, MediaQuery 读的是
                    // View 层默认值, 不能用于 Windows 计算偏移)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: isNarrow
                          ? 12 + MediaQuery.paddingOf(context).bottom
                          : 0,
                      child: isNarrow && showLyric
                          ? const SizedBox.shrink()
                          : const PlayerWidget(),
                    ),
                    // 歌词面板层 (最顶层, 全屏含状态栏): 上划时面板盖住悬浮播放器
                    if (isNarrow)
                      const Positioned.fill(child: LyricPanelOverlay()),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MyCustomScrollBehavior extends MaterialScrollBehavior {
  // Override behavior methods and getters like dragDevices
  @override
  Set<PointerDeviceKind> get dragDevices => {
        // default
        PointerDeviceKind.touch,
        PointerDeviceKind.stylus,
        PointerDeviceKind.invertedStylus,
        // enable mouse && trackpad
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad
      };
}
