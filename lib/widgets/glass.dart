import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Latar belakang abu-hitam statis dengan kilau lembut (tanpa animasi supaya tetap ringan).
class LiquidBackground extends StatelessWidget {
  final Widget child;
  const LiquidBackground({super.key, required this.child});

  static Widget _glow(Alignment a, double size, int alpha) => Align(
        alignment: a,
        child: IgnorePointer(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [Colors.white.withAlpha(alpha), Colors.white.withAlpha(0)]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0D0E10), Color(0xFF131416), Color(0xFF0E0F11)],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: RepaintBoundary(
            child: Stack(
              children: [
                _glow(const Alignment(-1.1, -0.9), 420, 20),
                _glow(const Alignment(1.2, 0.7), 460, 14),
              ],
            ),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

/// Nuansa kaca: light (putih bening), charcoal (hitam keabu-abuan), navy (grafit gelap), accent (abu terang).
enum GlassTone { light, charcoal, navy, accent }

class _Spec {
  final List<Color> colors;
  final Color border;
  const _Spec(this.colors, this.border);
}

_Spec _spec(GlassTone t) {
  switch (t) {
    case GlassTone.light:
      return const _Spec([Color(0x2EFFFFFF), Color(0x0AFFFFFF)], Color(0x38FFFFFF));
    case GlassTone.charcoal:
      return const _Spec([Color(0xEE2A2B2F), Color(0xF2131416)], Color(0x2EFFFFFF));
    case GlassTone.navy:
      return const _Spec([Color(0xF0232428), Color(0xF5121315)], Color(0x33FFFFFF));
    case GlassTone.accent:
      return const _Spec([Color(0xD0585A61), Color(0xC0393B40)], Color(0x4DFFFFFF));
  }
}

/// Kartu liquid glass: gradien tembus pandang + kilau + garis tepi + efek tekan halus.
/// [blur] > 0 memakai blur latar sungguhan (dipakai hanya di sheet/dialog/bar agar tetap mulus).
class GlassCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;
  final GlassTone tone;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.blur = 0,
    this.tone = GlassTone.light,
    this.onTap,
    this.onLongPress,
  });

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final br = BorderRadius.circular(w.radius);
    final s = _spec(w.tone);
    final tappable = w.onTap != null || w.onLongPress != null;
    Widget content = Padding(padding: w.padding, child: w.child);
    if (tappable) {
      content = Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: br,
          onTap: w.onTap,
          onLongPress: w.onLongPress,
          onHighlightChanged: (v) {
            if (_down != v && mounted) setState(() => _down = v);
          },
          child: content,
        ),
      );
    }
    Widget body = Stack(
      fit: StackFit.passthrough,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: br,
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: s.colors),
            border: Border.all(color: s.border, width: 1),
          ),
          child: content,
        ),
        // Kilau kaca di bagian atas.
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: br,
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.45],
                  colors: [Color(0x16FFFFFF), Color(0x00FFFFFF)],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: w.radius * 0.7,
          right: w.radius * 0.7,
          height: 1.2,
          child: const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Color(0x00FFFFFF), Color(0x80FFFFFF), Color(0x00FFFFFF)]),
              ),
            ),
          ),
        ),
      ],
    );
    if (w.blur > 0) {
      body = BackdropFilter(filter: ImageFilter.blur(sigmaX: w.blur, sigmaY: w.blur), child: body);
    }
    Widget out = RepaintBoundary(child: ClipRRect(borderRadius: br, child: body));
    if (tappable) {
      out = AnimatedScale(
        scale: _down ? 0.975 : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: out,
      );
    }
    return out;
  }
}

/// Kolom input bergaya kaca hitam keabu-abuan.
class GlassField extends StatelessWidget {
  final TextEditingController controller;
  final String? hint;
  final String? label;
  final IconData? icon;
  final Widget? suffix;
  final bool obscure;
  final bool autofocus;
  final bool mono;
  final int maxLines;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboard;
  final TextInputAction? action;

  const GlassField({
    super.key,
    required this.controller,
    this.hint,
    this.label,
    this.icon,
    this.suffix,
    this.obscure = false,
    this.autofocus = false,
    this.mono = false,
    this.maxLines = 1,
    this.onSubmitted,
    this.onChanged,
    this.keyboard,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final style = mono ? AppFonts.code(size: 13.5, height: 1.3) : AppFonts.ui(size: 15, weight: FontWeight.w600);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null)
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 6),
            child: Text(label!, style: AppFonts.ui(size: 12, weight: FontWeight.w700, color: AppColors.dim)),
          ),
        GlassCard(
          tone: GlassTone.charcoal,
          radius: 18,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              if (icon != null) ...[Icon(icon, size: 20, color: Colors.white60), const SizedBox(width: 10)],
              Expanded(
                child: TextField(
                  controller: controller,
                  autofocus: autofocus,
                  obscureText: obscure,
                  maxLines: obscure ? 1 : maxLines,
                  textInputAction: action,
                  onSubmitted: onSubmitted,
                  onChanged: onChanged,
                  keyboardType: keyboard,
                  autocorrect: false,
                  enableSuggestions: !obscure && !mono,
                  cursorColor: Colors.white,
                  style: style,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
                    hintText: hint,
                    hintStyle: style.copyWith(color: Colors.white38),
                  ),
                ),
              ),
              if (suffix != null) suffix!,
            ],
          ),
        ),
      ],
    );
  }
}

/// Tombol kaca berbentuk pil. [filled] = gradien abu terang, selain itu kaca bening.
class GlassButton extends StatefulWidget {
  final String? label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool filled;
  final bool expand;
  final Color? color;
  final double height;

  const GlassButton({
    super.key,
    this.label,
    this.icon,
    required this.onPressed,
    this.filled = true,
    this.expand = false,
    this.color,
    this.height = 48,
  });

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final c1 = w.color ?? AppColors.accent;
    final c2 = w.color != null ? Color.lerp(w.color, const Color(0xFF0D0E10), 0.35)! : AppColors.accent2;
    final colors = w.filled
        ? [c1.withAlpha(235), c2.withAlpha(215)]
        : [Colors.white.withAlpha(34), Colors.white.withAlpha(10)];
    final fg = w.filled ? Colors.white : (w.color ?? Colors.white);
    final br = BorderRadius.circular(w.height / 2);
    return AnimatedScale(
      scale: _down && w.onPressed != null ? 0.96 : 1.0,
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOutCubic,
      child: Opacity(
        opacity: w.onPressed == null ? 0.5 : 1,
        child: RepaintBoundary(
          child: ClipRRect(
            borderRadius: br,
            child: Material(
              type: MaterialType.transparency,
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: br,
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
                  border: Border.all(color: Colors.white.withAlpha(w.filled ? 90 : 50), width: 1),
                ),
                child: InkWell(
                  borderRadius: br,
                  onTap: w.onPressed,
                  onHighlightChanged: (v) {
                    if (_down != v && mounted) setState(() => _down = v);
                  },
                  child: SizedBox(
                    height: w.height,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: w.label == null ? 14 : 20),
                      child: Row(
                        mainAxisSize: w.expand ? MainAxisSize.max : MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (w.icon != null) Icon(w.icon, size: 20, color: fg),
                          if (w.icon != null && w.label != null) const SizedBox(width: 8),
                          if (w.label != null)
                            Flexible(
                              child: Text(
                                w.label!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppFonts.ui(size: 14.5, weight: FontWeight.w800, color: fg),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Baris menu di dalam sheet/dialog kaca.
class GlassTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? color;
  final VoidCallback onTap;

  const GlassTile({super.key, required this.icon, required this.title, this.subtitle, this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = color ?? Colors.white;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: c.withAlpha(34), shape: BoxShape.circle),
                child: Icon(icon, size: 21, color: c),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppFonts.ui(size: 15, weight: FontWeight.w700, color: c)),
                    if (subtitle != null)
                      Text(subtitle!, style: AppFonts.ui(size: 12, weight: FontWeight.w500, color: AppColors.dim)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet kaca (gradien abu gelap) untuk form seperti "Proyek Baru".
Future<T?> showGlassSheet<T>(BuildContext context, {required WidgetBuilder builder}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: Colors.black87,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(10, 0, 10, 10 + MediaQuery.of(ctx).viewInsets.bottom),
      child: GlassCard(
        tone: GlassTone.navy,
        radius: 32,
        blur: 24,
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: Material(
          type: MaterialType.transparency,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(3)),
                  ),
                ),
                builder(ctx),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Dialog kaca (menggantikan AlertDialog biasa).
Future<T?> showGlassDialog<T>(BuildContext context, {required WidgetBuilder builder}) {
  return showDialog<T>(
    context: context,
    barrierColor: Colors.black54,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: GlassCard(
        tone: GlassTone.navy,
        radius: 30,
        blur: 24,
        padding: const EdgeInsets.all(22),
        child: Material(type: MaterialType.transparency, child: builder(ctx)),
      ),
    ),
  );
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}
