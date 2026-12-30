import 'dart:io';

import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/text_settings.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

/// 歌词/播放页曲目标题与作品副标题:
/// - 尊重用户在「高级字体与颜色自定义」中手动修改的 `lyricTitleSize`/`Weight`/`Color`;
/// - 未自定义时使用精致的 Apple Music 标题层级 (默认 19–21px w700 + 13px 次级色作品名);
/// - Windows 上点击曲目主标题可在资源管理器中定位该音频文件。
class VoiceItemTitle extends ConsumerStatefulWidget {
  const VoiceItemTitle({
    super.key,
    this.showWorkSubtitle = true,
    this.textAlign = TextAlign.start,
    this.defaultTitleSize = 20.0,
    this.defaultTitleWeight = FontWeight.w700,
  });

  /// 是否在主标题下方显示作品名副标题。
  final bool showWorkSubtitle;

  /// 文本水平对齐方式。
  final TextAlign textAlign;

  /// 未在设置中显式覆写时的默认主标题字号。
  final double defaultTitleSize;

  /// 未在设置中显式覆写时的默认主标题字重。
  final FontWeight defaultTitleWeight;

  @override
  ConsumerState<VoiceItemTitle> createState() => _VoiceItemTitleState();
}

class _VoiceItemTitleState extends ConsumerState<VoiceItemTitle> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final playingItem =
        ref.watch(voiceItemProvider.select((state) => state.cachedPlayingItem));
    if (playingItem == null) return const SizedBox.shrink();

    final playingWork =
        ref.watch(voiceWorkProvider.select((state) => state.cachedPlayingItem));
    final ts = ref.watch(textSettingsProvider).valueOrNull;
    final scheme = Theme.of(context).colorScheme;
    final apple = context.appleColors;
    final themeHue = resolveThemeHueSource(scheme, kDefaultThemeSeed);

    const defaults = TextSettings();
    final hasCustomSize =
        ts != null && ts.lyricTitleSize != defaults.lyricTitleSize;
    final hasCustomWeight =
        ts != null && ts.lyricTitleWeight != defaults.lyricTitleWeight;

    final titleSize =
        hasCustomSize ? ts.lyricTitleSize : widget.defaultTitleSize;
    final titleWeight = hasCustomWeight
        ? fontWeightFor(ts.lyricTitleWeight)
        : widget.defaultTitleWeight;
    final titleColor =
        ts?.lyricTitleColor?.resolve(apple.textPrimary, themeHue) ??
            apple.textPrimary;

    final trackTitle = playingItem.filePath.isNotEmpty
        ? p.basenameWithoutExtension(playingItem.filePath)
        : playingItem.title;
    final workTitle = playingWork?.title ?? '';

    final crossAlign = widget.textAlign == TextAlign.center
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;

    Widget titleWidget = Text(
      trackTitle,
      textAlign: widget.textAlign,
      style: TextStyle(
        fontSize: titleSize,
        fontWeight: titleWeight,
        color: titleColor,
        letterSpacing: -0.3,
        height: 1.24,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    // Windows: 点击主标题在资源管理器中定位该音轨 (保留悬停克制视觉反馈)
    if (Platform.isWindows) {
      titleWidget = Tooltip(
        message: '在资源管理器中显示该音轨',
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: ref.read(uiServiceProvider).selectPlayingVoiceItem,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _hovered ? apple.hoverFill : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: titleWidget,
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: crossAlign,
      children: [
        titleWidget,
        if (widget.showWorkSubtitle && workTitle.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            workTitle,
            textAlign: widget.textAlign,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: apple.textSecondary,
              height: 1.25,
            ),
          ),
        ],
      ],
    );
  }
}
