import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:flutter/material.dart';

/// 苹果风格沉浸歌词页空状态 (无播放 / 无歌词 / 读取失败 / 歌词为空)。
class EmptyLyric extends StatelessWidget {
  const EmptyLyric({
    super.key,
    bool haveLyric = false,
    bool readLyric = false,
    bool noAudio = false,
  })  : _haveLyric = haveLyric,
        _readLyric = readLyric,
        _noAudio = noAudio;

  final bool _haveLyric;
  final bool _readLyric;
  final bool _noAudio;

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;

    final (IconData icon, String title, String subtitle) = _noAudio
        ? (
            Icons.music_note_rounded,
            '暂无播放内容',
            '从媒体库选择音轨即可开始收听',
          )
        : !_haveLyric
            ? (
                Icons.lyrics_outlined,
                '暂无歌词',
                '将同名的 .lrc 或 .vtt 文件放入音轨目录即可显示',
              )
            : _readLyric
                ? (
                    Icons.lyrics_outlined,
                    '歌词内容为空',
                    '未解析到有效的时间轴歌词行',
                  )
                : (
                    Icons.error_outline_rounded,
                    '无法读取歌词文件',
                    '请检查歌词文件编码或格式是否正确',
                  );

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: apple.hoverFill,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: apple.hairline, width: 0.5),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 26,
                color: apple.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: apple.textPrimary,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: apple.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
