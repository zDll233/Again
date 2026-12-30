import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:again/common/const.dart';
import 'package:again/pages/components/image_thumbnail.dart';
import 'package:again/pages/components/panel_switcher.dart';
import 'package:again/pages/lyric/components/empty_lyric.dart';
import 'package:again/pages/lyric/components/lyric_panel_controls.dart';
import 'package:again/pages/lyric/components/voice_item_title.dart';
import 'package:again/services/audio/audio_providers.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/text_settings.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:again/services/ui/theme/ui_settings.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:again/utils/log.dart';
import 'package:charset/charset.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lyric/lyrics_reader.dart';
import 'package:flutter_lyric/lyrics_reader_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

/// 歌词页封面大圆角半径 (桌面与移动统一)。
const double kNowPlayingCoverRadius = 18.0;

class LyricBuilder extends ConsumerStatefulWidget {
  const LyricBuilder({super.key, this.topInset = 0});

  /// 状态栏高度 + 拖拽指示区高度 (SafeArea 外的真实值), 用于窄屏参考图比例定位。
  final double topInset;

  @override
  ConsumerState<LyricBuilder> createState() => _LrcBuilderState();
}

class _LrcBuilderState extends ConsumerState<LyricBuilder> {
  static const _previewColorStyleVersion = 4;

  bool _hasLyric = false;
  bool _readLyric = false;
  String _lastWorkPath = '';
  String _lastCoverPath = '';
  String _lastLrcPath = '';
  Future<String>? _lrcFuture;
  String _previewUiKey = '';
  UINetease? _previewUi;

  /// 按音轨路径缓存歌词读取 Future, 避免播放/暂停等重建重复读盘与闪烁。
  Future<String> _cachedLrcFuture(String playingViPath) {
    if (_lastLrcPath == playingViPath && _lrcFuture != null) {
      return _lrcFuture!;
    }
    _lastLrcPath = playingViPath;
    _lrcFuture = _getLrcContent(playingViPath);
    return _lrcFuture!;
  }

  @override
  Widget build(BuildContext context) {
    final cached =
        ref.watch(voiceItemProvider.select((state) => state.cachedPlayingItem));
    if (cached == null) {
      return const EmptyLyric(noAudio: true);
    }
    final playingViPath = cached.filePath;
    final workPath = cached.voiceWorkPath;
    final workCoverPath = ref.watch(
      voiceWorkProvider.select((state) => state.cachedPlayingItem?.coverPath),
    );

    final scheme = Theme.of(context).colorScheme;
    final apple = context.appleColors;
    final ts = ref.watch(textSettingsProvider).valueOrNull;
    final appearance = ref.watch(uiSettingsProvider).valueOrNull;
    final themeHue = resolveThemeHueSource(scheme, kDefaultThemeSeed);

    // Apple Music 歌词配色:
    // - 非当前行柔和降至 0.36 不透明度, 聚焦视线;
    // - 当前行醒目高亮加粗 (用户自定义优先, 默认使用主题强调色或高对比主色)。
    final defaultLineColor = apple.textPrimary.withValues(alpha: 0.36);
    final lineColor =
        ts?.lyricColor?.resolve(defaultLineColor, themeHue) ?? defaultLineColor;
    final highlightColor =
        ts?.lyricHighlightColor?.resolve(scheme.primary, themeHue) ??
            scheme.primary;

    const lyricDefaults = TextSettings();
    final lyricAlignStr = ts?.lyricAlign ?? lyricDefaults.lyricAlign;
    final lyricUi = _WeightedNeteaseUi(
      defaultSize: ts?.lyricCurrentSize ?? lyricDefaults.lyricCurrentSize,
      otherMainSize: ts?.lyricSize ?? lyricDefaults.lyricSize,
      currentWeight: fontWeightFor(
        ts?.lyricCurrentWeight ?? lyricDefaults.lyricCurrentWeight,
      ),
      otherWeight: fontWeightFor(
        ts?.lyricWeight ?? lyricDefaults.lyricWeight,
      ),
      defaultColor: lineColor,
      defaultExtColor: lineColor.withValues(alpha: 0.55),
      otherMainColor: lineColor,
      highLightTextColor: highlightColor,
      lineGap: ts?.lyricLineGap ?? lyricDefaults.lyricLineGap,
      lyricAlign:
          lyricAlignStr == 'center' ? LyricAlign.CENTER : LyricAlign.LEFT,
    );

    final appSize = MediaQuery.sizeOf(context);
    final isNarrow = appSize.width < 600;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableH = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : math.max(appSize.height - 160.0, 240.0);
        final availableW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : appSize.width;

        Widget buildCoverFuture(
          double coverSize, {
          required bool allowTilt,
          required bool allowReflection,
          required bool allowTapPreview,
          required bool allowLongPressPreview,
        }) {
          if (workCoverPath != null && workCoverPath.isNotEmpty) {
            return _AnimatedAlbumCover(
              coverPath: workCoverPath,
              size: coverSize,
              tilt: allowTilt,
              reflection: allowReflection,
              allowTapPreview: allowTapPreview,
              allowLongPressPreview: allowLongPressPreview,
            );
          }
          return FutureBuilder<String>(
            future: _getCoverPath(workPath),
            builder: (context, snapshot) {
              return _AnimatedAlbumCover(
                coverPath: snapshot.data ?? '',
                size: coverSize,
                tilt: allowTilt,
                reflection: allowReflection,
                allowTapPreview: allowTapPreview,
                allowLongPressPreview: allowLongPressPreview,
              );
            },
          );
        }

        // 歌词区 (上下边缘 ShaderMask 丝滑渐隐)
        Widget lyricSection({required double lyricColumnWidth}) {
          return ShaderMask(
            shaderCallback: (rect) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.white,
                Colors.white,
                Colors.transparent,
              ],
              stops: [0.0, 0.12, 0.88, 1.0],
            ).createShader(rect),
            blendMode: BlendMode.dstIn,
            child: FutureBuilder<String>(
              future: _cachedLrcFuture(playingViPath),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                } else if (snapshot.hasError) {
                  return const EmptyLyric(haveLyric: true, readLyric: false);
                } else {
                  try {
                    final lrcContent = snapshot.data ?? '';
                    final cachedLyricModel = _getLrcModel(lrcContent);
                    return _buildLyricsReader(
                      model: cachedLyricModel,
                      lyricUi: lyricUi,
                      padding: lyricAlignStr == 'center'
                          ? EdgeInsets.symmetric(
                              horizontal:
                                  math.max(16.0, lyricColumnWidth * 0.08),
                            )
                          : EdgeInsets.only(
                              left: 12,
                              right: math.max(20.0, lyricColumnWidth * 0.08),
                            ),
                      interactive: true,
                      emptyBuilder: () => EmptyLyric(
                        haveLyric: _hasLyric,
                        readLyric: _readLyric,
                      ),
                    );
                  } catch (e) {
                    Log.error('Error parsing lyrics: $e');
                    return const EmptyLyric(
                      haveLyric: true,
                      readLyric: false,
                    );
                  }
                }
              },
            ),
          );
        }

        // 窄屏移动端: 封面页与纯歌词页左右滑动切换 (PanelSwitcher)
        if (isNarrow) {
          final screenH = appSize.height;
          final titleH = math.max(screenH * 0.064, 58.0);
          final contentTop = widget.topInset + titleH;
          final progressTop =
              math.max(0.0, availableH - 24.0 - lyricPanelControlsHeight);
          final narrowCover =
              math.min(appSize.width * 0.82, progressTop * 0.68).clamp(140.0, 380.0);
          final coverTop = math.max(12.0, screenH * 0.175 - contentTop);
          final previewTop =
              math.max(coverTop + narrowCover + 22.0, screenH * 0.61 - contentTop);
          final previewHeight = math.max(0.0, progressTop - previewTop - 16.0);

          return PanelSwitcher(
            panels: [
              // 封面页: 大圆角封面 + 播放/暂停弹簧缩放 + 可选下方三行歌词预览
              Stack(
                fit: StackFit.expand,
                children: [
                  FutureBuilder<String>(
                    future: _cachedLrcFuture(playingViPath),
                    builder: (context, snapshot) {
                      final noLyric =
                          snapshot.connectionState == ConnectionState.done &&
                              (snapshot.data ?? '').trim().isEmpty;
                      final hidePreview =
                          !(appearance?.showCoverLyric ?? true) ||
                              noLyric ||
                              previewHeight < 48;
                      final centeredCoverTop =
                          math.max(12.0, (progressTop - narrowCover) / 2);
                      return Positioned(
                        top: hidePreview ? centeredCoverTop : coverTop,
                        left: (appSize.width - narrowCover) / 2,
                        child: buildCoverFuture(
                          narrowCover,
                          allowTilt: false,
                          allowReflection: false,
                          allowTapPreview: false,
                          allowLongPressPreview: true,
                        ),
                      );
                    },
                  ),
                  if ((appearance?.showCoverLyric ?? true) &&
                      previewHeight >= 48)
                    Positioned(
                      top: previewTop,
                      left: 0,
                      right: 0,
                      child: _buildLyricPreview(
                        playingViPath,
                        ts?.lyricPreviewColor?.resolve(lineColor, themeHue) ??
                            lineColor,
                        ts?.lyricPreviewHighlightColor
                                ?.resolve(highlightColor, themeHue) ??
                            highlightColor,
                        lyricAlignStr,
                        math.max(14.0, (ts?.lyricLineGap ?? 26.0) * 0.58),
                        ts?.lyricPreviewSize ?? lyricDefaults.lyricPreviewSize,
                        ts?.lyricPreviewCurrentSize ??
                            ts?.lyricPreviewSize ??
                            lyricDefaults.lyricPreviewCurrentSize,
                        fontWeightFor(
                          ts?.lyricPreviewWeight ??
                              lyricDefaults.lyricPreviewWeight,
                        ),
                        fontWeightFor(
                          ts?.lyricPreviewCurrentWeight ??
                              lyricDefaults.lyricPreviewCurrentWeight,
                        ),
                        previewHeight,
                      ),
                    ),
                ],
              ),
              // 纯歌词页: 全幅沉浸滚动歌词
              Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: 16.0,
                    left: 12.0,
                    right: 12.0,
                    bottom: lyricPanelControlsHeight + 36.0,
                    child: lyricSection(lyricColumnWidth: availableW - 24.0),
                  ),
                ],
              ),
            ],
          );
        }

        // 宽屏桌面: 经典 Apple Music 左右分栏 (左 ~42% 封面与曲目信息, 右 ~58% 大号左对齐歌词)
        final horizontalPad =
            (availableW * 0.055).clamp(24.0, 64.0).toDouble();
        final columnGap = (availableW * 0.04).clamp(24.0, 48.0).toDouble();
        final innerWidth = math.max(0.0, availableW - horizontalPad * 2 - columnGap);
        final leftColumnW = innerWidth * 0.42;
        final rightColumnW = innerWidth * 0.58;

        final enableTilt = appearance?.coverTilt ?? true;
        final enableReflection = appearance?.coverReflection ?? false;
        // 为封面下方曲名/作品副标题 (约 64px) 与可选倒影留出安全空间
        final maxCoverH = math.max(
          120.0,
          (availableH - 116.0) / (enableReflection ? 1.34 : 1.0),
        );
        final coverSize = math
            .min(leftColumnW * 0.80, maxCoverH)
            .clamp(120.0, 360.0)
            .toDouble();

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPad),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 左列 (42%): 垂直居中展示大圆角封面 (带播放/暂停弹簧缩放) + 曲目主标题 + 作品名副标题
              Expanded(
                flex: 42,
                child: Center(
                  child: SingleChildScrollView(
                    clipBehavior: Clip.none,
                    physics: const NeverScrollableScrollPhysics(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        buildCoverFuture(
                          coverSize,
                          allowTilt: enableTilt,
                          allowReflection: enableReflection,
                          allowTapPreview: true,
                          allowLongPressPreview: false,
                        ),
                        SizedBox(height: enableReflection ? 14 : 22),
                        SizedBox(
                          width: coverSize,
                          child: const VoiceItemTitle(
                            showWorkSubtitle: true,
                            textAlign: TextAlign.start,
                            defaultTitleSize: 20.0,
                            defaultTitleWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(width: columnGap),
              // 右列 (58%): 宽敞的 Apple Music 风格大号歌词
              Expanded(
                flex: 58,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: lyricSection(lyricColumnWidth: rightColumnW),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 使用右侧相同的 LyricsReader, 仅缩小字号/行距并限制显示区域。
  /// 封面预览不可滑动/点击; 对齐方式跟随设置; 上下边缘与右侧歌词一致渐隐。
  Widget _buildLyricPreview(
    String playingViPath,
    Color lineColor,
    Color highlightColor,
    String lyricAlign,
    double lineGap,
    double previewSize,
    double previewCurrentSize,
    FontWeight previewWeight,
    FontWeight previewCurrentWeight,
    double previewHeight,
  ) {
    return ShaderMask(
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          Colors.white,
          Colors.white,
          Colors.transparent,
        ],
        stops: [0.0, 0.14, 0.86, 1.0],
      ).createShader(rect),
      blendMode: BlendMode.dstIn,
      child: FutureBuilder<String>(
        future: _cachedLrcFuture(playingViPath),
        builder: (context, snapshot) {
          final content = snapshot.data ?? '';
          if (content.isEmpty) return const SizedBox.shrink();
          try {
            final model = _getLrcModel(content);
            return SizedBox(
              height: previewHeight,
              child: _buildLyricsReader(
                model: model,
                lyricUi: _getPreviewUi(
                  lineColor,
                  highlightColor,
                  lineGap,
                  previewSize,
                  previewCurrentSize,
                  previewWeight,
                  previewCurrentWeight,
                  lyricAlign,
                ),
                padding: lyricAlign == 'center'
                    ? const EdgeInsets.symmetric(horizontal: 24)
                    : const EdgeInsets.only(left: 24, right: 24),
                interactive: false,
              ),
            );
          } catch (_) {
            return const SizedBox.shrink();
          }
        },
      ),
    );
  }

  /// 右侧歌词与封面预览共用的渲染入口。
  /// [interactive] 为 false 时, 保留自动跟随播放与逐字高亮, 但屏蔽所有输入。
  Widget _buildLyricsReader({
    required LyricsReaderModel model,
    required UINetease lyricUi,
    required EdgeInsets padding,
    required bool interactive,
    Widget? Function()? emptyBuilder,
  }) {
    return Consumer(
      builder: (context, ref, child) {
        final position =
            ref.watch(audioProvider.select((state) => state.position));
        final isPlaying =
            ref.watch(audioProvider.select((state) => state.isPlaying));
        final appearance = ref.watch(uiSettingsProvider).valueOrNull;
        final apple = context.appleColors;
        final scheme = Theme.of(context).colorScheme;
        final showHoverTime = appearance?.showHoverTime ?? true;

        // 起始时间颜色: 用户设置优先, 否则自适应深浅模式的柔和次级文字色
        final defaultHoverTimeColor = apple.textSecondary;
        final hoverTimeColor = interactive && showHoverTime
            ? ref
                    .watch(textSettingsProvider)
                    .valueOrNull
                    ?.hoverTimeColor
                    ?.resolve(
                      defaultHoverTimeColor,
                      resolveThemeHueSource(scheme, kDefaultThemeSeed),
                    ) ??
                defaultHoverTimeColor
            : null;

        final reader = LyricsReader(
          model: model,
          position: position.inMilliseconds,
          playing: isPlaying,
          padding: padding,
          emptyBuilder: emptyBuilder,
          onTapLine: interactive
              ? (index, startTime) {
                  ref.read(audioProvider.notifier).seek(startTime);
                  if (!isPlaying) {
                    ref.read(audioProvider.notifier).resume();
                  }
                }
              : null,
          // 悬停某行时的克制圆角高亮反馈 (深浅自适应)
          hoverColor:
              interactive ? (apple.isDark ? Colors.white : Colors.black) : null,
          hoverTimeColor: hoverTimeColor,
          hoverTimeSize: appearance?.hoverTimeSize ?? 13,
          hoverTimeWeight: appearance?.hoverTimeWeight ?? 400,
          rippleColor: interactive ? apple.hoverFill : null,
          lyricUi: lyricUi,
          // 手动滚动歌词后, 等待该时长再自动滚回当前播放行 (设置可调)
          waitMilliseconds: (appearance?.lyricScrollBackSeconds ??
                  UiSettings.defaultLyricScrollBackSeconds) *
              1000,
          canScrollBack: interactive && isPlaying,
          canFlashBack: interactive,
        );
        return interactive ? reader : IgnorePointer(child: reader);
      },
    );
  }

  /// UI 实例也必须稳定, 否则 flutter_lyric 会把样式变化当成重置请求。
  UINetease _getPreviewUi(
    Color lineColor,
    Color highlightColor,
    double lineGap,
    double previewSize,
    double previewCurrentSize,
    FontWeight previewWeight,
    FontWeight previewCurrentWeight,
    String lyricAlign,
  ) {
    final key =
        '$_previewColorStyleVersion-${lineColor.toARGB32()}-${highlightColor.toARGB32()}-$lineGap-$previewSize-$previewCurrentSize-$previewWeight-$previewCurrentWeight-$lyricAlign';
    if (_previewUi == null || _previewUiKey != key) {
      _previewUiKey = key;
      _previewUi = _WeightedNeteaseUi(
        defaultSize: previewCurrentSize,
        otherMainSize: previewSize,
        currentWeight: previewCurrentWeight,
        otherWeight: previewWeight,
        defaultColor: lineColor,
        defaultExtColor: lineColor.withValues(alpha: 0.55),
        otherMainColor: lineColor,
        highLightTextColor: highlightColor,
        lineGap: lineGap,
        lyricAlign: lyricAlign == 'center' ? LyricAlign.CENTER : LyricAlign.LEFT,
      );
    }
    return _previewUi!;
  }

  /// 查询作品封面 (作品目录下递归第一张图), 结果按作品目录缓存。
  Future<String> _getCoverPath(String workPath) async {
    if (workPath == _lastWorkPath) return _lastCoverPath;
    _lastWorkPath = workPath;
    _lastCoverPath = _findCover(workPath);
    return _lastCoverPath;
  }

  String _findCover(String workPath) {
    final dir = Directory(workPath);
    if (!dir.existsSync()) return '';
    try {
      for (final e in dir.listSync(recursive: true)) {
        if (e is File &&
            IMG_EXTENSIONS.contains(p.extension(e.path).toLowerCase())) {
          return e.path;
        }
      }
    } catch (e) {
      Log.error('Error finding cover: $e');
    }
    return '';
  }

  Future<String> _getLrcContent(String playingViPath) async {
    final oldExt = p.extension(playingViPath);
    final extensions = ['.lrc', '$oldExt.lrc', '.vtt', '$oldExt.vtt', '.qrc'];

    File? targetFile;
    String? foundPath;

    for (var ext in extensions) {
      final path = p.setExtension(playingViPath, ext);
      final file = File(path);
      if (await file.exists()) {
        targetFile = file;
        foundPath = path;
        break;
      }
    }

    if (targetFile == null) {
      _hasLyric = false;
      _readLyric = false;
      return '';
    }

    try {
      _hasLyric = true;
      final bytes = await targetFile.readAsBytes();
      final encoding = Charset.detect(bytes) ?? utf8;
      final result = encoding.decode(bytes);
      _readLyric = true;
      return result;
    } catch (e) {
      Log.error('Error reading lyric file: $foundPath\n'
          'unhandled error: $e');
      _readLyric = false;
      return '';
    }
  }

  LyricsReaderModel _getLrcModel(String lrcContent) {
    return LyricsModelBuilder.create().bindLyricToMain(lrcContent).getModel();
  }
}

/// Apple Music 风格大圆角专辑封面:
/// - 18px 圆角 + 多层弥散阴影;
/// - 监听播放/暂停状态驱动弹簧感缩放动效 (播放 1.0 / 暂停 0.90, 320ms easeOutCubic);
/// - 桌面端默认启用悬停 3D 倾斜与光影动效, 并兼容可选封面倒影。
class _AnimatedAlbumCover extends ConsumerWidget {
  const _AnimatedAlbumCover({
    required this.coverPath,
    required this.size,
    required this.tilt,
    required this.reflection,
    required this.allowTapPreview,
    required this.allowLongPressPreview,
  });

  final String coverPath;
  final double size;
  final bool tilt;
  final bool reflection;
  final bool allowTapPreview;
  final bool allowLongPressPreview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPlaying =
        ref.watch(audioProvider.select((state) => state.isPlaying));
    final apple = context.appleColors;
    final isDark = apple.isDark;
    final hasCover = coverPath.isNotEmpty && File(coverPath).existsSync();
    final previewProvider = hasCover ? FileImage(File(coverPath)) : null;

    void showPreview() {
      final provider = previewProvider;
      if (provider != null) {
        openImageDialog(context, provider);
      }
    }

    final onTap =
        allowTapPreview && previewProvider != null ? showPreview : null;
    final onLongPress =
        allowLongPressPreview && previewProvider != null ? showPreview : null;

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheHeight = (size * dpr * 2).round().clamp(128, 1600);
    final radius = BorderRadius.circular(kNowPlayingCoverRadius);

    Widget buildArtwork(double w, double h, {bool withShadow = true}) {
      Widget inner;
      if (!hasCover) {
        inner = Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            borderRadius: radius,
            color: apple.card,
            border: Border.all(color: apple.hairline, width: 0.5),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.music_note_rounded,
            size: w * 0.36,
            color: apple.textTertiary,
          ),
        );
      } else {
        inner = ClipRRect(
          borderRadius: radius,
          child: Image(
            image: ResizeImage(FileImage(File(coverPath)), height: cacheHeight),
            width: w,
            height: h,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
            gaplessPlayback: true,
          ),
        );
      }

      if (!withShadow) return inner;

      return AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        width: w,
        height: h,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: apple.hairline, width: 0.5),
          boxShadow: [
            // 远景大范围柔和弥散阴影
            BoxShadow(
              color: Colors.black.withValues(
                alpha: isPlaying
                    ? (isDark ? 0.52 : 0.20)
                    : (isDark ? 0.34 : 0.12),
              ),
              blurRadius: isPlaying ? 38 : 22,
              spreadRadius: isPlaying ? 2 : 0,
              offset: Offset(0, isPlaying ? 18 : 10),
            ),
            // 近景轮廓接触阴影
            BoxShadow(
              color: Colors.black.withValues(
                alpha: isPlaying
                    ? (isDark ? 0.34 : 0.10)
                    : (isDark ? 0.22 : 0.06),
              ),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: inner,
      );
    }

    final coverBody = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        buildArtwork(size, size, withShadow: true),
        if (reflection)
          SizedBox(
            height: size / 3,
            child: OverflowBox(
              maxHeight: size,
              alignment: Alignment.topCenter,
              child: ShaderMask(
                shaderCallback: (rect) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x33FFFFFF), Color(0x00FFFFFF)],
                  stops: [0.0, 0.33],
                ).createShader(rect),
                blendMode: BlendMode.dstIn,
                child: Transform.flip(
                  flipY: true,
                  child: buildArtwork(size, size, withShadow: false),
                ),
              ),
            ),
          ),
      ],
    );

    final interactiveCover = tilt
        ? _TiltCover(
            key: const Key('lyric_cover_tilt'),
            coverSize: size,
            onTap: onTap,
            onLongPress: onLongPress,
            child: coverBody,
          )
        : MouseRegion(
            cursor: onTap != null
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            child: GestureDetector(
              onTap: onTap,
              onLongPress: onLongPress,
              child: coverBody,
            ),
          );

    return AnimatedScale(
      key: const Key('lyric_cover_scale'),
      scale: isPlaying ? 1.0 : 0.90,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      child: interactiveCover,
    );
  }
}

/// 悬停 3D 倾斜封面 (桌面端默认开启, 可在设置页关闭)。
class _TiltCover extends StatefulWidget {
  final Widget child;
  final double coverSize;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const _TiltCover({
    super.key,
    required this.child,
    required this.coverSize,
    this.onTap,
    this.onLongPress,
  });

  @override
  State<_TiltCover> createState() => _TiltCoverState();
}

class _TiltCoverState extends State<_TiltCover> {
  double _tx = 0;
  double _ty = 0;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        TweenAnimationBuilder<Offset>(
          tween: Tween(begin: Offset.zero, end: Offset(_tx, _ty)),
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          builder: (context, t, child) {
            const maxAngle = 0.12;
            final angleX = t.dy * maxAngle;
            final angleY = -t.dx * maxAngle;
            final strength = t.dy.abs().clamp(0.0, 1.0);
            final overlay = DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(kNowPlayingCoverRadius),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: t.dy < 0
                      ? [
                          Colors.white.withValues(alpha: 0.30 * strength),
                          Colors.transparent,
                        ]
                      : [
                          Colors.black.withValues(alpha: 0.30 * strength),
                          Colors.transparent,
                        ],
                ),
              ),
            );
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateX(angleX)
                ..rotateY(angleY),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  child!,
                  Positioned(
                    top: 0,
                    left: 0,
                    width: widget.coverSize,
                    height: widget.coverSize,
                    child: IgnorePointer(child: overlay),
                  ),
                ],
              ),
            );
          },
          child: widget.child,
        ),
        Positioned(
          width: widget.coverSize,
          height: widget.coverSize,
          child: MouseRegion(
            cursor: widget.onTap != null
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onHover: (event) {
              final tx = (((event.localPosition.dx / widget.coverSize) - 0.5) * 2)
                  .clamp(-1.0, 1.0);
              final ty = (((event.localPosition.dy / widget.coverSize) - 0.5) * 2)
                  .clamp(-1.0, 1.0);
              if (tx != _tx || ty != _ty) {
                setState(() {
                  _tx = tx;
                  _ty = ty;
                });
              }
            },
            onExit: (_) => setState(() {
              _tx = 0;
              _ty = 0;
            }),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              onLongPress: widget.onLongPress,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ],
    );
  }
}

/// flutter_lyric 的 UINetease 不支持字重; 在本仓库内覆写当前行/其他行的主行
/// 文本样式注入字重, 不改动 git 依赖。颜色/字号/行距等仍走 UINetease 原字段。
class _WeightedNeteaseUi extends UINetease {
  final FontWeight currentWeight;
  final FontWeight otherWeight;

  _WeightedNeteaseUi({
    super.defaultSize,
    super.otherMainSize,
    super.defaultColor,
    super.defaultExtColor,
    super.otherMainColor,
    super.highLightTextColor,
    super.lineGap,
    super.lyricAlign,
    required this.currentWeight,
    required this.otherWeight,
  });

  @override
  TextStyle getPlayingMainTextStyle() =>
      super.getPlayingMainTextStyle().copyWith(fontWeight: currentWeight);

  @override
  TextStyle getOtherMainTextStyle() =>
      super.getOtherMainTextStyle().copyWith(fontWeight: otherWeight);
}
