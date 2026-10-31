import 'package:flutter/material.dart';
import 'package:manufex/app/branding/manufex_loading.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/app/theme/app_theme.dart';
import 'package:manufex/app/theme/mesh_background.dart';

/// Temporary web preview: `flutter run -d web-server -t lib/loading_preview_main.dart --web-port=8099`
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LoadingPreviewApp());
}

class LoadingPreviewApp extends StatelessWidget {
  const LoadingPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const _PreviewPage(),
    );
  }
}

class _PreviewPage extends StatelessWidget {
  const _PreviewPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MeshBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 48),
            children: [
              const Text(
                'Manufex loading — preview web',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Compact · Medium · Hero',
                style: TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 36),
              _Card(
                title: 'Compact (tombol / refresh)',
                child: const Center(
                  child: ManufexLoading(size: ManufexLoadingSize.compact),
                ),
              ),
              const SizedBox(height: 20),
              _Card(
                title: 'Medium (panel / halaman)',
                child: const Center(
                  child: ManufexLoading(
                    size: ManufexLoadingSize.medium,
                    label: 'Memuat analisis…',
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _Card(
                title: 'Hero (full screen)',
                child: const SizedBox(
                  height: 320,
                  child: ManufexLoadingScreen(
                    label: 'Memuat Manufex…',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface.withValues(alpha: 0.9),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppColors.mint,
                fontWeight: FontWeight.w800,
                fontSize: 13,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}
