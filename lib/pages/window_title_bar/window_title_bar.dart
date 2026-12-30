import 'dart:io';

import 'package:again/common/const.dart';
import 'package:again/pages/window_title_bar/caption_buttons/window_caption_buttons.dart';
import 'package:again/pages/window_title_bar/global_search_bar.dart';
import 'package:again/pages/window_title_bar/move_window.dart';
import 'package:again/pages/window_title_bar/tool_buttons/filter_toggle_btn.dart';
import 'package:again/pages/window_title_bar/tool_buttons/locate_track_btn.dart';
import 'package:again/pages/window_title_bar/tool_buttons/refresh_btn.dart';
import 'package:again/pages/window_title_bar/tool_buttons/settings_btn.dart';
import 'package:again/pages/window_title_bar/tool_buttons/works_view_toggle_btn.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const bool _opaqueBackground = bool.fromEnvironment('OPAQUE_BG');

class WindowTitleBar extends ConsumerWidget {
  const WindowTitleBar({
    super.key,
    this.title,
  });

  final Text? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apple = context.appleColors;
    final windowEffect =
        ref.watch(windowEffectProvider).valueOrNull ?? WINDOW_EFFECT_ACRYLIC;
    final showLyricPanel = ref.watch(
      miscUIProvider.select((state) => state.showLyricPanel),
    );
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    final allowTranslucency = Platform.isWindows &&
        !_opaqueBackground &&
        windowEffect != WINDOW_EFFECT_OPAQUE;

    final barBg = showLyricPanel
        ? Colors.transparent
        : apple.titleBarBackgroundFor(
            windowEffect,
            allowTranslucency: allowTranslucency,
          );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: barBg,
        border: showLyricPanel
            ? null
            : Border(
                bottom: BorderSide(color: apple.hairline, width: 0.5),
              ),
      ),
      child: MoveWindow(
        child: SizedBox(
          height: TITLEBAR_HEIGHT,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(width: isNarrow ? 6 : 10),
              const FilterToggleBtn(),
              if (isNarrow) ...[
                const SizedBox(width: 4),
                const Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: GlobalSearchBar(isNarrow: true),
                  ),
                ),
                if (!showLyricPanel) const SizedBox(width: 2),
              ] else ...[
                const Expanded(child: SizedBox.expand()),
                const GlobalSearchBar(isNarrow: false),
                if (!showLyricPanel) const SizedBox(width: 4),
              ],
              const WorksViewToggleBtn(),
              if (Platform.isAndroid || isNarrow) ...[
                const SizedBox(width: 2),
                const LocateTrackBtn(),
              ],
              const SizedBox(width: 2),
              const RefreshBtn(),
              const SizedBox(width: 2),
              const SettingsBtn(),
              SizedBox(width: Platform.isWindows ? 6 : (isNarrow ? 6 : 10)),
              // 最小化/最大化/关闭按钮: Windows 专属
              if (Platform.isWindows)
                const CaptionButtons(buttonHeight: TITLEBAR_HEIGHT),
            ],
          ),
        ),
      ),
    );
  }
}
