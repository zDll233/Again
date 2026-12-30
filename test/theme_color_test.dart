import 'package:again/common/const.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('resolveThemeSeedHex: 缺省默认绯红 #FA2D48, 新配置优先', () {
    expect(kDefaultThemeSeedHex, '#FA2D48');
    expect(resolveThemeSeedHex({}), kDefaultThemeSeedHex);
    expect(resolveThemeSeedHex({'themeSeedColor': '#FF0000'}), '#FF0000');
  });

  test('parseHexColor: 支持 #RRGGBB 与 RRGGBB, 非法返回 null', () {
    expect(parseHexColor('#FF0000'), const Color(0xFFFF0000));
    expect(parseHexColor('00FF00'), const Color(0xFF00FF00));
    expect(parseHexColor('#FA2D48'), const Color(0xFFFA2D48));
    expect(parseHexColor('red'), isNull);
    expect(parseHexColor('#12345'), isNull);
  });

  test('resolveThemeMode: 支持 dark/light/system, 缺省与非法值回退 dark', () {
    expect(kDefaultThemeMode, 'dark');
    expect(resolveThemeMode({}), ThemeMode.dark);
    expect(resolveThemeMode({'themeMode': 'dark'}), ThemeMode.dark);
    expect(resolveThemeMode({'themeMode': 'light'}), ThemeMode.light);
    expect(resolveThemeMode({'themeMode': 'system'}), ThemeMode.system);
    expect(resolveThemeMode({'themeMode': 'invalid'}), ThemeMode.dark);
  });

  test('kAppleAccentPresets 包含 7 个苹果调校预设色且首项为绯红', () {
    expect(kAppleAccentPresets.length, 7);
    expect(kAppleAccentPresets.first.hex, '#FA2D48');
    for (final preset in kAppleAccentPresets) {
      expect(parseHexColor(preset.hex), preset.color);
    }
  });

  test('buildAppleTheme: 深浅主题保持纯净中性 surface 与高辨识度 primary', () {
    final dark = buildAppleTheme(kDefaultThemeSeed, Brightness.dark);
    final light = buildAppleTheme(kDefaultThemeSeed, Brightness.light);

    expect(dark.colorScheme.primary, const Color(0xFFFA2D48));
    expect(dark.colorScheme.surface, AppleColors.dark.canvas);
    expect(dark.extension<AppleColors>(), AppleColors.dark);
    expect(dark.splashFactory, NoSplash.splashFactory);

    expect(light.colorScheme.primary, const Color(0xFFFA2D48));
    expect(light.colorScheme.surface, AppleColors.light.canvas);
    expect(light.extension<AppleColors>(), AppleColors.light);
    expect(light.splashFactory, NoSplash.splashFactory);
  });
}
