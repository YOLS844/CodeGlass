import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../services/builder.dart';
import '../services/icon_util.dart';
import '../services/settings.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/liquid_tab_bar.dart';

/// Tab "Build App": ubah URL website jadi APK lewat GitHub Actions.
class BuildPage extends StatefulWidget {
  const BuildPage({super.key});

  @override
  State<BuildPage> createState() => _BuildPageState();
}

class _BuildPageState extends State<BuildPage> {
  final AppSettings s = AppSettings.instance;
  final BuildController b = BuildController.instance;
  late final TextEditingController _url = TextEditingController(text: s.buildUrl);
    late final TextEditingController _name = TextEditingController(text: s.buildName);
  String? _icon;
  String? _zipPath;
  String _mode = 'home';
  String _zipType = 'flutter';
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    if (s.iconPath.isNotEmpty && File(s.iconPath).existsSync()) _icon = s.iconPath;
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (b.busy && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _url.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickZip() async {
    try {
      final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['zip'], withData: false);
      final path = r?.files.single.path;
      if (path == null) return;
      setState(() => _zipPath = path);
      if (mounted) toast(context, 'ZIP proyek dipilih');
    } catch (e) {
      if (mounted) toast(context, 'Gagal memilih ZIP: $e');
    }
  }

  Future<void> _pickIcon() async {
    try {
      final r = await FilePicker.platform.pickFiles(type: FileType.image);
      final path = r?.files.single.path;
      if (path == null) return;
      final png = await normalizeIcon(path);
      if (png == null) {
        if (mounted) toast(context, 'Gagal membaca gambar');
        return;
      }
      setState(() => _icon = png);
    } catch (e) {
      if (mounted) toast(context, 'Gagal memilih gambar: $e');
    }
  }

  void _settings() {
    showGlassSheet<void>(context, builder: (_) => const _GhSettingsBody());
  }

  Future<void> _start() async {
    final url = _url.text.trim();
    final name = _name.text.trim();
    if (!s.ghReady) {
      toast(context, 'Konfigurasi build developer belum diisi');
      _settings();
      return;
    }
    if (_mode == 'zip') {
      if (_zipPath == null) {
        toast(context, 'Upload file ZIP terlebih dahulu');
        return;
      }
      FocusManager.instance.primaryFocus?.unfocus();
      final type = _zipType == 'native' ? 'native_zip' : 'flutter_zip';
      final label = _zipType == 'native' ? 'Native Android ZIP' : 'Flutter ZIP';
      s.buildUrl = '';
      s.buildPkg = '';
      s.buildName = label;
      s.iconPath = '';
      await s.save();
      await b.start(url: '', pkg: '', name: label, zipPath: _zipPath, sourceType: type);
      return;
    }
    if (!RegExp(r'^https?://[^\s]+\.[^\s]+$').hasMatch(url)) {
      toast(context, 'URL tidak valid (harus diawali http:// atau https://)');
      return;
    }
    if (name.isEmpty) {
      toast(context, 'Isi nama aplikasi');
      return;
    }
    if (_icon == null) {
      toast(context, 'Upload foto/logo aplikasi terlebih dahulu');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    s.buildUrl = url;
    s.buildPkg = '';
    s.buildName = name;
    s.iconPath = _icon ?? '';
    await s.save();
    await b.start(url: url, pkg: 'com.codeglass.website', name: name, iconPath: _icon, sourceType: 'website');
  }

  Future<void> _saveFile(String name, Uint8List bytes, String title) async {
    try {
      final out = await FilePicker.platform.saveFile(dialogTitle: title, fileName: name, bytes: bytes);
      if (mounted) toast(context, out == null ? 'Dibatalkan' : 'Tersimpan: $name');
    } catch (e) {
      if (mounted) toast(context, 'Gagal menyimpan: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final nav = NavInset.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([b, s]),
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _header(),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    switchInCurve: Curves.easeOutCubic,
                    child: b.phase == BuildPhase.idle
                        ? KeyedSubtree(key: const ValueKey('form'), child: _form(nav))
                        : KeyedSubtree(key: const ValueKey('progress'), child: _progress(nav)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 8, 6),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.accent, AppColors.accent2]),
            ),
            child: const Icon(Icons.build_circle_rounded, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Build App', style: AppFonts.ui(size: 22, weight: FontWeight.w800)),
                Text(
                  'Build Flutter, Native Android, dan Website jadi APK',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(size: 11.5, color: AppColors.dim),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _form(double nav) {
    return ListView(
      key: ValueKey('build-$_mode'),
      padding: EdgeInsets.fromLTRB(20, 10, 20, nav + 20),
      children: [
        if (_mode != 'home')
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _mode = 'home'),
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('Kembali ke Build App'),
            ),
          ),
        if (_mode == 'home') ...[
          const SizedBox(height: 10),
          Text('Pilih jenis build', style: AppFonts.ui(size: 14, weight: FontWeight.w800, color: AppColors.dim)),
          const SizedBox(height: 12),
          _choiceCard(
            icon: Icons.folder_zip_rounded,
            title: 'Build Zip To App',
            subtitle: 'Build Flutter & Native',
            detail: 'Upload ZIP project untuk dibuat menjadi APK.',
            onTap: () => setState(() => _mode = 'zip'),
          ),
          const SizedBox(height: 12),
          _choiceCard(
            icon: Icons.language_rounded,
            title: 'Build Web To App',
            subtitle: 'Build Website Jadi Apk',
            detail: 'Masukkan URL website dan opsional upload ikon aplikasi.',
            onTap: () => setState(() => _mode = 'website'),
          ),
        ],
        if (_mode == 'zip') ...[
          Text('Build Zip To App', style: AppFonts.ui(size: 20, weight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text('Upload satu file ZIP, lalu pilih tipe project.', style: AppFonts.ui(size: 12.5, color: AppColors.dim)),
          const SizedBox(height: 14),
          GlassCard(
            radius: 20,
            padding: const EdgeInsets.all(14),
            onTap: _pickZip,
            child: Row(children: [
              const Icon(Icons.folder_zip_rounded, size: 30, color: AppColors.cyan),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_zipPath == null ? 'Upload File ZIP' : _zipPath!.split(Platform.pathSeparator).last,
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: AppFonts.ui(size: 14, weight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('Pilih arsip .zip dari penyimpanan perangkat', style: AppFonts.ui(size: 11.5, color: AppColors.dim)),
              ])),
              if (_zipPath != null)
                IconButton(onPressed: () => setState(() => _zipPath = null), icon: const Icon(Icons.close_rounded))
              else
                const Icon(Icons.upload_file_rounded),
            ]),
          ),
          const SizedBox(height: 16),
          Text('Pilih tipe project', style: AppFonts.ui(size: 13, weight: FontWeight.w800, color: AppColors.dim)),
          const SizedBox(height: 9),
          Row(children: [
            Expanded(child: _typeCard('flutter', Icons.flutter_dash, 'Flutter', 'ZIP harus berisi pubspec.yaml dan lib/')),
            const SizedBox(width: 10),
            Expanded(child: _typeCard('native', Icons.android_rounded, 'Native Android', 'ZIP harus menyertakan gradlew dan settings.gradle')),
          ]),
          const SizedBox(height: 18),
          GlassButton(label: 'Mulai Build ZIP', icon: Icons.rocket_launch_rounded, expand: true, height: 54, onPressed: _start),
          const SizedBox(height: 20),
          _instructions(
            'Cara Menggunakan Build ZIP',
            _zipType == 'flutter'
                ? ['Siapkan project Flutter lalu kompres folder project menjadi ZIP.', 'Pastikan pubspec.yaml dan folder lib/ berada di root ZIP atau satu folder di dalamnya.', 'Pilih tipe Flutter, upload ZIP, lalu tekan Mulai Build ZIP.', 'Tunggu GitHub Actions selesai dan unduh APK dari hasil build.']
                : ['Siapkan project Android native yang memiliki gradlew dan settings.gradle.', 'Kompres folder project Android menjadi ZIP.', 'Pilih tipe Native Android, upload ZIP, lalu tekan Mulai Build ZIP.', 'Tunggu GitHub Actions selesai dan unduh APK dari hasil build.'],
          ),
        ],
        if (_mode == 'website') ...[
          Text('Build Web To App', style: AppFonts.ui(size: 20, weight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text('Bungkus website menjadi aplikasi Android.', style: AppFonts.ui(size: 12.5, color: AppColors.dim)),
          const SizedBox(height: 14),
          GlassField(controller: _url, label: 'URL website', hint: 'https://contoh.com', icon: Icons.link_rounded, keyboard: TextInputType.url),
          const SizedBox(height: 14),
          GlassField(controller: _name, label: 'Nama aplikasi', hint: 'Aplikasi Saya', icon: Icons.badge_rounded),
          const SizedBox(height: 14),
          Text('Ikon aplikasi', style: AppFonts.ui(size: 12, weight: FontWeight.w700, color: AppColors.dim)),
          const SizedBox(height: 7),
          GlassCard(
            tone: GlassTone.charcoal,
            radius: 18,
            padding: const EdgeInsets.all(12),
            onTap: _pickIcon,
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 58, height: 58, color: Colors.white.withAlpha(18),
                  child: _icon != null ? Image.file(File(_icon!), fit: BoxFit.cover, cacheWidth: 160)
                      : const Icon(Icons.add_photo_alternate_rounded, size: 27, color: Colors.white54),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_icon == null ? 'Upload foto/logo aplikasi' : 'Ikon dipilih', style: AppFonts.ui(size: 14, weight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text('Pilih gambar PNG/JPG, disarankan berbentuk persegi', style: AppFonts.ui(size: 11.5, color: AppColors.dim)),
              ])),
              if (_icon != null)
                IconButton(onPressed: () => setState(() => _icon = null), icon: const Icon(Icons.close_rounded))
              else
                const Icon(Icons.chevron_right_rounded),
            ]),
          ),
          const SizedBox(height: 18),
          GlassButton(label: 'Mulai Build Website', icon: Icons.rocket_launch_rounded, expand: true, height: 54, onPressed: _start),
          const SizedBox(height: 20),
          _instructions('Cara Menggunakan Build Website', [
            'Masukkan URL lengkap website, misalnya https://contoh.com.',
            'Masukkan nama aplikasi yang akan tampil di perangkat.',
            'Isi URL website, nama aplikasi, dan pilih foto/logo ikon.',
            'Tekan Mulai Build Website, tunggu proses GitHub Actions, lalu unduh APK.',
          ]),
        ],

      ],
    );
  }

  Widget _choiceCard({required IconData icon, required String title, required String subtitle, required String detail, required VoidCallback onTap}) {
    return GlassCard(
      radius: 24,
      padding: const EdgeInsets.all(18),
      onTap: onTap,
      child: Row(children: [
        Container(width: 54, height: 54, decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          gradient: const LinearGradient(colors: [AppColors.accent, AppColors.accent2]),
        ), child: Icon(icon, size: 28, color: Colors.white)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: AppFonts.ui(size: 16, weight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(subtitle, style: AppFonts.ui(size: 12, weight: FontWeight.w700, color: AppColors.cyan)),
          const SizedBox(height: 5),
          Text(detail, style: AppFonts.ui(size: 12, color: AppColors.dim, height: 1.4)),
        ])),
        const Icon(Icons.chevron_right_rounded),
      ]),
    );
  }

  Widget _typeCard(String value, IconData icon, String title, String subtitle) {
    final selected = _zipType == value;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: selected ? AppColors.accent.withAlpha(38) : Colors.white.withAlpha(8),
        border: Border.all(color: selected ? AppColors.accent : Colors.white.withAlpha(22), width: selected ? 1.5 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() => _zipType = value),
        child: Padding(padding: const EdgeInsets.all(13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 24, color: selected ? AppColors.accent : Colors.white70),
          const SizedBox(height: 8),
          Text(title, style: AppFonts.ui(size: 14, weight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(subtitle, style: AppFonts.ui(size: 11, color: AppColors.dim, height: 1.35)),
        ])),
      ),
    );
  }

  Widget _instructions(String title, List<String> lines) {
    return GlassCard(
      tone: GlassTone.charcoal,
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.menu_book_rounded, size: 20, color: AppColors.cyan),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: AppFonts.ui(size: 14, weight: FontWeight.w800))),
        ]),
        const SizedBox(height: 10),
        for (var i = 0; i < lines.length; i++)
          Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${i + 1}. ', style: AppFonts.ui(size: 12.5, weight: FontWeight.w800, color: AppColors.cyan)),
            Expanded(child: Text(lines[i], style: AppFonts.ui(size: 12.5, height: 1.4, color: Colors.white70))),
          ])),
      ]),
    );
  }

  String _elapsed() {
    final st = b.startedAt;
    if (st == null) return '';
    final d = (b.endedAt ?? DateTime.now()).difference(st);
    final m = d.inMinutes.toString().padLeft(2, '0');
    final sec = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }

  Widget _progress(double nav) {
    final failed = b.phase == BuildPhase.failed;
    final ok = b.phase == BuildPhase.success;
    return ListView(
      padding: EdgeInsets.fromLTRB(20, 10, 20, nav + 20),
      children: [
        GlassCard(
          tone: GlassTone.navy,
          radius: 28,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: failed
                        ? const Icon(Icons.error_rounded, color: AppColors.danger, size: 36)
                        : ok
                            ? const Icon(Icons.check_circle_rounded, color: AppColors.ok, size: 36)
                            : const Padding(padding: EdgeInsets.all(6), child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Proses Build Aplikasi', style: AppFonts.ui(size: 18, weight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(b.status, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppFonts.ui(size: 12.5, color: Colors.white70)),
                      ],
                    ),
                  ),
                  Text(_elapsed(), style: AppFonts.code(size: 13, weight: FontWeight.w700, color: Colors.white70)),
                ],
              ),
              if (b.busy) ...[
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: b.progress,
                    minHeight: 6,
                    color: Colors.white,
                    backgroundColor: Colors.white12,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text('${b.appName}', style: AppFonts.ui(size: 12, color: AppColors.dim)),
            ],
          ),
        ),
        if (b.steps.isNotEmpty) ...[
          const SizedBox(height: 14),
          GlassCard(
            tone: GlassTone.charcoal,
            radius: 24,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Langkah build', style: AppFonts.ui(size: 13, weight: FontWeight.w800, color: AppColors.dim)),
                const SizedBox(height: 8),
                for (final st in b.steps) _stepRow(st),
              ],
            ),
          ),
        ],
        if (failed) ...[
          const SizedBox(height: 14),
          GlassCard(
            tone: GlassTone.charcoal,
            radius: 24,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.danger),
                  const SizedBox(width: 8),
                  Text('Penyebab gagal', style: AppFonts.ui(size: 14, weight: FontWeight.w800, color: AppColors.danger)),
                ]),
                const SizedBox(height: 8),
                Text(b.errorText ?? 'Build gagal.', style: AppFonts.ui(size: 13.5, height: 1.45)),
                if (b.logExcerpt != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 300),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(110),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withAlpha(24)),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(b.logExcerpt!, style: AppFonts.code(size: 11, height: 1.4, color: Colors.white70)),
                    ),
                  ),
                ],
                if (b.logPath != null) ...[
                  const SizedBox(height: 12),
                  GlassButton(
                    label: 'Unduh log error',
                    icon: Icons.download_rounded,
                    filled: false,
                    onPressed: () async {
                      final bytes = await File(b.logPath!).readAsBytes();
                      await _saveFile('build-log.txt', bytes, 'Simpan log build');
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
        if (ok)
          for (final f in b.files) ...[
            const SizedBox(height: 14),
            GlassCard(
              tone: GlassTone.charcoal,
              radius: 24,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.android_rounded, color: AppColors.ok, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(f.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppFonts.ui(size: 14.5, weight: FontWeight.w800)),
                          Text(_size(f.size), style: AppFonts.ui(size: 12, color: AppColors.dim)),
                        ],
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  GlassButton(
                    label: 'Unduh APK',
                    icon: Icons.download_rounded,
                    expand: true,
                    onPressed: () async {
                      final bytes = await File(f.path).readAsBytes();
                      await _saveFile(f.name, bytes, 'Simpan APK');
                    },
                  ),
                ],
              ),
            ),
          ],
        const SizedBox(height: 18),
        if (b.busy)
          GlassButton(label: 'Batalkan pemantauan', icon: Icons.close_rounded, filled: false, expand: true, onPressed: b.cancel)
        else
          GlassButton(
            label: failed ? 'Kembali & coba lagi' : 'Build baru',
            icon: Icons.refresh_rounded,
            expand: true,
            onPressed: b.reset,
          ),
      ],
    );
  }

  String _size(int n) {
    if (n >= 1048576) return '${(n / 1048576).toStringAsFixed(1)} MB';
    if (n >= 1024) return '${(n / 1024).toStringAsFixed(0)} KB';
    return '$n B';
  }

  Widget _stepRow(BuildStep st) {
    Widget icon;
    if (st.status == 'completed') {
      if (st.conclusion == 'success') {
        icon = const Icon(Icons.check_circle_rounded, size: 18, color: AppColors.ok);
      } else if (st.conclusion == 'skipped') {
        icon = const Icon(Icons.remove_circle_outline_rounded, size: 18, color: Colors.white38);
      } else {
        icon = const Icon(Icons.cancel_rounded, size: 18, color: AppColors.danger);
      }
    } else if (st.status == 'in_progress') {
      icon = const SizedBox(width: 18, height: 18, child: Padding(padding: EdgeInsets.all(2), child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)));
    } else {
      icon = const Icon(Icons.radio_button_unchecked_rounded, size: 18, color: Colors.white30);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          icon,
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              st.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.ui(
                size: 13,
                weight: st.status == 'in_progress' ? FontWeight.w800 : FontWeight.w600,
                color: st.status == 'queued' ? Colors.white54 : Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Menampilkan konfigurasi build yang disediakan developer. Tidak ada unggah token atau build.yml.
class _GhSettingsBody extends StatelessWidget {
  const _GhSettingsBody();
  @override
  Widget build(BuildContext context) {
    final s = AppSettings.instance;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Konfigurasi Build', style: AppFonts.ui(size: 22, weight: FontWeight.w800)),
      const SizedBox(height: 10),
      Text('Token dan repository diambil dari konstanta developer saat aplikasi dikompilasi. Workflow build.yml harus sudah tersedia di repository.', style: AppFonts.ui(size: 13, color: AppColors.dim, height: 1.45)),
      const SizedBox(height: 16),
      Text('Akun: ${s.ghLogin}', style: AppFonts.ui(size: 13, weight: FontWeight.w700)),
      const SizedBox(height: 6),
      Text('Repository: ${s.ghRepo}', style: AppFonts.ui(size: 13, weight: FontWeight.w700)),
      const SizedBox(height: 14),
      if (!s.ghReady) Text('Konfigurasi belum diisi developer. Atur CODEGLASS_GITHUB_TOKEN, CODEGLASS_GITHUB_USERNAME, dan CODEGLASS_GITHUB_REPOSITORY saat build aplikasi.', style: AppFonts.ui(size: 12, color: AppColors.warn, height: 1.45)),
      const SizedBox(height: 14),
      GlassButton(label: 'Tutup', icon: Icons.check_rounded, expand: true, onPressed: () => Navigator.pop(context)),
    ]);
  }
}
