import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../app_state.dart';
import '../services/actions.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/liquid_tab_bar.dart';
import 'project.dart';

IconData kindIcon(String k) {
  switch (k) {
    case 'Website':
      return Icons.language_rounded;
    case 'Node.js':
      return Icons.hub_rounded;
    case 'Python':
      return Icons.terminal_rounded;
    default:
      return Icons.javascript_rounded;
  }
}

Color kindColor(String k) {
  switch (k) {
    case 'Website':
      return const Color(0xFF4FC3F7);
    case 'Node.js':
      return const Color(0xFF8BE9A8);
    case 'Python':
      return const Color(0xFFFFCB6B);
    default:
      return const Color(0xFFFFD54F);
  }
}

/// Isi tab "Proyek": daftar proyek, atau editor bila ada proyek yang dibuka.
class ProjectsTab extends StatelessWidget {
  const ProjectsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppState.instance;
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final d = app.openProject;
        if (d != null) return ProjectScreen(key: ValueKey(d.path), dir: d);
        return const ProjectListPage();
      },
    );
  }
}

class ProjectListPage extends StatefulWidget {
  const ProjectListPage({super.key});

  @override
  State<ProjectListPage> createState() => _ProjectListPageState();
}

class _ProjectListPageState extends State<ProjectListPage> {
  List<Directory> _projects = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    AppState.instance.fsRev.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    AppState.instance.fsRev.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final l = await ProjectStore.list();
    if (!mounted) return;
    setState(() {
      _projects = l;
      _loading = false;
    });
  }

  void _menu(Directory d) {
    showGlassSheet<void>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Text(p.basename(d.path), style: AppFonts.ui(size: 18, weight: FontWeight.w800)),
          ),
          GlassTile(
            icon: Icons.folder_open_rounded,
            title: 'Buka proyek',
            color: AppColors.cyan,
            onTap: () {
              Navigator.pop(ctx);
              AppState.instance.open(d);
            },
          ),
          GlassTile(
            icon: Icons.ios_share_rounded,
            title: 'Ekspor ZIP',
            color: AppColors.ok,
            onTap: () {
              Navigator.pop(ctx);
              ProjectActions.exportZip(context, d);
            },
          ),
          GlassTile(
            icon: Icons.delete_rounded,
            title: 'Hapus',
            color: AppColors.danger,
            onTap: () {
              Navigator.pop(ctx);
              ProjectActions.delete(context, d);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nav = NavInset.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
              child: Row(
                children: [
                  Text('Proyek', style: AppFonts.ui(size: 30, weight: FontWeight.w800, letterSpacing: -0.5)),
                  const SizedBox(width: 10),
                  if (!_loading)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(color: Colors.white.withAlpha(30), borderRadius: BorderRadius.circular(20)),
                      child: Text('${_projects.length}', style: AppFonts.ui(size: 13, weight: FontWeight.w800)),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(ProjectStore.locationLabel(),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: AppFonts.ui(size: 11.5, color: AppColors.dim)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: GlassButton(
                      label: 'Proyek Baru',
                      icon: Icons.add_rounded,
                      expand: true,
                      onPressed: () => ProjectActions.create(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GlassButton(
                    label: 'Impor ZIP',
                    icon: Icons.file_open_rounded,
                    filled: false,
                    onPressed: () => ProjectActions.importZip(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _projects.isEmpty
                      ? _empty()
                      : ListView.separated(
                          padding: EdgeInsets.fromLTRB(16, 4, 16, nav + 16),
                          itemCount: _projects.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (_, i) => _card(_projects[i]),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty() => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.auto_awesome_rounded, size: 40),
                const SizedBox(height: 12),
                Text('Belum ada proyek', style: AppFonts.ui(size: 18, weight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(
                  'Buat proyek baru, impor dari file ZIP, atau minta Asisten AI membuatkannya.',
                  textAlign: TextAlign.center,
                  style: AppFonts.ui(size: 13, color: Colors.white70, height: 1.45),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _card(Directory d) {
    final kind = ProjectStore.kindOf(d);
    final c = kindColor(kind);
    return GlassCard(
      onTap: () => AppState.instance.open(d),
      onLongPress: () => _menu(d),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: c.withAlpha(40), shape: BoxShape.circle, border: Border.all(color: c.withAlpha(120))),
            child: Icon(kindIcon(kind), color: c),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.basename(d.path),
                    overflow: TextOverflow.ellipsis, style: AppFonts.ui(size: 16, weight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('$kind · ${ProjectStore.fileCount(d)} file', style: AppFonts.ui(size: 12, color: AppColors.dim)),
              ],
            ),
          ),
          IconButton(icon: const Icon(Icons.more_horiz_rounded), onPressed: () => _menu(d)),
        ],
      ),
    );
  }
}
