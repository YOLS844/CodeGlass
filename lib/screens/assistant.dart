import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../app_state.dart';
import '../config.dart';
import '../services/ai_client.dart';
import '../services/notifier.dart';
import '../services/settings.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/liquid_tab_bar.dart';

class AssistantPage extends StatefulWidget {
  const AssistantPage({super.key});

  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  final TextEditingController _in = TextEditingController();
  final ScrollController _sc = ScrollController();
  final AppState app = AppState.instance;
  final AppSettings s = AppSettings.instance;

  // Animasi "mengetik sendiri" nama file di kolom input saat AI bekerja.
  final ValueNotifier<String> _typed = ValueNotifier<String>('');
  final ValueNotifier<int> _fileNo = ValueNotifier<int>(0);
  final Set<String> _shown = <String>{};
  Future<void> _chain = Future<void>.value();

  static const _suggestions = [
    'Buatkan website portofolio modern',
    'Bikin kalkulator website yang keren',
    'Game tebak angka pakai JavaScript',
    'Script Python to-do list sederhana',
  ];

  @override
  void dispose() {
    _typed.dispose();
    _fileNo.dispose();
    _in.dispose();
    _sc.dispose();
    super.dispose();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_sc.hasClients) {
        _sc.animateTo(_sc.position.maxScrollExtent, duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
      }
    });
  }

  /// Menampilkan [path] di kolom input dengan efek mengetik (antre, satu per satu).
  Future<void> _showFile(String path) {
    if (_shown.contains(path)) return _chain;
    _shown.add(path);
    _chain = _chain.then((_) async {
      if (!mounted) return;
      while (_typed.value.isNotEmpty) {
        _typed.value = _typed.value.substring(0, _typed.value.length - 1);
        await Future<void>.delayed(const Duration(milliseconds: 9));
      }
      _fileNo.value = _fileNo.value + 1;
      for (var i = 0; i < path.length; i++) {
        if (!mounted) return;
        _typed.value = path.substring(0, i + 1);
        await Future<void>.delayed(const Duration(milliseconds: 30));
      }
      await Future<void>.delayed(const Duration(milliseconds: 240));
    });
    return _chain;
  }

  Future<void> _clearTyped() async {
    await _chain;
    while (mounted && _typed.value.isNotEmpty) {
      _typed.value = _typed.value.substring(0, _typed.value.length - 1);
      await Future<void>.delayed(const Duration(milliseconds: 8));
    }
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _in.text).trim();
    if (text.isEmpty || app.aiBusy) return;
    _in.clear();
    app.flushProject?.call();
    app.chat.add(ChatMsg.user(text));
    app.aiBusy = true;
    app.changed();
    _scrollDown();

    _shown.clear();
    _chain = Future<void>.value();
    _typed.value = '';
    _fileNo.value = 0;

    final proj = app.openProject;
    var notifTitle = '';
    var notifBody = '';
    try {
      final r = await AiClient.chat(model: s.model, history: List.of(app.chat), project: proj, onPath: _showFile);
      String? path;
      final written = <String>[];
      var updated = false;
      if (r.files.isNotEmpty && r.action != 'none') {
        // Proyek terbuka -> selalu ubah proyek itu (tidak pernah membuat proyek baru).
        Directory? dir = proj;
        for (final e in r.files.entries) {
          await _showFile(e.key);
          if (dir != null) {
            written.addAll(await ProjectStore.writeFiles(dir, {e.key: e.value}));
          } else {
            final res = await ProjectStore.createWithFiles(r.projectName ?? 'proyek-ai', {e.key: e.value});
            dir = res.$1;
            written.addAll(res.$2);
          }
          app.touchFs();
        }
        path = dir?.path;
        updated = proj != null;
      }
      await _clearTyped();
      final reply = r.reply.isEmpty ? (path != null ? 'Selesai!' : '…') : r.reply;
      app.chat.add(ChatMsg.ai(reply, files: written, projectPath: written.isEmpty ? null : path, updated: updated));
      notifTitle = 'Asisten AI selesai';
      notifBody = path != null && written.isNotEmpty
          ? 'Proyek ${p.basename(path)} ${updated ? 'diperbarui' : 'dibuat'} (${written.length} file)'
          : 'Jawaban sudah siap';
    } on AiException catch (e) {
      await _clearTyped();
      app.chat.add(ChatMsg.error(e.message));
      notifTitle = 'Asisten AI gagal';
      notifBody = e.message;
    } catch (e) {
      await _clearTyped();
      app.chat.add(ChatMsg.error('Terjadi kesalahan: $e'));
      notifTitle = 'Asisten AI gagal';
      notifBody = 'Terjadi kesalahan';
    }
    app.aiBusy = false;
    app.changed();
    _scrollDown();
    Notifier.show(notifTitle, notifBody);
  }

  void _settings() {
    showGlassSheet<void>(context, builder: (_) => const _AiSettingsBody());
  }

  @override
  Widget build(BuildContext context) {
    final nav = NavInset.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([app, s]),
      builder: (context, _) {
        final proj = app.openProject;
        final chat = app.chat;
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 8, 6),
                  child: Row(
                    children: [
                      _avatar(46),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Asisten AI', style: AppFonts.ui(size: 22, weight: FontWeight.w800)),
                            Text(
                              proj != null ? 'Terhubung ke proyek: ${p.basename(proj.path)}' : 'Model: ${s.model}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.ui(size: 11.5, color: proj != null ? AppColors.ok : AppColors.dim),
                            ),
                          ],
                        ),
                      ),
                      if (chat.isNotEmpty)
                        IconButton(
                          tooltip: 'Hapus percakapan',
                          icon: const Icon(Icons.delete_sweep_rounded),
                          onPressed: app.aiBusy
                              ? null
                              : () {
                                  app.chat.clear();
                                  app.changed();
                                },
                        ),
                      IconButton(tooltip: 'Pilih model', icon: const Icon(Icons.tune_rounded), onPressed: _settings),
                    ],
                  ),
                ),
                Expanded(
                  child: chat.isEmpty && !app.aiBusy
                      ? _empty()
                      : ListView.builder(
                          controller: _sc,
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          itemCount: chat.length + (app.aiBusy ? 1 : 0),
                          itemBuilder: (_, i) => i < chat.length ? _bubble(chat[i]) : _typing(),
                        ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(14, 6, 14, nav + 8),
                  child: _inputBar(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _avatar(double size) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.accent, AppColors.accent2]),
        ),
        child: Icon(Icons.smart_toy_rounded, size: size * 0.54),
      );

  Widget _empty() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      children: [
        Center(child: _avatar(76)),
        const SizedBox(height: 16),
        Text('Mau bikin apa hari ini?',
            textAlign: TextAlign.center, style: AppFonts.ui(size: 22, weight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('Jelaskan proyekmu, AI akan membuat semua file-nya.',
            textAlign: TextAlign.center, style: AppFonts.ui(size: 13.5, color: AppColors.dim)),
        const SizedBox(height: 20),
        for (final t in _suggestions)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              radius: 20,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              onTap: () => _send(t),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome_rounded, size: 18, color: AppColors.cyan),
                  const SizedBox(width: 12),
                  Expanded(child: Text(t, style: AppFonts.ui(size: 14, weight: FontWeight.w700))),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _typing() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GlassCard(
          tone: GlassTone.navy,
          radius: 22,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: 12),
              Text('Asisten sedang menulis kode…', style: AppFonts.ui(size: 13.5, color: Colors.white70)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bubble(ChatMsg m) {
    final tone = m.user ? GlassTone.accent : (m.error ? GlassTone.charcoal : GlassTone.navy);
    final w = MediaQuery.of(context).size.width;
    return Align(
      alignment: m.user ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: w * 0.84),
          child: GlassCard(
            tone: tone,
            radius: 22,
            padding: const EdgeInsets.fromLTRB(15, 12, 15, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (m.error)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.error_outline_rounded, size: 16, color: AppColors.danger),
                      const SizedBox(width: 6),
                      Text('Gagal', style: AppFonts.ui(size: 12, weight: FontWeight.w800, color: AppColors.danger)),
                    ]),
                  ),
                SelectableText(m.text, style: AppFonts.ui(size: 14.5, height: 1.45, weight: FontWeight.w500)),
                if (m.projectPath != null) _projectCard(m),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _projectCard(ChatMsg m) {
    final name = p.basename(m.projectPath!);
    final shown = m.files.take(7).toList();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withAlpha(70),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withAlpha(30)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.folder_rounded, size: 18, color: AppColors.warn),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('$name · ${m.updated ? 'diubah' : 'dibuat'} ${m.files.length} file',
                        overflow: TextOverflow.ellipsis, style: AppFonts.ui(size: 13, weight: FontWeight.w800)),
                  ),
                ]),
                const SizedBox(height: 8),
                for (final f in shown)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text('• $f', style: AppFonts.code(size: 11.5, height: 1.4, color: Colors.white70)),
                  ),
                if (m.files.length > shown.length)
                  Text('+${m.files.length - shown.length} file lain', style: AppFonts.ui(size: 11.5, color: AppColors.dim)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          GlassButton(
            label: 'Buka proyek',
            icon: Icons.folder_open_rounded,
            height: 44,
            onPressed: () => app.open(Directory(m.projectPath!)),
          ),
        ],
      ),
    );
  }

  Widget _typingField() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 15),
      child: ValueListenableBuilder<String>(
        valueListenable: _typed,
        builder: (context, v, _) {
          return Row(
            children: [
              const Icon(Icons.description_rounded, size: 18, color: AppColors.cyan),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  v.isEmpty ? 'Asisten sedang bekerja' : v,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: v.isEmpty
                      ? AppFonts.ui(size: 15, weight: FontWeight.w600, color: Colors.white38)
                      : AppFonts.code(size: 14.5, height: 1.2, weight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 2),
              const _BlinkCursor(),
              const Spacer(),
              ValueListenableBuilder<int>(
                valueListenable: _fileNo,
                builder: (_, n, __) => n == 0
                    ? const SizedBox.shrink()
                    : Text('file $n', style: AppFonts.ui(size: 11, weight: FontWeight.w700, color: AppColors.dim)),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _inputBar() {
    return GlassCard(
      tone: GlassTone.charcoal,
      radius: 28,
      blur: 22,
      padding: const EdgeInsets.fromLTRB(18, 4, 6, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: app.aiBusy
                ? _typingField()
                : TextField(
              controller: _in,
              minLines: 1,
              maxLines: 5,
              enabled: !app.aiBusy,
              textInputAction: TextInputAction.newline,
              cursorColor: Colors.white,
              style: AppFonts.ui(size: 15, weight: FontWeight.w600),
              decoration: InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                hintText: app.openProject != null ? 'Minta ubah proyek ini…' : 'Deskripsikan proyek yang kamu mau…',
                hintStyle: AppFonts.ui(size: 15, weight: FontWeight.w600, color: Colors.white38),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: GestureDetector(
              onTap: app.aiBusy ? null : _send,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(colors: [AppColors.accent, AppColors.accent2]),
                  boxShadow: [BoxShadow(color: AppColors.accent.withAlpha(app.aiBusy ? 0 : 90), blurRadius: 14)],
                ),
                child: app.aiBusy
                    ? const Padding(padding: EdgeInsets.all(13), child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                    : const Icon(Icons.arrow_upward_rounded),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiSettingsBody extends StatefulWidget {
  const _AiSettingsBody();

  @override
  State<_AiSettingsBody> createState() => _AiSettingsBodyState();
}

class _AiSettingsBodyState extends State<_AiSettingsBody> {
  final AppSettings s = AppSettings.instance;
  late String _model = s.model;
  List<String> _models = AppConfig.fallbackModels;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    AiClient.models().then((l) {
      if (!mounted) return;
      setState(() {
        _models = l;
        _loading = false;
      });
    });
  }

  Future<void> _save() async {
    s.model = _model;
    await s.save();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final list = _models.contains(_model) ? _models : [_model, ..._models];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Expanded(child: Text('Model AI', style: AppFonts.ui(size: 22, weight: FontWeight.w800))),
          if (_loading) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
        ]),
        const SizedBox(height: 6),
        Text('Pilih model yang dipakai Asisten. Daftar diambil otomatis dari server.',
            style: AppFonts.ui(size: 13, color: AppColors.dim, height: 1.45)),
        const SizedBox(height: 14),
        for (final m in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassCard(
              tone: GlassTone.charcoal,
              radius: 18,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              onTap: () => setState(() => _model = m),
              child: Row(
                children: [
                  Icon(Icons.memory_rounded, size: 20, color: _model == m ? AppColors.cyan : Colors.white54),
                  const SizedBox(width: 12),
                  Expanded(child: Text(m, style: AppFonts.ui(size: 15, weight: FontWeight.w700))),
                  Icon(_model == m ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                      size: 22, color: _model == m ? AppColors.cyan : Colors.white38),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        GlassButton(label: 'Simpan', icon: Icons.check_rounded, expand: true, onPressed: _save),
      ],
    );
  }
}


/// Kursor berkedip untuk animasi mengetik.
class _BlinkCursor extends StatefulWidget {
  const _BlinkCursor();

  @override
  State<_BlinkCursor> createState() => _BlinkCursorState();
}

class _BlinkCursorState extends State<_BlinkCursor> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _c,
      child: Container(width: 2, height: 18, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(1))),
    );
  }
}
