import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:flutter/material.dart';

/// 空列表占位: 精致圆润图标 + 中文提示文案。
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const EmptyState({
    super.key,
    this.icon = Icons.music_note_rounded,
    this.message = '暂无内容',
  });

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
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
                size: 28,
                color: apple.textTertiary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: apple.textSecondary,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
