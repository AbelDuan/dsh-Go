import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// 分屏窄条不是"小屏"，而是把一个正常宽度的窗口推到屏幕外面去。
///
/// HyperOS 的 9:1 分屏里，占 1 的那一侧窗口只有七八十 dp 宽，但它在系统那边仍是"完整大小、
/// 大部分超出屏幕"。按这个真实宽度排版，整页会在七八十 dp 里被挤着重排（侧栏变抽屉、标题换行、
/// 按钮堆叠），而拖动分隔条时宽度连续变化，每跨 600 / 840 一个断点就又重排一次——1 和 9 之间
/// 来回拖就是不停重排（2026-12-15）。
///
/// 这里给页面一个最小逻辑宽度：内容按它排版，超出的部分交给窗口裁掉，于是窄条里看到的是
/// 「正常界面被裁掉右边」，布局本身不动。高于 [minHeight] 才介入——手机横放的矮窗口宽度变窄
/// 本来就该重排，那不是这条护栏的事。
class NarrowPaneGuard extends StatelessWidget {
  const NarrowPaneGuard({super.key, required this.child});

  /// 页面能正常显示的最窄宽度（Material 3 compact 的下界）。
  static const double minWidth = 320;

  /// 低于这个高度视为手机横放：宽度变窄应当重排，不干预。
  static const double minHeight = 480;

  final Widget child;

  /// 这个尺寸算不算"被推出屏幕的窄条"。
  static bool applies(Size size) => size.width < minWidth && size.height >= minHeight;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;
    if (!applies(size)) return child;
    final width = math.max(minWidth, size.width);
    // The horizontal insets belong to the window that is now mostly off screen; keeping them
    // would eat most of the narrowed column, so only the vertical ones survive.
    final data = media.copyWith(
      size: Size(width, size.height),
      padding: media.padding.copyWith(left: 0, right: 0),
      viewPadding: media.viewPadding.copyWith(left: 0, right: 0),
      viewInsets: media.viewInsets.copyWith(left: 0, right: 0),
    );
    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.topLeft,
        minWidth: width,
        maxWidth: width,
        minHeight: size.height,
        maxHeight: size.height,
        child: MediaQuery(data: data, child: child),
      ),
    );
  }
}
