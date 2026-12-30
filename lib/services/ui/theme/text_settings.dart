import 'package:again/common/const.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 主题色相来源: primary 无彩色 (极端主题下可退化为纯白) 时回退 seed 色相。
HSVColor resolveThemeHueSource(ColorScheme scheme, Color seedColor) {
  final primaryHsv = HSVColor.fromColor(scheme.primary);
  return primaryHsv.saturation > 0.1
      ? primaryHsv
      : HSVColor.fromColor(seedColor);
}

/// 字体颜色设置: 色相可跟随主题色, 只调饱和/明度; 也可用自定义色。
class ColorSetting {
  final bool themeHue;
  final double sat;
  final double val;
  final Color? color;

  const ColorSetting({
    this.themeHue = false,
    this.sat = 0.7,
    this.val = 0.7,
    this.color,
  });

  /// 解析出实际颜色。
  /// [themeHueSource]: 主题色相来源 (primary 或 seed 的 HSV)。
  Color resolve(Color fallback, HSVColor themeHueSource) {
    if (themeHue) {
      return HSVColor.fromAHSV(1, themeHueSource.hue, sat, val).toColor();
    }
    return color ?? fallback;
  }

  /// 写配置时生成键值 (baseKey 前缀)。
  Map<String, dynamic> toConfig(String baseKey) {
    if (themeHue) {
      return {
        '${baseKey}Theme': true,
        '${baseKey}Sat': sat,
        '${baseKey}Val': val,
      };
    }
    return {baseKey: _toHex(color ?? kDefaultThemeSeed)};
  }

  /// 该设置占用的配置键 (重置/清理用)。
  static List<String> keys(String baseKey) => [
        baseKey,
        '${baseKey}Theme',
        '${baseKey}Sat',
        '${baseKey}Val',
      ];

  static String _toHex(Color c) =>
      '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
}

/// 字重数值 (仅 400/700) → FontWeight; 微软雅黑只有 400/700 真实字重,
/// 其余档会被系统合成加粗导致粗细不均, 故统一映射到就近真实档。
FontWeight fontWeightFor(int weight) =>
    weight >= 700 ? FontWeight.w700 : FontWeight.w400;

/// 文字/字体设置 (config.json 键均可选, 缺省用界面默认值)。
class TextSettings {
  final double panelTextSize;
  final double panelTitleSize;
  final double progressTextSize;
  final double lyricTitleSize;
  final double lyricSize;
  final double lyricPreviewSize;
  final double lyricPreviewCurrentSize;
  final ColorSetting? panelTextColor;
  final ColorSetting? panelTitleColor;
  final ColorSetting? progressTextColor;
  final ColorSetting? lyricHighlightColor;
  final ColorSetting? lyricColor;
  final ColorSetting? lyricPreviewHighlightColor;
  final ColorSetting? lyricPreviewColor;
  final ColorSetting? lyricTitleColor;
  final ColorSetting? hoverTimeColor; // 歌词起始时间 (悬停行时间) 颜色
  final double lyricLineGap;
  final String lyricAlign; // 'center' | 'left'
  final double lyricCurrentSize; // 当前播放歌词行字号
  // 字重: 仅 400/700 真实字重 (微软雅黑其他档会被系统合成加粗导致粗细不均)
  final int panelTextWeight;
  final int panelTitleWeight;
  final int progressTextWeight;
  final int lyricTitleWeight;
  final int lyricWeight;
  final int lyricCurrentWeight;
  final int lyricPreviewWeight;
  final int lyricPreviewCurrentWeight;

  const TextSettings({
    this.panelTextSize = 14,
    this.panelTitleSize = 14,
    this.progressTextSize = 12,
    this.lyricTitleSize = 28,
    this.lyricSize = 18,
    this.lyricPreviewSize = 16,
    this.lyricPreviewCurrentSize = 16,
    this.lyricCurrentSize = 24,
    this.panelTextColor,
    this.panelTitleColor,
    this.progressTextColor,
    this.lyricHighlightColor,
    this.lyricColor,
    this.lyricPreviewHighlightColor,
    this.lyricPreviewColor,
    this.lyricTitleColor,
    this.hoverTimeColor,
    this.lyricLineGap = 26,
    this.lyricAlign = 'left',
    // 默认值: 面板标题与当前播放歌词行 w700 强调, 其余 w400
    this.panelTextWeight = 400,
    this.panelTitleWeight = 700,
    this.progressTextWeight = 400,
    this.lyricTitleWeight = 400,
    this.lyricWeight = 400,
    this.lyricCurrentWeight = 700,
    this.lyricPreviewWeight = 400,
    this.lyricPreviewCurrentWeight = 400,
  });

  factory TextSettings.fromConfig(Map<String, dynamic> config) {
    double size(String key, double fallback) {
      final v = config[key];
      return v is num ? v.toDouble() : fallback;
    }

    // 字重: 只认显式 400/700, 缺失/非法值回退该位置默认 (与字号同语义)
    int weight(String key, int fallback) => config[key] == 700
        ? 700
        : (config[key] == 400 ? 400 : fallback);

    ColorSetting? color(String baseKey) {
      if (config['${baseKey}Theme'] == true) {
        final sat = config['${baseKey}Sat'];
        final val = config['${baseKey}Val'];
        return ColorSetting(
          themeHue: true,
          sat: sat is num ? sat.toDouble() : 0.7,
          val: val is num ? val.toDouble() : 0.7,
        );
      }
      final v = config[baseKey];
      if (v is String) {
        final c = parseHexColor(v);
        if (c != null) return ColorSetting(color: c);
      }
      return null;
    }

    return TextSettings(
      panelTextSize: size('panelTextSize', 14),
      panelTitleSize: size('panelTitleSize', 14),
      progressTextSize: size('progressTextSize', 12),
      lyricTitleSize: size('lyricTitleSize', 28),
      lyricSize: size('lyricSize', 18),
      lyricPreviewSize: size('lyricPreviewSize', 16),
      lyricPreviewCurrentSize:
          size('lyricPreviewCurrentSize', size('lyricPreviewSize', 16)),
      lyricCurrentSize: size('lyricCurrentSize', 24),
      panelTextWeight: weight('panelTextWeight', 400),
      panelTitleWeight: weight('panelTitleWeight', 700),
      progressTextWeight: weight('progressTextWeight', 400),
      lyricTitleWeight: weight('lyricTitleWeight', 400),
      lyricWeight: weight('lyricWeight', 400),
      lyricCurrentWeight: weight('lyricCurrentWeight', 700),
      lyricPreviewWeight: weight('lyricPreviewWeight', 400),
      lyricPreviewCurrentWeight: weight('lyricPreviewCurrentWeight', 400),
      panelTextColor: color('panelTextColor'),
      panelTitleColor: color('panelTitleColor'),
      progressTextColor: color('progressTextColor'),
      lyricHighlightColor: color('lyricHighlightColor'),
      lyricColor: color('lyricColor'),
      lyricPreviewHighlightColor: color('lyricPreviewHighlightColor'),
      lyricPreviewColor: color('lyricPreviewColor'),
      lyricTitleColor: color('lyricTitleColor'),
      hoverTimeColor: color('hoverTimeColor'),
      lyricLineGap: size('lyricLineGap', 26),
      lyricAlign: config['lyricAlign'] == 'center' ? 'center' : 'left',
    );
  }

  /// 重置时移除的配置键。
  static const List<String> baseKeys = [
    'panelTextSize',
    'panelTitleSize',
    'progressTextSize',
    'lyricTitleSize',
    'lyricSize',
    'lyricPreviewSize',
    'lyricPreviewCurrentSize',
    'lyricCurrentSize',
    'lyricLineGap',
    'lyricAlign',
    'panelTextWeight',
    'panelTitleWeight',
    'progressTextWeight',
    'lyricTitleWeight',
    'lyricWeight',
    'lyricCurrentWeight',
    'lyricPreviewWeight',
    'lyricPreviewCurrentWeight',
  ];

  static const List<String> colorBaseKeys = [
    'panelTextColor',
    'panelTitleColor',
    'progressTextColor',
    'lyricHighlightColor',
    'lyricColor',
    'lyricPreviewHighlightColor',
    'lyricPreviewColor',
    'lyricTitleColor',
    'hoverTimeColor',
  ];

  static List<String> get allKeys => [
        ...baseKeys,
        for (final k in colorBaseKeys) ...ColorSetting.keys(k),
      ];
}

final textSettingsProvider =
    FutureProvider.autoDispose<TextSettings>((ref) async {
  final config = await ref.read(configJsonProvider).read();
  return TextSettings.fromConfig(config);
});
