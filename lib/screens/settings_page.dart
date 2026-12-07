import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/liquid_tab_bar.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  int _rating = 0;
  final _review = TextEditingController();
  final List<Map<String, dynamic>> _reviews = [];

  @override
  void dispose() { _review.dispose(); super.dispose(); }

  Future<void> _telegram() async {
    final uri = Uri.parse('https://t.me/GupongVuck');
    try { await launchUrl(uri, mode: LaunchMode.externalApplication); }
    catch (_) { if (mounted) toast(context, 'Tidak dapat membuka Telegram'); }
  }

  @override
  Widget build(BuildContext context) {
    final nav = NavInset.of(context);
    return Scaffold(backgroundColor: Colors.transparent, body: SafeArea(bottom: false, child: ListView(padding: EdgeInsets.fromLTRB(20, 16, 20, nav + 22), children: [
      Text('Pengaturan', style: AppFonts.ui(size: 30, weight: FontWeight.w800, letterSpacing: -0.5)),
      const SizedBox(height: 16),
      GlassCard(radius: 26, padding: const EdgeInsets.all(18), child: Row(children: [
        ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.asset('assets/codeglass_icon.png', width: 66, height: 66, fit: BoxFit.cover)),
        const SizedBox(width: 14), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('CodeGlass', style: AppFonts.ui(size: 19, weight: FontWeight.w800)), const SizedBox(height: 4), Text('Version 1.2.0 · Liquid Glass IDE', style: AppFonts.ui(size: 12, color: AppColors.dim))])),
      ])),
      const SizedBox(height: 14),
      GlassTile(icon: Icons.send_rounded, title: 'Kendala & bantuan Telegram', subtitle: 'Hubungi @GupongVuck', color: const Color(0xFF55BCEB), onTap: _telegram),
      const SizedBox(height: 18),
      Text('Beri ulasan', style: AppFonts.ui(size: 18, weight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text('Beri rating dan tulis saran untuk pengembangan CodeGlass.', style: AppFonts.ui(size: 12.5, color: AppColors.dim)),
      const SizedBox(height: 10),
      GlassCard(radius: 22, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(5, (i) => IconButton(onPressed: () => setState(() => _rating = i + 1), icon: Icon(i < _rating ? Icons.star_rounded : Icons.star_outline_rounded, color: const Color(0xFFFFC857), size: 30)))),
        TextField(controller: _review, onChanged: (_) => setState(() {}), minLines: 2, maxLines: 4, style: AppFonts.ui(size: 13.5), decoration: InputDecoration(hintText: 'Tulis ulasan atau saran…', hintStyle: AppFonts.ui(size: 13, color: AppColors.dim), filled: true, fillColor: Colors.black.withAlpha(35), border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))),
        const SizedBox(height: 12),
        GlassButton(label: 'Kirim ulasan', icon: Icons.send_rounded, expand: true, onPressed: _rating == 0 || _review.text.trim().isEmpty ? null : () { setState(() { _reviews.insert(0, {'rating': _rating, 'text': _review.text.trim()}); _review.clear(); _rating = 0; }); toast(context, 'Ulasan ditambahkan di perangkat ini'); }),
      ])),
      const SizedBox(height: 10),
      if (_reviews.isNotEmpty) ...[
        Text('Ulasan di perangkat ini', style: AppFonts.ui(size: 15, weight: FontWeight.w800)),
        const SizedBox(height: 8),
        for (final r in _reviews) Padding(padding: const EdgeInsets.only(bottom: 8), child: GlassCard(radius: 18, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [for (var i = 0; i < (r['rating'] as int); i++) const Icon(Icons.star_rounded, size: 16, color: Color(0xFFFFC857))]), const SizedBox(height: 5), Text(r['text'] as String, style: AppFonts.ui(size: 13.5))]))),
      ],
      const SizedBox(height: 12),
      Text('Catatan: ulasan saat ini hanya tersimpan selama halaman terbuka di perangkat ini. Agar ulasan terlihat oleh semua pengguna, diperlukan backend/database ulasan bersama.', style: AppFonts.ui(size: 11.5, color: AppColors.dim, height: 1.45)),
    ])));
  }
}
