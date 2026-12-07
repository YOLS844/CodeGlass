import 'package:flutter/material.dart';

import '../theme.dart';
import 'glass.dart';

class _AskText extends StatefulWidget {
  final String title;
  final String initial;
  final String hint;
  const _AskText({required this.title, required this.initial, required this.hint});

  @override
  State<_AskText> createState() => _AskTextState();
}

class _AskTextState extends State<_AskText> {
  late final TextEditingController _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.title, style: AppFonts.ui(size: 20, weight: FontWeight.w800)),
        const SizedBox(height: 16),
        GlassField(
          controller: _c,
          autofocus: true,
          hint: widget.hint,
          action: TextInputAction.done,
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: GlassButton(label: 'Batal', filled: false, onPressed: () => Navigator.pop(context))),
            const SizedBox(width: 10),
            Expanded(child: GlassButton(label: 'OK', onPressed: () => Navigator.pop(context, _c.text))),
          ],
        ),
      ],
    );
  }
}

Future<String?> askText(BuildContext context, String title, {String initial = '', String hint = ''}) {
  return showGlassDialog<String>(context, builder: (_) => _AskText(title: title, initial: initial, hint: hint));
}

Future<bool> confirmDialog(BuildContext context, String title, String body, {String ok = 'Ya', bool danger = false}) async {
  final r = await showGlassDialog<bool>(
    context,
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppFonts.ui(size: 20, weight: FontWeight.w800)),
        const SizedBox(height: 10),
        Text(body, style: AppFonts.ui(size: 14, color: Colors.white70, height: 1.45)),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: GlassButton(label: 'Batal', filled: false, onPressed: () => Navigator.pop(ctx, false))),
            const SizedBox(width: 10),
            Expanded(
              child: GlassButton(
                label: ok,
                color: danger ? AppColors.danger : null,
                onPressed: () => Navigator.pop(ctx, true),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Penjelasan izin akses file HP. Mengembalikan true jika pengguna setuju.
Future<bool?> permissionDialog(BuildContext context) {
  return showGlassDialog<bool>(
    context,
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [AppColors.accent, AppColors.accent2]),
          ),
          child: const Icon(Icons.folder_special_rounded, size: 28),
        ),
        const SizedBox(height: 16),
        Text('Izinkan akses file HP', style: AppFonts.ui(size: 20, weight: FontWeight.w800)),
        const SizedBox(height: 10),
        Text(
          'CodeGlass menyimpan file proyekmu di folder CodeGlass/Proyek pada penyimpanan HP, '
          'jadi tidak hilang dan bisa dibuka dari aplikasi File.\n\n'
          'Di Android 11+ kamu akan diarahkan ke halaman "Akses semua file" — aktifkan untuk CodeGlass.',
          style: AppFonts.ui(size: 13.5, color: Colors.white70, height: 1.5),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: GlassButton(label: 'Nanti', filled: false, onPressed: () => Navigator.pop(ctx, false))),
            const SizedBox(width: 10),
            Expanded(child: GlassButton(label: 'Izinkan', onPressed: () => Navigator.pop(ctx, true))),
          ],
        ),
      ],
    ),
  );
}
