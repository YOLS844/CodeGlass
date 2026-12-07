import 'package:flutter/material.dart';

import '../services/store.dart';
import '../theme.dart';
import 'glass.dart';

class NewProjectResult {
  final String name;
  final ProjectTemplate template;
  const NewProjectResult(this.name, this.template);
}

class _TplInfo {
  final IconData icon;
  final Color color;
  final String desc;
  const _TplInfo(this.icon, this.color, this.desc);
}

const Map<ProjectTemplate, _TplInfo> _info = {
  ProjectTemplate.website: _TplInfo(Icons.language_rounded, Color(0xFF4FC3F7), 'HTML + CSS + JS'),
  ProjectTemplate.nodejs: _TplInfo(Icons.hub_rounded, Color(0xFF8BE9A8), 'Skrip Node.js'),
  ProjectTemplate.python: _TplInfo(Icons.terminal_rounded, Color(0xFFFFCB6B), 'Pyodide'),
  ProjectTemplate.javascript: _TplInfo(Icons.javascript_rounded, Color(0xFFFFD54F), 'JS murni'),
};

Future<NewProjectResult?> showNewProjectSheet(BuildContext context) {
  return showGlassSheet<NewProjectResult>(context, builder: (_) => const _NewProjectBody());
}

class _NewProjectBody extends StatefulWidget {
  const _NewProjectBody();

  @override
  State<_NewProjectBody> createState() => _NewProjectBodyState();
}

class _NewProjectBodyState extends State<_NewProjectBody> {
  final TextEditingController _name = TextEditingController();
  ProjectTemplate _t = ProjectTemplate.website;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final n = _name.text.trim();
    Navigator.pop(context, NewProjectResult(n.isEmpty ? 'proyek-baru' : n, _t));
  }

  Widget _tile(ProjectTemplate t) {
    final info = _info[t]!;
    final sel = t == _t;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _t = t),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: sel
                  ? [info.color.withAlpha(90), info.color.withAlpha(26)]
                  : [Colors.white.withAlpha(26), Colors.white.withAlpha(8)],
            ),
            border: Border.all(color: sel ? info.color.withAlpha(220) : Colors.white.withAlpha(40), width: sel ? 1.6 : 1),
            boxShadow: sel ? [BoxShadow(color: info.color.withAlpha(60), blurRadius: 18)] : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: info.color.withAlpha(46), shape: BoxShape.circle),
                child: Icon(info.icon, size: 21, color: info.color),
              ),
              const SizedBox(height: 10),
              Text(templateLabel(t), style: AppFonts.ui(size: 14, weight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(info.desc, style: AppFonts.ui(size: 11.5, color: AppColors.dim)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Proyek baru', style: AppFonts.ui(size: 24, weight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('Pilih jenis proyek lalu beri nama.', style: AppFonts.ui(size: 13, color: AppColors.dim)),
        const SizedBox(height: 18),
        GlassField(
          controller: _name,
          label: 'Nama proyek',
          hint: 'contoh: portofolio-saya',
          icon: Icons.folder_rounded,
          action: TextInputAction.done,
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 8),
          child: Text('Jenis proyek', style: AppFonts.ui(size: 12, weight: FontWeight.w700, color: AppColors.dim)),
        ),
        Row(children: [_tile(ProjectTemplate.website), const SizedBox(width: 10), _tile(ProjectTemplate.nodejs)]),
        const SizedBox(height: 10),
        Row(children: [_tile(ProjectTemplate.python), const SizedBox(width: 10), _tile(ProjectTemplate.javascript)]),
        const SizedBox(height: 20),
        GlassButton(label: 'Buat proyek', icon: Icons.add_rounded, expand: true, height: 52, onPressed: _submit),
      ],
    );
  }
}
