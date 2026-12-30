import 'dart:io';

import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';

/// 封面 FileImage 实例缓存 (LRU)。
/// 每次 build 新建 FileImage 会让全局 ImageCache 永远 miss;
/// 复用同一实例 + ResizeImage 才能命中缓存。
const int _maxCoverCacheSize = 300;
final Map<String, FileImage> _coverImageCache = {};

FileImage _cachedFileImage(String path) {
  final cached = _coverImageCache[path];
  if (cached != null) {
    _coverImageCache.remove(path);
    _coverImageCache[path] = cached;
    return cached;
  }
  if (_coverImageCache.length >= _maxCoverCacheSize) {
    _coverImageCache.remove(_coverImageCache.keys.first);
  }
  final image = FileImage(File(path));
  _coverImageCache[path] = image;
  return image;
}

class ImageThumbnail extends StatelessWidget {
  final String imagePath;
  final double imageSize;

  /// 可选覆盖宽高 (默认正方形 [imageSize]×[imageSize])。
  final double? imageWidth;
  final double? imageHeight;

  /// 圆角半径 (默认 8)。
  final double borderRadius;

  /// 是否显示柔和阴影 (默认 true)。
  final bool showShadow;

  /// 点击封面是否打开大图预览 (默认 true; 网格卡片内由外层处理选中, 可设为 false)。
  final bool enablePreviewOnTap;

  /// 为 true 时铺满父级约束 (适合网格 1:1 AspectRatio 容器)。
  final bool fillParent;

  const ImageThumbnail({
    super.key,
    required this.imagePath,
    this.imageSize = 75.0,
    this.imageWidth,
    this.imageHeight,
    this.borderRadius = 8.0,
    this.showShadow = true,
    this.enablePreviewOnTap = true,
    this.fillParent = false,
  });

  @override
  Widget build(BuildContext context) {
    if (fillParent) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : (imageWidth ?? imageSize);
          final h = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : (imageHeight ?? imageSize);
          return _buildContent(context, w, h, expand: true);
        },
      );
    }
    final w = imageWidth ?? imageSize;
    final h = imageHeight ?? imageSize;
    return _buildContent(context, w, h, expand: false);
  }

  Widget _buildContent(
    BuildContext context,
    double w,
    double h, {
    required bool expand,
  }) {
    final apple = context.appleColors;
    final isDark = apple.isDark;
    final hasCover = imagePath.isNotEmpty && File(imagePath).existsSync();
    final radius = BorderRadius.circular(borderRadius);

    // 无封面: 苹果中性灰占位卡片 + 柔和音符图标
    if (!hasCover) {
      final iconDim = (w < h ? w : h).clamp(24.0, 240.0) * 0.36;
      return Container(
        width: expand ? double.infinity : w,
        height: expand ? double.infinity : h,
        decoration: BoxDecoration(
          borderRadius: radius,
          color: apple.card,
          border: Border.all(color: apple.hairline, width: 0.5),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.music_note_rounded,
          size: iconDim,
          color: apple.textTertiary,
        ),
      );
    }

    final imageProvider = _cachedFileImage(imagePath);
    // 只限高度保持源图比例解码; 缓存高度取显示物理高度的 2 倍, cover 缩小无锯齿
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheHeight = (h * dpr * 2).round().clamp(64, 1200);

    Widget imageWidget = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.12),
                  blurRadius: 10.0,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image(
          image: ResizeImage(imageProvider, height: cacheHeight),
          width: expand ? double.infinity : w,
          height: expand ? double.infinity : h,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
      ),
    );

    if (enablePreviewOnTap) {
      imageWidget = GestureDetector(
        onTap: () => openImageDialog(context, imageProvider),
        child: imageWidget,
      );
    }
    return imageWidget;
  }
}

/// 打开图片查看对话框 (支持滚轮缩放)。
void openImageDialog(BuildContext context, ImageProvider imageProvider) =>
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final controller = PhotoViewController();
        return Listener(
          onPointerSignal: (event) {
            if (event is PointerScrollEvent) {
              final scale = controller.scale ?? 1.0;
              final newScale = scale - event.scrollDelta.dy / 1000;
              controller.scale = newScale.clamp(0.1, 5.0);
            }
          },
          child: Dialog(
            // Android 小屏预览尽量利用屏幕, 桌面保留较宽的对话框边距。
            insetPadding: Platform.isAndroid
                ? const EdgeInsets.all(8.0)
                : const EdgeInsets.all(70.0),
            backgroundColor: Colors.transparent,
            child: ClipRect(
              child: PhotoView(
                tightMode: true,
                loadingBuilder: (_, __) =>
                    const Center(child: CircularProgressIndicator()),
                backgroundDecoration:
                    const BoxDecoration(color: Colors.transparent),
                imageProvider: imageProvider,
                controller: controller,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
        );
      },
    );
