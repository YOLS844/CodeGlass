import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'screens/shell.dart';
import 'services/engine.dart';
import 'services/settings.dart';
import 'services/storage_access.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettings.instance.load();
  await StorageAccess.refresh(); // sinkronkan status izin akses file
  Engine.instance.init(); // controller dibuat sinkron; HTML dimuat di latar belakang
  runApp(const CodeGlassApp());
}

/// Gulir halus ala iOS di seluruh aplikasi.
class _SmoothScroll extends MaterialScrollBehavior {
  const _SmoothScroll();
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
}

class CodeGlassApp extends StatelessWidget {
  const CodeGlassApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CodeGlass',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      scrollBehavior: const _SmoothScroll(),
      // WebView 1x1 piksel yang menjadi "mesin" cek syntax & runner JS/Python.
      builder: (context, child) => Stack(
        fit: StackFit.expand,
        children: [
          child ?? const SizedBox.shrink(),
          Positioned(
            right: 0,
            bottom: 0,
            width: 1,
            height: 1,
            child: WebViewWidget(controller: Engine.instance.controller),
          ),
        ],
      ),
      home: const _StartupGate(),
    );
  }
}


class _StartupGate extends StatefulWidget {
  const _StartupGate();
  @override
  State<_StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<_StartupGate> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1350))..forward();
  bool _showShell = false;
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1650), () { if (mounted) setState(() => _showShell = true); });
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    if (_showShell) return const Shell();
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Center(child: AnimatedBuilder(animation: _controller, builder: (context, _) {
        final t = Curves.easeOutBack.transform(_controller.value);
        return Opacity(opacity: _controller.value.clamp(0.0, 1.0).toDouble(), child: Transform.scale(scale: 0.72 + 0.28 * t, child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 104, height: 104, decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), boxShadow: [BoxShadow(color: Colors.white.withAlpha(28), blurRadius: 35, spreadRadius: 2)]), clipBehavior: Clip.antiAlias, child: Image.asset('assets/codeglass_icon.png', fit: BoxFit.cover)),
          const SizedBox(height: 22),
          Text('CodeGlass', style: AppFonts.ui(size: 28, weight: FontWeight.w800, letterSpacing: 0.3)),
          const SizedBox(height: 8),
          Text('CODE • CREATE • BUILD', style: AppFonts.ui(size: 10, weight: FontWeight.w700, color: AppColors.dim, letterSpacing: 2.2)),
          const SizedBox(height: 26),
          const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.cyan)),
        ])));
      })),
    );
  }
}
