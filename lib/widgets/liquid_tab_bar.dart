import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// Ruang di bawah halaman yang ditempati tab bar (0 saat tab bar tersembunyi).
class NavInset extends InheritedWidget {
  final double bottom;
  const NavInset({super.key, required this.bottom, required super.child});

  static double of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<NavInset>()?.bottom ?? 0;

  @override
  bool updateShouldNotify(NavInset old) => bottom != old.bottom;
}

class TabItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool action; // tombol aksi (mis. Keluar): tidak menjadi tab terpilih
  final Color? color;
  const TabItem(this.icon, this.activeIcon, this.label, {this.action = false, this.color});
}

/// Tab bar liquid glass. Tekan lama lalu geser: lensa kaca membesar dan mengikuti jari.
class LiquidTabBar extends StatefulWidget {
  static const double height = 70;
  final List<TabItem> items;
  final int selected;
  final ValueChanged<int> onSelect;

  const LiquidTabBar({super.key, required this.items, required this.selected, required this.onSelect});

  @override
  State<LiquidTabBar> createState() => _LiquidTabBarState();
}

class _LiquidTabBarState extends State<LiquidTabBar> with SingleTickerProviderStateMixin {
  static const double _pad = 6;
  late final AnimationController _anim;
  double _pos = 0;
  double _from = 0;
  double _to = 0;
  bool _dragging = false;
  int _lastIdx = 0;
  double _cellW = 80;

  int get _n => widget.items.length;

  @override
  void initState() {
    super.initState();
    _pos = widget.selected.toDouble();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 380))
      ..addListener(() {
        setState(() => _pos = _from + (_to - _from) * Curves.easeOutCubic.transform(_anim.value));
      });
  }

  @override
  void didUpdateWidget(LiquidTabBar old) {
    super.didUpdateWidget(old);
    if (_pos > _n - 1) _pos = (_n - 1).toDouble();
    if (!_dragging && old.selected != widget.selected) _animateTo(widget.selected.toDouble());
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _animateTo(double t) {
    _from = _pos;
    _to = t;
    _anim.forward(from: 0);
  }

  int _indexAt(double dx) => math.max(0, math.min(_n - 1, ((dx - _pad) / _cellW).floor()));
  double _posAt(double dx) => math.max(0.0, math.min(_n - 1.0, (dx - _pad) / _cellW - 0.5));

  void _startDrag(double dx) {
    _anim.stop();
    HapticFeedback.mediumImpact();
    setState(() {
      _dragging = true;
      _pos = _posAt(dx);
      _lastIdx = _pos.round();
    });
  }

  void _drag(double dx) {
    if (!_dragging) return;
    setState(() => _pos = _posAt(dx));
    final i = _pos.round();
    if (i != _lastIdx) {
      _lastIdx = i;
      HapticFeedback.selectionClick();
    }
  }

  void _endDrag() {
    if (!_dragging) return;
    final i = math.max(0, math.min(_n - 1, _pos.round()));
    setState(() => _dragging = false);
    _commit(i);
  }

  void _commit(int i) {
    if (i < 0 || i >= _n) return;
    if (widget.items[i].action) {
      HapticFeedback.selectionClick();
      _animateTo(widget.selected.toDouble());
      widget.onSelect(i);
      return;
    }
    _animateTo(i.toDouble());
    if (i != widget.selected) {
      HapticFeedback.selectionClick();
      widget.onSelect(i);
    }
  }

  Widget _lens() {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: _dragging ? 1 : 0),
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutBack,
      builder: (context, t, _) {
        final double k = math.max(0.0, math.min(1.0, t));
        final br = BorderRadius.circular(30);
        return Transform.scale(
          scaleX: 1 + 0.14 * t,
          scaleY: 1 + 0.30 * t,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: br,
              boxShadow: [BoxShadow(color: Colors.white.withAlpha((50 * k).round()), blurRadius: 26 * k, spreadRadius: 1)],
            ),
            child: ClipRRect(
              borderRadius: br,
              child: RepaintBoundary(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: br,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withAlpha((64 + 70 * k).round()),
                        Colors.white.withAlpha((22 + 40 * k).round()),
                      ],
                    ),
                    border: Border.all(color: Colors.white.withAlpha((105 + 110 * k).round()), width: 1.2),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _item(int i, bool hi) {
    final it = widget.items[i];
    final base = it.color ?? Colors.white;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            scale: hi ? 1.12 : 1.0,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutBack,
            child: Icon(hi ? it.activeIcon : it.icon, size: 25, color: hi ? base : base.withAlpha(170)),
          ),
          const SizedBox(height: 3),
          Text(
            it.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.ui(size: 10.5, weight: hi ? FontWeight.w800 : FontWeight.w600, color: hi ? base : base.withAlpha(170)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, cons) {
      final w = cons.maxWidth;
      _cellW = (w - 2 * _pad) / _n;
      final int hi = _dragging ? math.max(0, math.min(_n - 1, _pos.round())) : widget.selected;
      final barBr = BorderRadius.circular(LiquidTabBar.height / 2);
      return RepaintBoundary(
        child: SizedBox(
        height: LiquidTabBar.height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: barBr,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: barBr,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xA62F3034), Color(0xC9141517)],
                      ),
                      border: Border.all(color: const Color(0x38FFFFFF), width: 1),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 34,
              right: 34,
              height: 1.2,
              child: const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0x00FFFFFF), Color(0x80FFFFFF), Color(0x00FFFFFF)]),
                  ),
                ),
              ),
            ),
            Positioned(
              left: _pad + _pos * _cellW,
              top: 6,
              width: _cellW,
              height: LiquidTabBar.height - 12,
              child: IgnorePointer(child: _lens()),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(_pad),
                child: IgnorePointer(
                  child: Row(
                    children: [for (var i = 0; i < _n; i++) Expanded(child: _item(i, i == hi))],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => _commit(_indexAt(d.localPosition.dx)),
                onLongPressStart: (d) => _startDrag(d.localPosition.dx),
                onLongPressMoveUpdate: (d) => _drag(d.localPosition.dx),
                onLongPressEnd: (_) => _endDrag(),
                onLongPressCancel: _endDrag,
                onHorizontalDragStart: (d) => _startDrag(d.localPosition.dx),
                onHorizontalDragUpdate: (d) => _drag(d.localPosition.dx),
                onHorizontalDragEnd: (_) => _endDrag(),
                onHorizontalDragCancel: _endDrag,
              ),
            ),
          ],
        ),
      ));
    });
  }
}
