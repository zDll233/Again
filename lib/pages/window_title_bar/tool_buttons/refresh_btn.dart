import 'package:again/services/database/database_providers.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 刷新音声库按钮 (标题栏)。
class RefreshBtn extends ConsumerStatefulWidget {
  const RefreshBtn({
    super.key,
    this.buttonWidth = 34.0,
    this.buttonHeight = 34.0,
  });

  final double buttonWidth;
  final double buttonHeight;

  @override
  ConsumerState<RefreshBtn> createState() => _RefreshBtnState();
}

class _RefreshBtnState extends ConsumerState<RefreshBtn> {
  bool _updating = false;

  Future<void> _onUpdatePressed() async {
    if (_updating) return;
    setState(() => _updating = true);
    try {
      await ref.read(dbNotifierProvider).onUpdatePressed();
    } finally {
      if (mounted) {
        setState(() => _updating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: _onUpdatePressed,
      style: IconButton.styleFrom(
        hoverColor: apple.hoverFill,
        highlightColor: apple.selectedFill,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      iconSize: 19,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(
        width: widget.buttonWidth,
        height: widget.buttonHeight,
      ),
      tooltip: '刷新音声库',
      icon: _updating
          ? SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: scheme.primary,
              ),
            )
          : Icon(
              Icons.refresh_rounded,
              color: apple.textSecondary,
            ),
    );
  }
}
