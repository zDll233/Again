import 'dart:math' as math;

import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 顶栏折叠式全局搜索组件 (macOS Finder 风格):
/// - 默认折叠为顶栏右侧工具区中的低存在感放大镜图标;
/// - 点击图标或按 Ctrl+K / Cmd+K 丝滑展开为紧凑搜索胶囊并自动聚焦;
/// - 实时更新 [globalSearchQueryProvider] 过滤作品与音轨;
/// - 失焦且关键词为空时自动收回; 有关键词时保持展开防忘记过滤;
/// - Esc 键先清空关键词, 为空时失焦并收起; 点击关闭钮清空、失焦并收起;
/// - 歌词页打开时自动隐藏。
class GlobalSearchBar extends ConsumerStatefulWidget {
  const GlobalSearchBar({
    super.key,
    this.isNarrow = false,
    this.onExpandedChanged,
  });

  final bool isNarrow;
  final ValueChanged<bool>? onExpandedChanged;

  @override
  ConsumerState<GlobalSearchBar> createState() => _GlobalSearchBarState();
}

class _GlobalSearchBarState extends ConsumerState<GlobalSearchBar> {
  static const double _wideExpandedWidth = 228.0;
  static const double _collapsedSize = 32.0;

  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _expanded = false;
  bool _focused = false;
  bool _hovered = false;
  late bool _lastReportedExpanded;

  @override
  void initState() {
    super.initState();
    final initialQuery = ref.read(globalSearchQueryProvider);
    _controller = TextEditingController(text: initialQuery);
    _expanded = initialQuery.isNotEmpty;
    _lastReportedExpanded = _expanded;
    _focusNode = FocusNode(onKeyEvent: _handleKeyEvent)
      ..addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  void _notifyExpandedIfNeeded(bool expanded) {
    if (_lastReportedExpanded == expanded) return;
    _lastReportedExpanded = expanded;
    widget.onExpandedChanged?.call(expanded);
  }

  void _openSearch() {
    if (!mounted) return;
    if (!_expanded) {
      setState(() => _expanded = true);
    }
    _notifyExpandedIfNeeded(true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusAndSelectAll();
    });
  }

  void _focusAndSelectAll() {
    if (!mounted) return;
    if (ref.read(miscUIProvider).showLyricPanel) return;
    _focusNode.requestFocus();
    if (_controller.text.isNotEmpty) {
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    }
  }

  void _collapseAndUnfocus() {
    _focusNode.unfocus();
    if (mounted && (_expanded || _focused || _hovered)) {
      setState(() {
        _expanded = false;
        _focused = false;
        _hovered = false;
      });
    }
    _notifyExpandedIfNeeded(false);
  }

  void _clearAndCollapse() {
    _controller.clear();
    ref.read(globalSearchQueryProvider.notifier).state = '';
    _collapseAndUnfocus();
  }

  void _onFocusChanged() {
    if (!mounted) return;
    final hasFocus = _focusNode.hasFocus;
    if (!hasFocus) {
      final query = ref.read(globalSearchQueryProvider);
      if (query.trim().isEmpty) {
        if (query.isNotEmpty || _controller.text.isNotEmpty) {
          _controller.clear();
          ref.read(globalSearchQueryProvider.notifier).state = '';
        }
        setState(() {
          _focused = false;
          _expanded = false;
          _hovered = false;
        });
        _notifyExpandedIfNeeded(false);
        return;
      }
    }
    if (_focused != hasFocus) {
      setState(() => _focused = hasFocus);
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      if (_controller.text.isNotEmpty) {
        _controller.clear();
        ref.read(globalSearchQueryProvider.notifier).state = '';
      } else {
        _collapseAndUnfocus();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Widget _buildCollapsedButton({required AppleColors apple}) {
    return IconButton(
      key: const Key('global_search_toggle_btn'),
      onPressed: _openSearch,
      style: IconButton.styleFrom(
        fixedSize: const Size(_collapsedSize, _collapsedSize),
        minimumSize: const Size(_collapsedSize, _collapsedSize),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        hoverColor: apple.hoverFill,
        highlightColor: apple.selectedFill,
      ),
      iconSize: 18,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(
        width: _collapsedSize,
        height: _collapsedSize,
      ),
      tooltip: '搜索 (Ctrl+K)',
      icon: Icon(
        Icons.search_rounded,
        size: 18,
        color: apple.textSecondary,
      ),
    );
  }

  Widget _buildExpandedField({
    required double width,
    required bool hasQuery,
    required ColorScheme scheme,
    required AppleColors apple,
  }) {
    final fillColor = _focused
        ? apple.elevated.withValues(alpha: apple.isDark ? 0.90 : 0.96)
        : (_hovered ? apple.selectedFill : apple.hoverFill);
    final borderColor = _focused
        ? scheme.primary.withValues(alpha: 0.62)
        : (hasQuery
            ? scheme.primary.withValues(alpha: 0.42)
            : apple.hairline);
    final borderWidth = _focused ? 1.0 : (hasQuery ? 0.8 : 0.5);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        width: width,
        height: widget.isNarrow ? 32 : 30,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: borderColor,
            width: borderWidth,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.search_rounded,
              size: 15,
              color: _focused || hasQuery ? scheme.primary : apple.textTertiary,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                onChanged: (value) {
                  ref.read(globalSearchQueryProvider.notifier).state = value;
                },
                textInputAction: TextInputAction.search,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w400,
                  color: apple.textPrimary,
                  height: 1.2,
                ),
                cursorColor: scheme.primary,
                cursorWidth: 1.5,
                decoration: InputDecoration(
                  hintText: '搜索...',
                  hintStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: apple.textTertiary,
                    height: 1.2,
                  ),
                  isCollapsed: true,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 5),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Tooltip(
              message: hasQuery ? '清除搜索并收起' : '收起搜索',
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  key: const Key('global_search_close_btn'),
                  canRequestFocus: false,
                  onTap: _clearAndCollapse,
                  borderRadius: BorderRadius.circular(999),
                  hoverColor: apple.selectedFill,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: hasQuery ? apple.selectedFill : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.close_rounded,
                      size: 12.5,
                      color: apple.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 始终监听 Ctrl+K / Cmd+K (即使当前正从歌词页切回)
    ref.listen<int>(globalSearchFocusRequestProvider, (prev, next) {
      if (prev != next) {
        _openSearch();
      }
    });

    ref.listen<String>(globalSearchQueryProvider, (prev, next) {
      if (next.isNotEmpty) {
        _notifyExpandedIfNeeded(true);
      } else if (!_focusNode.hasFocus) {
        if (_expanded && mounted) {
          setState(() {
            _expanded = false;
            _hovered = false;
          });
        }
        _notifyExpandedIfNeeded(false);
      }
    });

    final showLyricPanel = ref.watch(
      miscUIProvider.select((state) => state.showLyricPanel),
    );
    if (showLyricPanel) return const SizedBox.shrink();

    final query = ref.watch(globalSearchQueryProvider);
    if (_controller.text != query) {
      _controller.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }

    final isExpanded = _expanded || query.isNotEmpty;
    final scheme = Theme.of(context).colorScheme;
    final apple = context.appleColors;

    return LayoutBuilder(
      builder: (context, constraints) {
        final expandedWidth = widget.isNarrow
            ? (constraints.hasBoundedWidth
                ? constraints.maxWidth
                : _wideExpandedWidth)
            : (constraints.hasBoundedWidth
                ? math.min(_wideExpandedWidth, constraints.maxWidth)
                : _wideExpandedWidth);

        return AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.centerRight,
          clipBehavior: Clip.hardEdge,
          child: isExpanded
              ? _buildExpandedField(
                  width: expandedWidth,
                  hasQuery: query.isNotEmpty,
                  scheme: scheme,
                  apple: apple,
                )
              : _buildCollapsedButton(apple: apple),
        );
      },
    );
  }
}
