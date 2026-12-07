import 'dart:async';
import 'dart:io';
import 'dart:ui' show ImageFilter;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../app_state.dart';
import '../models.dart';
import '../services/checker.dart';
import '../widgets/code_editor.dart';
import '../widgets/file_tree.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/liquid_tab_bar.dart';
import 'preview.dart';
import 'run.dart';

class ProjectScreen extends StatefulWidget {
  final Directory dir;
  const ProjectScreen({super.key, required this.dir});

  @override
  State<ProjectScreen> createState() => _ProjectScreenState();
}

class _ProjectScreenState extends State<ProjectScreen> with WidgetsBindingObserver {
  final CodeController _ctl = CodeController();
  final ScrollController _vScroll = ScrollController();
  final GlobalKey<ScaffoldState> _scaffold = GlobalKey<ScaffoldState>();

  File? _file;
  String _loaded = '';
  Timer? _timer;
  final Map<String, List<Problem>> _probs = {};
  bool _checking = false;
  String? _note;
  bool _panel = false;
  bool _allKeys = false;

  String get _rel =>
      _file == null ? '' : p.relative(_file!.path, from: widget.dir.path).replaceAll('\\', '/');

  int get _errCount => _probs.values.fold(0, (a, l) => a + l.where((x) => !x.warning).length);
  int get _warnCount => _probs.values.fold(0, (a, l) => a + l.where((x) => x.warning).length);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final app = AppState.instance;
    app.flushProject = _saveSync;
    app.projectBack = handleBack;
    app.fsRev.addListener(_onFs);
    _openDefault();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final app = AppState.instance;
    app.fsRev.removeListener(_onFs);
    if (app.flushProject == _saveSync) app.flushProject = null;
    if (app.projectBack == handleBack) app.projectBack = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => app.navHidden.value = false);
    _timer?.cancel();
    _saveSync();
    _ctl.dispose();
    _vScroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) _saveSync();
  }

  /// Dipanggil Shell saat tombol back: tutup laci / panel lebih dulu.
  bool handleBack() {
    if (_scaffold.currentState?.isDrawerOpen == true) {
      _scaffold.currentState?.closeDrawer();
      return true;
    }
    if (_allKeys) {
      setState(() => _allKeys = false);
      return true;
    }
    return false;
  }

  /// File berubah di disk (mis. AI mengubah proyek): muat ulang file yang sedang dibuka.
  void _onFs() {
    final f = _file;
    if (f == null || !mounted) return;
    try {
      if (!f.existsSync()) {
        setState(() {
          _file = null;
          _loaded = '';
          _ctl.text = '';
        });
        return;
      }
      final disk = f.readAsStringSync();
      if (disk != _loaded && _ctl.text == _loaded) {
        final off = _ctl.selection.isValid ? math.min(_ctl.selection.baseOffset, disk.length) : 0;
        setState(() {
          _loaded = disk;
          _ctl.value = TextEditingValue(text: disk, selection: TextSelection.collapsed(offset: math.max(off, 0)));
        });
        _check();
      } else {
        setState(() {});
      }
    } catch (_) {}
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _openDefault() async {
    for (final c in ['index.html', 'main.py', 'index.js', 'main.js', 'app.js']) {
      final f = File(p.join(widget.dir.path, c));
      if (f.existsSync()) {
        await _open(f);
        return;
      }
    }
    final first = widget.dir.listSync().whereType<File>().toList();
    if (first.isNotEmpty) await _open(first.first);
  }

  void _saveSync() {
    final f = _file;
    if (f != null && _ctl.text != _loaded) {
      try {
        f.writeAsStringSync(_ctl.text);
        _loaded = _ctl.text;
      } catch (_) {}
    }
  }

  Future<void> _open(File f) async {
    _saveSync();
    String text;
    try {
      text = await f.readAsString();
    } catch (_) {
      _snack('File ini bukan teks / tidak bisa dibuka');
      return;
    }
    if (!mounted) return;
    _timer?.cancel();
    setState(() {
      _file = f;
      _loaded = text;
      _ctl.lang = langOf(f.path);
      _ctl.value = TextEditingValue(text: text, selection: const TextSelection.collapsed(offset: 0));
      _note = null;
    });
    _syncErrorLines();
    if (_vScroll.hasClients) _vScroll.jumpTo(0);
    final l = langOf(f.path);
    if (l != Lang.text && l != Lang.md) _check();
  }

  void _syncErrorLines() {
    _ctl.setErrorLines({
      for (final x in (_probs[_rel] ?? const <Problem>[]))
        if (!x.warning) x.line
    });
  }

  void _onChanged(String _) {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 900), () {
      _saveSync();
      _check();
    });
  }

  Future<void> _check({bool announce = false}) async {
    final f = _file;
    if (f == null) return;
    final rel = _rel;
    final lang = langOf(rel);
    if (lang == Lang.text || lang == Lang.md) {
      if (announce) _snack('Tipe file ini tidak punya pemeriksa syntax');
      return;
    }
    setState(() => _checking = true);
    final r = await Checker.check(rel, _ctl.text);
    if (!mounted) return;
    setState(() {
      _checking = false;
      if (r.problems.isEmpty) {
        _probs.remove(rel);
      } else {
        _probs[rel] = r.problems;
      }
      _note = r.note;
    });
    _syncErrorLines();
    if (announce) {
      _snack(r.problems.isEmpty ? 'Tidak ada error syntax ✓' : '${r.problems.length} masalah ditemukan');
    }
  }

  Future<void> _checkAll() async {
    _saveSync();
    setState(() => _checking = true);
    final all = <String, List<Problem>>{};
    var n = 0;
    String? note;
    for (final f in widget.dir.listSync(recursive: true).whereType<File>()) {
      final rel = p.relative(f.path, from: widget.dir.path).replaceAll('\\', '/');
      if (rel.startsWith('node_modules/') || rel.contains('/node_modules/') || rel.startsWith('.git/')) continue;
      final lang = langOf(rel);
      if (lang == Lang.text || lang == Lang.md) continue;
      if (f.lengthSync() > 600000) continue;
      String txt;
      try {
        txt = await f.readAsString();
      } catch (_) {
        continue;
      }
      final r = await Checker.check(rel, txt);
      if (r.note != null) note = r.note;
      if (r.problems.isNotEmpty) all[rel] = r.problems;
      n++;
      if (!mounted) return;
    }
    setState(() {
      _probs
        ..clear()
        ..addAll(all);
      _checking = false;
      _note = note;
      _panel = all.isNotEmpty;
    });
    _syncErrorLines();
    _snack('$n file diperiksa · $_errCount error · $_warnCount peringatan');
  }

  Future<void> _goto(Problem pr) async {
    if (pr.file != _rel) {
      await _open(File(p.join(widget.dir.path, pr.file)));
    }
    final lines = _ctl.text.split('\n');
    final ln = math.min(math.max(pr.line, 1), lines.length);
    var off = 0;
    for (var i = 0; i < ln - 1; i++) {
      off += lines[i].length + 1;
    }
    final col = math.min(math.max(pr.col - 1, 0), lines[ln - 1].length);
    _ctl.selection = TextSelection.collapsed(offset: off + col);
    if (_vScroll.hasClients) {
      _vScroll.animateTo(
        math.max(0, (ln - 3) * CodeEditor.lineH),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  void _run() {
    final f = _file;
    if (f == null) return;
    _saveSync();
    switch (langOf(f.path)) {
      case Lang.html:
        Navigator.push(context, MaterialPageRoute(builder: (_) => PreviewScreen(file: f)));
        break;
      case Lang.js:
      case Lang.py:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RunScreen(title: p.basename(f.path), code: _ctl.text, lang: langOf(f.path)),
          ),
        );
        break;
      default:
        _snack('File ini tidak bisa dijalankan. Pilih .html, .js atau .py');
    }
  }

  void _previewSite() {
    _saveSync();
    var idx = File(p.join(widget.dir.path, 'index.html'));
    if (!idx.existsSync()) {
      final htmls = widget.dir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.toLowerCase().endsWith('.html'))
          .toList();
      if (htmls.isEmpty) return _snack('Tidak ada file .html di proyek ini');
      idx = htmls.first;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => PreviewScreen(file: idx)));
  }

  void _onMoved(String oldPath, String? newPath) {
    final f = _file;
    if (f != null && (f.path == oldPath || f.path.startsWith(oldPath + Platform.pathSeparator))) {
      if (newPath == null) {
        setState(() {
          _file = null;
          _loaded = '';
          _ctl.text = '';
        });
      } else {
        setState(() => _file = File(newPath + f.path.substring(oldPath.length)));
      }
    }
    setState(() {
      _probs.removeWhere((k, _) => !File(p.join(widget.dir.path, k)).existsSync());
    });
  }

  void _insert(String s) {
    final v = _ctl.value;
    final sel = v.selection;
    final start = sel.isValid ? sel.start : v.text.length;
    final end = sel.isValid ? sel.end : start;
    const pairs = {'{': '}', '(': ')', '[': ']', '"': '"', "'": "'", '`': '`'};
    final ins = s == 'TAB' ? '  ' : (pairs.containsKey(s) ? s + pairs[s]! : s);
    final t = v.text.replaceRange(start, end, ins);
    final cursor = start + (pairs.containsKey(s) ? 1 : ins.length);
    _ctl.value = TextEditingValue(text: t, selection: TextSelection.collapsed(offset: cursor));
    _onChanged(t);
  }

  @override
  Widget build(BuildContext context) {
    final items = [for (final e in _probs.values) ...e];
    final nav = NavInset.of(context);
    final status = _checking
        ? 'memeriksa…'
        : _errCount == 0
            ? (_warnCount == 0 ? 'tanpa error' : '$_warnCount peringatan')
            : '$_errCount error';
    return Scaffold(
      key: _scaffold,
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: true,
      onDrawerChanged: (open) => AppState.instance.navHidden.value = open,
      drawer: Drawer(
        backgroundColor: Colors.transparent,
        elevation: 0,
        width: math.min(330, MediaQuery.of(context).size.width * 0.86),
        child: ClipRRect(
          borderRadius: const BorderRadius.horizontal(right: Radius.circular(30)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xCC26272B), Color(0xE6101113)],
                ),
                border: Border(right: BorderSide(color: Color(0x33FFFFFF))),
              ),
              child: SafeArea(
                child: FileTree(
                  root: widget.dir,
                  selected: _file?.path,
                  onOpen: (f) {
                    _scaffold.currentState?.closeDrawer();
                    _open(f);
                  },
                  onBeforeChange: _saveSync,
                  onMoved: _onMoved,
                ),
              ),
            ),
          ),
        ),
      ),
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_file == null ? p.basename(widget.dir.path) : _rel,
                overflow: TextOverflow.ellipsis, style: AppFonts.ui(size: 16, weight: FontWeight.w800)),
            Text(
              '${p.basename(widget.dir.path)} · $status',
              style: AppFonts.ui(size: 11, color: _errCount > 0 ? AppColors.danger : AppColors.dim),
            ),
          ],
        ),
        actions: [
          _checking
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14),
                  child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                )
              : IconButton(
                  tooltip: 'Cek syntax',
                  icon: Icon(_errCount == 0 ? Icons.verified_outlined : Icons.bug_report_outlined,
                      color: _errCount == 0 ? null : AppColors.danger),
                  onPressed: () => _check(announce: true),
                ),
          IconButton(tooltip: 'Jalankan / Preview', icon: const Icon(Icons.play_arrow_rounded, size: 30), onPressed: _run),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'all') _checkAll();
              if (v == 'site') _previewSite();
              if (v == 'save') {
                _saveSync();
                _snack('Tersimpan');
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'all', child: Text('Cek semua file')),
              PopupMenuItem(value: 'site', child: Text('Preview website (index.html)')),
              PopupMenuItem(value: 'save', child: Text('Simpan')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: GlassCard(
                tone: GlassTone.charcoal,
                blur: 26,
                padding: EdgeInsets.zero,
                radius: 24,
                child: _file == null
                    ? Center(child: Text('Buka menu ☰ lalu pilih file', style: AppFonts.ui(size: 14, color: Colors.white60)))
                    : CodeEditor(controller: _ctl, vScroll: _vScroll, onChanged: _onChanged),
              ),
            ),
          ),
          if (_note != null && items.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Text(_note!, style: AppFonts.ui(size: 11, color: Colors.white54)),
            ),
          if (items.isNotEmpty) _problemPanel(items),
          _symbolArea(),
          SizedBox(height: nav > 0 ? nav - 4 : 4),
        ],
      ),
    );
  }

  Widget _problemPanel(List<Problem> items) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: GlassCard(
        tone: GlassTone.charcoal,
        padding: EdgeInsets.zero,
        radius: 20,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () => setState(() => _panel = !_panel),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(children: [
                  Icon(Icons.error_outline, size: 18, color: _errCount > 0 ? const Color(0xFFFF6B6B) : const Color(0xFFFFCB6B)),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Masalah (${items.length})', style: AppFonts.ui(size: 14, weight: FontWeight.w800))),
                  Icon(_panel ? Icons.expand_more : Icons.expand_less),
                ]),
              ),
            ),
            if (_panel)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 170),
                child: ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  children: [
                    for (final it in items)
                      ListTile(
                        dense: true,
                        leading: Icon(it.warning ? Icons.warning_amber_rounded : Icons.error_outline,
                            size: 20, color: it.warning ? const Color(0xFFFFCB6B) : const Color(0xFFFF6B6B)),
                        title: Text(it.message, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                        subtitle: Text('${it.file}:${it.line}', style: const TextStyle(fontSize: 11)),
                        onTap: () => _goto(it),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  static const _quick = ['TAB', '{', '}', '(', ')', ';'];
  static const _all = [
    'TAB', '{', '}', '(', ')', '[', ']', '<', '>', '/', '\\', '"', "'", '`', ';', ':', '=', '+', '-', '*', '%', '&', '|', '!', '?', '\$', '#', '@', '_', '.', ',',
  ];

  Widget _key(String k, {double? width}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _insert(k),
      child: Container(
        width: width,
        height: 40,
        margin: width == null ? const EdgeInsets.symmetric(horizontal: 2) : null,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(20),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: Colors.white.withAlpha(26)),
        ),
        child: Text(
          k,
          style: AppFonts.code(size: k == 'TAB' ? 11 : 15, height: 1.1, weight: FontWeight.w700),
        ),
      ),
    );
  }

  /// Bar simbol ringkas + tombol grid 4 kotak: sekali tekan, semua simbol muncul.
  Widget _symbolArea() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.bottomCenter,
            child: _allKeys
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SizedBox(
                      width: double.infinity,
                      child: GlassCard(
                        tone: GlassTone.charcoal,
                        radius: 22,
                        padding: const EdgeInsets.all(10),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          alignment: WrapAlignment.center,
                          children: [for (final k in _all) _key(k, width: 44)],
                        ),
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          GlassCard(
            tone: GlassTone.charcoal,
            radius: 22,
            blur: 22,
            padding: const EdgeInsets.all(5),
            child: Row(
              children: [
                for (final k in _quick) Expanded(child: _key(k)),
                Container(width: 1, height: 26, margin: const EdgeInsets.symmetric(horizontal: 5), color: Colors.white24),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _allKeys = !_allKeys),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 44,
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      gradient: _allKeys
                          ? const LinearGradient(colors: [AppColors.accent, AppColors.accent2])
                          : null,
                      color: _allKeys ? null : Colors.white.withAlpha(20),
                      border: Border.all(color: Colors.white.withAlpha(_allKeys ? 90 : 26)),
                    ),
                    child: Icon(_allKeys ? Icons.close_rounded : Icons.grid_view_rounded, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
