import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../app_state.dart';
import '../services/actions.dart';
import '../services/settings.dart';
import '../services/storage_access.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/liquid_tab_bar.dart';
import 'projects.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Directory> _recent = [];
  int _total = 0;

  @override
  void initState() {
    super.initState();
    AppState.instance.fsRev.addListener(_load);
    AppSettings.instance.addListener(_refresh);
    _load();
  }

  @override
  void dispose() {
    AppState.instance.fsRev.removeListener(_load);
    AppSettings.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    final l = await ProjectStore.list();
    final withTime = <MapEntry<Directory, DateTime>>[];
    for (final d in l) {
      try {
        withTime.add(MapEntry(d, d.statSync().modified));
      } catch (_) {
        withTime.add(MapEntry(d, DateTime.fromMillisecondsSinceEpoch(0)));
      }
    }
    withTime.sort((a, b) => b.value.compareTo(a.value));
    if (!mounted) return;
    setState(() {
      _total = l.length;
      _recent = withTime.take(4).map((e) => e.key).toList();
    });
  }

  Widget _tile(IconData icon, Color c, String title, String sub, VoidCallback onTap) {
    return Expanded(
      child: GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: c.withAlpha(44), shape: BoxShape.circle),
              child: Icon(icon, color: c),
            ),
            const SizedBox(height: 14),
            Text(title, style: AppFonts.ui(size: 15, weight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppFonts.ui(size: 12, color: AppColors.dim)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nav = NavInset.of(context);
    final app = AppState.instance;
    final s = AppSettings.instance;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, 14, 20, nav + 16),
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [AppColors.accent, AppColors.accent2]),
                  ),
                  child: const Icon(Icons.data_object_rounded, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CodeGlass', style: AppFonts.ui(size: 28, weight: FontWeight.w800, letterSpacing: -0.5)),
                      Text('Mini IDE liquid glass', style: AppFonts.ui(size: 12.5, color: AppColors.dim)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            GlassCard(
              tone: GlassTone.accent,
              radius: 28,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.smart_toy_rounded, size: 22),
                    const SizedBox(width: 8),
                    Text('Asisten AI', style: AppFonts.ui(size: 13, weight: FontWeight.w800)),
                  ]),
                  const SizedBox(height: 10),
                  Text('Ceritakan proyek yang kamu mau, AI yang membuatnya.',
                      style: AppFonts.ui(size: 19, weight: FontWeight.w800, height: 1.25)),
                  const SizedBox(height: 14),
                  GlassButton(
                    label: 'Mulai bikin proyek',
                    icon: Icons.auto_awesome_rounded,
                    filled: false,
                    onPressed: () => app.setTab(2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(children: [
              _tile(Icons.add_rounded, AppColors.cyan, 'Proyek Baru', 'Website, Node, Python', () => ProjectActions.create(context)),
              const SizedBox(width: 12),
              _tile(Icons.file_open_rounded, AppColors.ok, 'Impor ZIP', 'Dari file HP', () => ProjectActions.importZip(context)),
            ]),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(child: Text('Terbaru', style: AppFonts.ui(size: 18, weight: FontWeight.w800))),
                if (_total > 0)
                  TextButton(onPressed: () => app.setTab(1), child: Text('Semua ($_total)', style: AppFonts.ui(size: 13, weight: FontWeight.w700))),
              ],
            ),
            const SizedBox(height: 6),
            if (_recent.isEmpty)
              GlassCard(
                child: Text('Belum ada proyek. Buat satu untuk memulai.',
                    style: AppFonts.ui(size: 13.5, color: Colors.white70)),
              )
            else
              for (final d in _recent)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _recentCard(d),
                ),
            if (!s.useShared) ...[
              const SizedBox(height: 14),
              GlassCard(
                tone: GlassTone.charcoal,
                radius: 22,
                onTap: () => StorageAccess.promptAndRequest(context),
                child: Row(
                  children: [
                    const Icon(Icons.folder_off_rounded, color: AppColors.warn),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Izinkan akses file HP', style: AppFonts.ui(size: 14, weight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(ProjectStore.locationLabel(),
                              maxLines: 2, overflow: TextOverflow.ellipsis, style: AppFonts.ui(size: 11.5, color: AppColors.dim)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _recentCard(Directory d) {
    final kind = ProjectStore.kindOf(d);
    final c = kindColor(kind);
    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () => AppState.instance.open(d),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: c.withAlpha(40), shape: BoxShape.circle),
            child: Icon(kindIcon(kind), color: c, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.basename(d.path), overflow: TextOverflow.ellipsis, style: AppFonts.ui(size: 15, weight: FontWeight.w800)),
                Text('$kind · ${ProjectStore.fileCount(d)} file', style: AppFonts.ui(size: 12, color: AppColors.dim)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Colors.white54),
        ],
      ),
    );
  }
}
