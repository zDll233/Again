import 'dart:io';

import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 当前播放作品封面缩略图按钮: 点击打开/收起歌词界面。
/// 无封面时显示圆润音符占位。
class CoverLyricButton extends ConsumerStatefulWidget {
  const CoverLyricButton({
    super.key,
    required this.size,
    this.borderRadius = 8.0,
    this.showShadow = false,
  });

  final double size;
  final double borderRadius;
  final bool showShadow;

  @override
  ConsumerState<CoverLyricButton> createState() => _CoverLyricButtonState();
}

class _CoverLyricButtonState extends ConsumerState<CoverLyricButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final coverPath = ref.watch(
        voiceWorkProvider.select((state) => state.cachedPlayingItem?.coverPath));
    final apple = context.appleColors;
    final hasCover = _hasCover(coverPath);

    return Tooltip(
      message: '查看歌词',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: () => ref.read(miscUIProvider.notifier).toggleShowLyricPanel(),
          child: AnimatedScale(
            scale: _hovered ? 1.03 : 1.0,
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutCubic,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                border: Border.all(color: apple.hairline, width: 0.5),
                boxShadow: widget.showShadow
                    ? [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: apple.isDark ? 0.34 : 0.14),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                child: hasCover
                    ? Image.file(
                        File(coverPath!),
                        width: widget.size,
                        height: widget.size,
                        fit: BoxFit.cover,
                        cacheWidth: (widget.size * 3).round(),
                        errorBuilder: (_, __, ___) => _placeholder(apple),
                      )
                    : _placeholder(apple),
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool _hasCover(String? coverPath) =>
      coverPath != null && coverPath.isNotEmpty && File(coverPath).existsSync();

  Widget _placeholder(AppleColors apple) {
    return Container(
      width: widget.size,
      height: widget.size,
      color: apple.isDark ? const Color(0xFF28282E) : const Color(0xFFEBEBF0),
      alignment: Alignment.center,
      child: Icon(
        Icons.music_note_rounded,
        size: widget.size * 0.48,
        color: apple.textTertiary,
      ),
    );
  }
}
