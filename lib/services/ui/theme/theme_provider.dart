import 'package:again/common/const.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 默认主题种子色 (由 [kDefaultThemeSeedHex] 派生, 单一来源)。
final Color kDefaultThemeSeed = parseHexColor(kDefaultThemeSeedHex)!;

/// 解析自定义主题色, 缺省返回默认绯红 (#RRGGBB)。
String resolveThemeSeedHex(Map<String, dynamic> config) {
  final v = config['themeSeedColor'];
  return v is String && v.isNotEmpty ? v : kDefaultThemeSeedHex;
}

/// 解析 #RRGGBB / RRGGBB 十六进制颜色, 非法返回 null。
Color? parseHexColor(String hex) {
  final cleaned = hex.replaceAll('#', '').trim();
  if (cleaned.length != 6) return null;
  final value = int.tryParse(cleaned, radix: 16);
  if (value == null) return null;
  return Color(0xFF000000 | value);
}

/// 解析主题明暗配置字符串 ('dark' | 'light' | 'system'), 缺失/非法回退 [kDefaultThemeMode]。
String resolveThemeModeKey(Map<String, dynamic> config) {
  final v = config['themeMode'];
  if (v == kThemeModeDark || v == kThemeModeLight || v == kThemeModeSystem) {
    return v as String;
  }
  return kDefaultThemeMode;
}

/// 将主题模式字符串转换为 Flutter [ThemeMode]。
ThemeMode parseThemeMode(String mode) {
  switch (mode) {
    case kThemeModeLight:
      return ThemeMode.light;
    case kThemeModeSystem:
      return ThemeMode.system;
    case kThemeModeDark:
    default:
      return ThemeMode.dark;
  }
}

/// 从配置字典直接解析 [ThemeMode]。
ThemeMode resolveThemeMode(Map<String, dynamic> config) =>
    parseThemeMode(resolveThemeModeKey(config));

/// 主题明暗模式 (config.json `themeMode`: 'dark' | 'light' | 'system')。
final themeModeProvider = FutureProvider.autoDispose<ThemeMode>((ref) async {
  final config = await ref.read(configJsonProvider).read();
  return resolveThemeMode(config);
});

/// 主题种子色: 手动设置的强调色。
final coverSeedColorProvider = FutureProvider.autoDispose<Color>((ref) async {
  final config = await ref.read(configJsonProvider).read();
  return parseHexColor(resolveThemeSeedHex(config)) ?? kDefaultThemeSeed;
});

/// 窗口背景效果解析: 读取 `windowEffect`, 缺失/非法值回退 acrylic。
String resolveWindowEffect(Map<String, dynamic> config) {
  final v = config['windowEffect'];
  return v == WINDOW_EFFECT_TRANSPARENT ||
          v == WINDOW_EFFECT_ACRYLIC ||
          v == WINDOW_EFFECT_OPAQUE
      ? v as String
      : WINDOW_EFFECT_ACRYLIC;
}

/// 窗口背景效果模式 ('transparent' | 'acrylic' | 'opaque')。
final windowEffectProvider = FutureProvider.autoDispose<String>((ref) async {
  final config = await ref.read(configJsonProvider).read();
  return resolveWindowEffect(config);
});

/// 列表搜索总开关 (config.json `searchEnabled`, 默认关闭)。
final searchEnabledProvider = FutureProvider.autoDispose<bool>((ref) async {
  final config = await ref.read(configJsonProvider).read();
  return config['searchEnabled'] ?? kDefaultSearchEnabled;
});

/// 各面板搜索子开关 (总开关的子项, 默认开; config 键缺失视为开)。
/// 筛选面板 (分类/声优)。
final searchFilterEnabledProvider =
    FutureProvider.autoDispose<bool>((ref) async {
  final config = await ref.read(configJsonProvider).read();
  return config['searchFilter'] != false;
});

/// 作品面板。
final searchWorksEnabledProvider =
    FutureProvider.autoDispose<bool>((ref) async {
  final config = await ref.read(configJsonProvider).read();
  return config['searchWorks'] != false;
});

/// 音轨面板。
final searchTracksEnabledProvider =
    FutureProvider.autoDispose<bool>((ref) async {
  final config = await ref.read(configJsonProvider).read();
  return config['searchTracks'] != false;
});

/// 面板搜索是否启用 (总开关 && 该面板子开关)。
bool searchEnabledFor(
    WidgetRef ref, AutoDisposeFutureProvider<bool> panelProvider) {
  final master = ref.watch(searchEnabledProvider).valueOrNull ?? false;
  if (!master) return false;
  return ref.watch(panelProvider).valueOrNull ?? true;
}

/// 深色主题 (纯净中性灰阶 + 高辨识度强调色)。
final appDarkThemeProvider = Provider<ThemeData>((ref) {
  final seed =
      ref.watch(coverSeedColorProvider).valueOrNull ?? kDefaultThemeSeed;
  return buildAppleTheme(seed, Brightness.dark);
});

/// 浅色主题 (纯净中性灰阶 + 高辨识度强调色)。
final appLightThemeProvider = Provider<ThemeData>((ref) {
  final seed =
      ref.watch(coverSeedColorProvider).valueOrNull ?? kDefaultThemeSeed;
  return buildAppleTheme(seed, Brightness.light);
});

/// 兼容旧引用的应用主题 Provider (根据当前 themeMode 返回浅色或深色主题)。
final appThemeProvider = Provider<ThemeData>((ref) {
  final mode = ref.watch(themeModeProvider).valueOrNull ?? ThemeMode.dark;
  if (mode == ThemeMode.light) {
    return ref.watch(appLightThemeProvider);
  }
  return ref.watch(appDarkThemeProvider);
});

/// 调整强调色明度以保证深浅色下的高辨识度, 同时完整保留苹果精选预设色原值。
Color _resolveAccentColor(Color seed, Brightness brightness) {
  final hsl = HSLColor.fromColor(seed);
  if (brightness == Brightness.dark && hsl.lightness < 0.25) {
    return hsl.withLightness(0.45).toColor();
  }
  if (brightness == Brightness.light && hsl.lightness > 0.82) {
    return hsl.withLightness(0.50).toColor();
  }
  return seed;
}

/// 构建 Apple 风格主题:
/// - 不让 `ColorScheme.fromSeed` 染脏中性 `surface`/`surfaceContainer*`;
/// - 仅让 `primary` 承载高辨识度强调色;
/// - 现代无衬线字体栈 + 保留 w400/w500/w600/w700 字重层级 + `NoSplash`。
ThemeData buildAppleTheme(Color seed, Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final apple = isDark ? AppleColors.dark : AppleColors.light;
  final accent = _resolveAccentColor(seed, brightness);
  final onAccent = ThemeData.estimateBrightnessForColor(accent) ==
          Brightness.dark
      ? Colors.white
      : const Color(0xFF1D1D1F);

  final generated = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
  );

  // 用纯净中性 AppleColors 覆盖表面色与文字色, 彻底消除 Material 3 脏底色
  final scheme = generated.copyWith(
    primary: accent,
    onPrimary: onAccent,
    primaryContainer: accent.withValues(alpha: isDark ? 0.22 : 0.12),
    onPrimaryContainer: isDark ? Colors.white : accent,
    secondary: accent,
    onSecondary: onAccent,
    secondaryContainer: accent.withValues(alpha: isDark ? 0.20 : 0.12),
    onSecondaryContainer: apple.textPrimary,
    surface: apple.canvas,
    onSurface: apple.textPrimary,
    onSurfaceVariant: apple.textSecondary,
    surfaceContainerLowest: apple.canvas,
    surfaceContainerLow: apple.sidebar,
    surfaceContainer: apple.card,
    surfaceContainerHigh: apple.elevated,
    surfaceContainerHighest:
        isDark ? const Color(0xFF2E2E33) : const Color(0xFFEBEBF0),
    outline: isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.black.withValues(alpha: 0.16),
    outlineVariant: apple.hairline,
    surfaceTint: Colors.transparent,
  );

  const fontFallback = <String>[
    'SF Pro Text',
    'HarmonyOS Sans SC',
    'Segoe UI Variable',
    'Segoe UI',
    'Microsoft YaHei UI',
    'Microsoft YaHei',
  ];

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: 'PingFang SC',
    fontFamilyFallback: fontFallback,
    splashFactory: NoSplash.splashFactory,
  );

  final textTheme = base.textTheme.copyWith(
    titleLarge: base.textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w700,
      color: apple.textPrimary,
      letterSpacing: -0.3,
    ),
    titleMedium: base.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w600,
      color: apple.textPrimary,
      letterSpacing: -0.2,
    ),
    titleSmall: base.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w600,
      color: apple.textPrimary,
    ),
    bodyLarge: base.textTheme.bodyLarge?.copyWith(
      fontWeight: FontWeight.w400,
      color: apple.textPrimary,
    ),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w400,
      color: apple.textPrimary,
    ),
    bodySmall: base.textTheme.bodySmall?.copyWith(
      fontWeight: FontWeight.w400,
      color: apple.textSecondary,
    ),
    labelLarge: base.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w500,
      color: apple.textPrimary,
    ),
    labelMedium: base.textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w500,
      color: apple.textSecondary,
    ),
    labelSmall: base.textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.w400,
      color: apple.textSecondary,
    ),
  );

  return base.copyWith(
    textTheme: textTheme,
    scaffoldBackgroundColor: Colors.transparent,
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    hoverColor: apple.hoverFill,
    highlightColor: apple.selectedFill,
    focusColor: Colors.transparent,
    extensions: <ThemeExtension<dynamic>>[apple],
    listTileTheme: ListTileThemeData(
      selectedColor: scheme.primary,
      selectedTileColor: apple.selectedFill,
      iconColor: apple.textSecondary,
      textColor: apple.textPrimary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      dense: true,
    ),
    sliderTheme: SliderThemeData(
      trackHeight: 3.0,
      activeTrackColor: scheme.primary,
      inactiveTrackColor: isDark
          ? Colors.white.withValues(alpha: 0.14)
          : Colors.black.withValues(alpha: 0.10),
      thumbColor: isDark ? Colors.white : scheme.primary,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5.5),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 12.0),
      overlayColor: scheme.primary.withValues(alpha: 0.14),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        hoverColor: apple.hoverFill,
        highlightColor: apple.selectedFill,
        focusColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: apple.textPrimary,
        overlayColor: apple.hoverFill,
        splashFactory: NoSplash.splashFactory,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: apple.hairline,
      thickness: 0.5,
      space: 1,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: apple.elevated,
      surfaceTintColor: Colors.transparent,
      elevation: 10,
      shadowColor: Colors.black.withValues(alpha: isDark ? 0.48 : 0.14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: apple.hairline, width: 0.5),
      ),
      textStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: apple.textPrimary,
        fontFamily: 'PingFang SC',
        fontFamilyFallback: fontFallback,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: apple.elevated,
      surfaceTintColor: Colors.transparent,
      elevation: 18,
      shadowColor: Colors.black.withValues(alpha: isDark ? 0.55 : 0.18),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: apple.hairline, width: 0.5),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 450),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xF02C2C31) : const Color(0xF21D1D1F),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.10 : 0.08),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.16),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      textStyle: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
        color: Color(0xF2FFFFFF),
        fontFamily: 'PingFang SC',
        fontFamilyFallback: fontFallback,
      ),
    ),
  );
}
