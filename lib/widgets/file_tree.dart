import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../theme.dart';
import 'dialogs.dart';
import 'glass.dart';

class FileTree extends StatefulWidget {
  final Directory root;
  final String? selected;
  final void Function(File) onOpen;
  final VoidCallback onBeforeChange;
  final void Function(String oldPath, String? newPath) onMoved;

  const FileTree({
    super.key,
    required this.root,
    required this.selected,
    required this.onOpen,
    required this.onBeforeChange,
    required this.onMoved,
  });

  @override
  State<FileTree> createState() => _FileTreeState();
}

class _FileTreeState extends State<FileTree> {
  final Set<String> _expanded = {};

  void _snack(String m) => toast(context, m);

  IconData _icon(String name) {
    final n = name.toLowerCase();
    if (n.endsWith('.html') || n.endsWith('.htm')) return Icons.html_rounded;
    if (n.endsWith('.css')) return Icons.css_rounded;
    if (n.endsWith('.js') || n.endsWith('.mjs') || n.endsWith('.cjs')) return Icons.javascript_rounded;
    if (n.endsWith('.py')) return Icons.code_rounded;
    if (n.endsWith('.json')) return Icons.data_object_rounded;
    if (n.endsWith('.md')) return Icons.description_outlined;
    return Icons.insert_drive_file_outlined;
  }

  Color _iconColor(String name) {
    final n = name.toLowerCase();
    if (n.endsWith('.html') || n.endsWith('.htm')) return const Color(0xFFFF8A65);
    if (n.endsWith('.css')) return const Color(0xFF64B5F6);
    if (n.endsWith('.js') || n.endsWith('.mjs') || n.endsWith('.cjs')) return const Color(0xFFFFD54F);
    if (n.endsWith('.py')) return const Color(0xFF81C784);
    if (n.endsWith('.json')) return const Color(0xFFBA68C8);
    return Colors.white70;
  }

  String? _safe(Directory parent, String name) {
    final n = name.trim().replaceAll('\\', '/');
    if (n.isEmpty || n.startsWith('/') || n.split('/').contains('..')) return null;
    return p.join(parent.path, n);
  }

  Future<void> _newFile(Directory parent) async {
    final name = await askText(context, 'File baru', hint: 'contoh: index.html atau css/style.css');
    if (name == null) return;
    final path = _safe(parent, name);
    if (path == null) return _snack('Nama tidak valid');
    final f = File(path);
    if (f.existsSync()) return _snack('File sudah ada');
    widget.onBeforeChange();
    f.parent.createSync(recursive: true);
    f.writeAsStringSync('');
    setState(() => _expanded.add(parent.path));
    widget.onOpen(f);
  }

  Future<void> _newFolder(Directory parent) async {
    final name = await askText(context, 'Folder baru', hint: 'contoh: assets/img');
    if (name == null) return;
    final path = _safe(parent, name);
    if (path == null) return _snack('Nama tidak valid');
    widget.onBeforeChange();
    Directory(path).createSync(recursive: true);
    setState(() => _expanded.add(parent.path));
  }

  Future<void> _rename(FileSystemEntity e) async {
    final cur = p.basename(e.path);
    final name = await askText(context, 'Ganti nama', initial: cur);
    if (name == null || name.trim().isEmpty || name.trim() == cur) return;
    if (name.contains('/') || name.contains('\\')) return _snack('Nama tidak boleh memuat /');
    final np = p.join(p.dirname(e.path), name.trim());
    if (File(np).existsSync() || Directory(np).existsSync()) return _snack('Nama sudah dipakai');
    widget.onBeforeChange();
    e.renameSync(np);
    widget.onMoved(e.path, np);
    setState(() {});
  }

  Future<void> _delete(FileSystemEntity e) async {
    final ok = await confirmDialog(context, 'Hapus?', '${p.basename(e.path)} akan dihapus permanen.', ok: 'Hapus', danger: true);
    if (!ok) return;
    widget.onBeforeChange();
    if (e is Directory) {
      e.deleteSync(recursive: true);
    } else {
      e.deleteSync();
    }
    widget.onMoved(e.path, null);
    setState(() {});
  }

  void _menu(FileSystemEntity e) {
    showGlassSheet<void>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Text(p.basename(e.path), style: AppFonts.ui(size: 18, weight: FontWeight.w800)),
          ),
          if (e is Directory) ...[
            GlassTile(
              icon: Icons.note_add_rounded,
              title: 'File baru di sini',
              color: AppColors.cyan,
              onTap: () {
                Navigator.pop(ctx);
                _newFile(e);
              },
            ),
            GlassTile(
              icon: Icons.create_new_folder_rounded,
              title: 'Folder baru di sini',
              color: AppColors.warn,
              onTap: () {
                Navigator.pop(ctx);
                _newFolder(e);
              },
            ),
          ],
          GlassTile(
            icon: Icons.drive_file_rename_outline_rounded,
            title: 'Ganti nama',
            onTap: () {
              Navigator.pop(ctx);
              _rename(e);
            },
          ),
          GlassTile(
            icon: Icons.delete_rounded,
            title: 'Hapus',
            color: AppColors.danger,
            onTap: () {
              Navigator.pop(ctx);
              _delete(e);
            },
          ),
        ],
      ),
    );
  }

  List<Widget> _dir(Directory d, int depth) {
    final items = d.listSync()
      ..sort((a, b) {
        final ad = a is Directory, bd = b is Directory;
        if (ad != bd) return ad ? -1 : 1;
        return p.basename(a.path).toLowerCase().compareTo(p.basename(b.path).toLowerCase());
      });
    final out = <Widget>[];
    for (final e in items) {
      final name = p.basename(e.path);
      if (name == '.git') continue;
      final isDir = e is Directory;
      final open = _expanded.contains(e.path);
      final sel = !isDir && e.path == widget.selected;
      out.add(InkWell(
        onTap: () {
          if (e is Directory) {
            setState(() => open ? _expanded.remove(e.path) : _expanded.add(e.path));
          } else if (e is File) {
            widget.onOpen(e);
          }
        },
        onLongPress: () => _menu(e),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
          decoration: BoxDecoration(
            color: sel ? Colors.white.withAlpha(34) : null,
            borderRadius: BorderRadius.circular(12),
          ),
          padding: EdgeInsets.only(left: 8.0 + depth * 16, right: 8, top: 9, bottom: 9),
          child: Row(children: [
            Icon(
              isDir ? (open ? Icons.folder_open_rounded : Icons.folder_rounded) : _icon(name),
              size: 21,
              color: isDir ? AppColors.warn : _iconColor(name),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(name, overflow: TextOverflow.ellipsis, style: AppFonts.ui(size: 14, weight: sel ? FontWeight.w800 : FontWeight.w600))),
          ]),
        ),
      ));
      if (e is Directory && open) out.addAll(_dir(e, depth + 1));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
          child: Row(children: [
            Expanded(
              child: Text(p.basename(widget.root.path),
                  overflow: TextOverflow.ellipsis, style: AppFonts.ui(size: 18, weight: FontWeight.w800)),
            ),
            IconButton(tooltip: 'File baru', icon: const Icon(Icons.note_add_rounded), onPressed: () => _newFile(widget.root)),
            IconButton(
                tooltip: 'Folder baru', icon: const Icon(Icons.create_new_folder_rounded), onPressed: () => _newFolder(widget.root)),
            IconButton(tooltip: 'Muat ulang', icon: const Icon(Icons.refresh_rounded), onPressed: () => setState(() {})),
          ]),
        ),
        const Divider(height: 1),
        Expanded(child: ListView(padding: EdgeInsets.zero, children: _dir(widget.root, 0))),
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text('Tekan lama untuk menu', style: TextStyle(fontSize: 11, color: Colors.white38)),
        ),
      ],
    );
  }
}
