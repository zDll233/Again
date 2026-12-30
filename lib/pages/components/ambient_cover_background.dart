import 'dart:io';
import 'dart:ui' show ImageFilter, TileMode;

import 'package:again/common/const.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

/// 作品目录 -> 封面路径的内存缓存, 避免重建时重复扫描磁盘。
final Map<String, String> _workCoverCache = {};

/// 共享动态封面氛围背景 (桌面宽屏全铺与窄屏歌词页共用):
/// - 使用低分辨率解码 (`ResizeImage`) + `ImageFiltered` 高斯模糊封面本身
///   (绝不使用 `BackdropFilter`, 确保 Windows 透明/亚克力窗口 100% 稳定渲染);
/// - 切歌/切作品时通过 `AnimatedSwitcher(600ms)` 平滑交叉淡入淡出;
/// - 叠加深浅自适应克制渐变遮罩, 保证深色与浅色模式下文字/歌词/控件均清晰锐利。
class AmbientCoverBackground extends ConsumerStatefulWidget {
  const AmbientCoverBackground({
    super.key,
    this.coverPathOverride,
  });

  /// 可选封面路径覆盖 (用于测试或独立预览)。
  final String? coverPathOverride;

  @override
  ConsumerState<AmbientCoverBackground> createState() =>
      _AmbientCoverBackgroundState();
}

class _AmbientCoverBackgroundState
    extends ConsumerState<AmbientCoverBackground> {
  String? _resolvedWorkPath;
  Future<String>? _fallbackCoverFuture;

  Future<String> _resolveFallbackCover(String workPath) {
    if (_resolvedWorkPath == workPath && _fallbackCoverFuture != null) {
      return _fallbackCoverFuture!;
    }
    _resolvedWorkPath = workPath;
    final cached = _workCoverCache[workPath];
    if (cached != null) {
      _fallbackCoverFuture = Future.value(cached);
      return _fallbackCoverFuture!;
    }
    _fallbackCoverFuture = _scanFirstCover(workPath).then((found) {
      _workCoverCache[workPath] = found;
      return found;
    });
    return _fallbackCoverFuture!;
  }

  Future<String> _scanFirstCover(String workPath) async {
    final dir = Directory(workPath);
    if (!dir.existsSync()) return '';
    try {
      for (final entity in dir.listSync(recursive: true)) {
        if (entity is File &&
            IMG_EXTENSIONS.contains(p.extension(entity.path).toLowerCase())) {
          return entity.path;
        }
      }
    } catch (_) {
      return '';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final override = widget.coverPathOverride;
    if (override != null) {
      return _buildAmbientLayers(context, override);
    }

    final workCoverPath = ref.watch(
      voiceWorkProvider.select((state) => state.cachedPlayingItem?.coverPath),
    );
    if (workCoverPath != null && workCoverPath.isNotEmpty) {
      return _buildAmbientLayers(context, workCoverPath);
    }

    final workPath = ref.watch(
      voiceItemProvider
          .select((state) => state.cachedPlayingItem?.voiceWorkPath),
    );
    if (workPath == null || workPath.isEmpty) {
      return _buildAmbientLayers(context, '');
    }

    return FutureBuilder<String>(
      future: _resolveFallbackCover(workPath),
      builder: (context, snapshot) {
        return _buildAmbientLayers(context, snapshot.data ?? '');
      },
    );
  }

  Widget _buildAmbientLayers(BuildContext context, String coverPath) {
    final apple = context.appleColors;
    final scheme = Theme.of(context).colorScheme;
    final isDark = apple.isDark;
    final hasFile = coverPath.isNotEmpty && File(coverPath).existsSync();

    return RepaintBoundary(
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 底层基色: 确保无封面或淡入淡出间隙不露底
            ColoredBox(color: apple.canvas),
            // 动态封面模糊氛围层: 切歌时 600ms 交叉淡入淡出
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 600),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder: (currentChild, previousChildren) => Stack(
                fit: StackFit.expand,
                children: [
                  ...previousChildren,
                  if (currentChild != null) currentChild,
                ],
              ),
              child: hasFile
                  ? _BlurredCoverLayer(
                      key: ValueKey('ambient_$coverPath'),
                      coverPath: coverPath,
                    )
                  : _FallbackAmbientLayer(
                      key: ValueKey('ambient_fallback_${isDark}_${scheme.primary.toARGB32()}'),
                      accent: scheme.primary,
                      canvas: apple.canvas,
                      isDark: isDark,
                    ),
            ),
            // 深浅自适应渐变遮罩:
            // 深色模式黑调叠层 (~0.58) 营造 Apple Music 深邃舞台;
            // 浅色模式半透明柔雾叠层 (~0.76-0.84) 透出封面氛围色彩同时保证深色文字清晰锐利。
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isDark
                      ? [
                          Colors.black.withValues(alpha: 0.52),
                          Colors.black.withValues(alpha: 0.58),
                          Colors.black.withValues(alpha: 0.72),
                        ]
                      : [
                          const Color(0xC7F7F7FA),
                          const Color(0xCCF3F3F7),
                          const Color(0xDEECECF2),
                        ],
                  stops: const [0.0, 0.52, 1.0],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 低分辨率解码 + ImageFiltered 高斯模糊封面层 (轻微放大避免模糊边缘露黑边)。
class _BlurredCoverLayer extends StatelessWidget {
  const _BlurredCoverLayer({
    super.key,
    required this.coverPath,
  });

  final String coverPath;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: 1.18,
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(
          sigmaX: 48,
          sigmaY: 48,
          tileMode: TileMode.mirror,
        ),
        child: Image(
          image: ResizeImage(
            FileImage(File(coverPath)),
            width: 120,
          ),
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}

/// 无封面时的克制氛围渐变兜底。
class _FallbackAmbientLayer extends StatelessWidget {
  const _FallbackAmbientLayer({
    super.key,
    required this.accent,
    required this.canvas,
    required this.isDark,
  });

  final Color accent;
  final Color canvas;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(-0.35, -0.25),
          radius: 1.15,
          colors: [
            accent.withValues(alpha: isDark ? 0.24 : 0.14),
            canvas,
          ],
        ),
      ),
    );
  }
}
