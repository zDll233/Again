import 'package:again/services/audio/audio_providers.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/text_settings.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const double _kDefaultTimeFontSize = 11.5;

TextStyle _buildTimeStyle(
  BuildContext context,
  TextSettings? ts, {
  double? overrideFontSize,
  bool isPlaceholder = false,
}) {
  final apple = context.appleColors;
  final scheme = Theme.of(context).colorScheme;
  final themeHue = resolveThemeHueSource(scheme, kDefaultThemeSeed);
  const defaultSettings = TextSettings();
  final hasCustomSize =
      ts != null && ts.progressTextSize != defaultSettings.progressTextSize;
  final fontSize = hasCustomSize
      ? ts.progressTextSize
      : (overrideFontSize ?? _kDefaultTimeFontSize);
  final color = isPlaceholder
      ? apple.textTertiary
      : (ts?.progressTextColor?.resolve(apple.textSecondary, themeHue) ??
          apple.textSecondary);

  return (Theme.of(context).textTheme.labelSmall ?? const TextStyle()).copyWith(
    fontSize: fontSize,
    fontWeight: ts != null && ts.progressTextWeight != 400
        ? fontWeightFor(ts.progressTextWeight)
        : FontWeight.w500,
    color: color,
    height: 1.0,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

/// 播放进度时间 (当前播放位置)。
class PositionTimeText extends ConsumerWidget {
  const PositionTimeText({
    super.key,
    this.fontSize,
    this.showPlaceholder = false,
  });

  final double? fontSize;
  final bool showPlaceholder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final position = ref.watch(audioProvider.select((state) => state.position));
    final duration = ref.watch(audioProvider.select((state) => state.duration));
    final ts = ref.watch(textSettingsProvider).valueOrNull;
    final raw = getTimeText(position);
    final isEmpty = raw.isEmpty;
    final display = isEmpty
        ? (showPlaceholder ? (duration != Duration.zero ? '00:00' : '--:--') : '')
        : raw;

    return Text(
      display,
      maxLines: 1,
      softWrap: false,
      style: _buildTimeStyle(
        context,
        ts,
        overrideFontSize: fontSize,
        isPlaceholder: isEmpty && duration == Duration.zero,
      ),
    );
  }
}

/// 播放总时长。
class DurationTimeText extends ConsumerWidget {
  const DurationTimeText({
    super.key,
    this.fontSize,
    this.showPlaceholder = false,
  });

  final double? fontSize;
  final bool showPlaceholder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duration = ref.watch(audioProvider.select((state) => state.duration));
    final ts = ref.watch(textSettingsProvider).valueOrNull;
    final raw = getTimeText(duration);
    final isEmpty = raw.isEmpty;
    final display = isEmpty ? (showPlaceholder ? '--:--' : '') : raw;

    return Text(
      display,
      maxLines: 1,
      softWrap: false,
      style: _buildTimeStyle(
        context,
        ts,
        overrideFontSize: fontSize,
        isPlaceholder: isEmpty,
      ),
    );
  }
}

String getTimeText(Duration duration) {
  if (duration == Duration.zero) return '';
  return formatDuration(duration);
}

/// Formats durations like a media player: `mm:ss` below one hour and
/// `h:mm:ss` once an hour boundary is reached.
String formatDuration(Duration duration) {
  final negative = duration.isNegative;
  final totalSeconds = duration.inSeconds.abs();
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final prefix = negative ? '-' : '';

  String twoDigits(int value) => value.toString().padLeft(2, '0');

  if (hours > 0) {
    return '$prefix$hours:${twoDigits(minutes)}:${twoDigits(seconds)}';
  }
  return '$prefix${twoDigits(minutes)}:${twoDigits(seconds)}';
}

/// "当前 / 总时长" 合并文本。
class TimeDisplay extends ConsumerWidget {
  const TimeDisplay({super.key, this.fontSize});

  final double? fontSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duration = ref.watch(audioProvider.select((state) => state.duration));
    final position = ref.watch(audioProvider.select((state) => state.position));
    final ts = ref.watch(textSettingsProvider).valueOrNull;
    return Align(
      alignment: Alignment.center,
      child: Text(
        getTimeDisplayText(position, duration),
        maxLines: 1,
        softWrap: false,
        style: _buildTimeStyle(context, ts, overrideFontSize: fontSize),
      ),
    );
  }
}

String getTimeDisplayText(Duration position, Duration duration) {
  if (position != Duration.zero) {
    return '${getTimeText(position)} / ${getTimeText(duration)}';
  } else if (duration != Duration.zero) {
    return getTimeText(duration);
  } else {
    return '';
  }
}
