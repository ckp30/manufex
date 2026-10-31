import 'package:flutter/material.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/subscription/data/subscription_api.dart';
import 'package:manufex/subscription/portal_controller.dart';
import 'package:url_launcher/url_launcher.dart';

class StudioDownloadsPage extends StatelessWidget {
  const StudioDownloadsPage({required this.portal, super.key});

  final PortalController portal;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'UNDUHAN',
          style: TextStyle(
            color: AppColors.mint,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Aplikasi lantai produksi',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Operator masuk dengan NIK setelah membuat kata sandi dari email undangan.',
          style: TextStyle(color: AppColors.textMuted, height: 1.4),
        ),
        const SizedBox(height: 24),
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'APK Manufex',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 8),
                SelectableText(
                  appDownloadUrl,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => launchUrl(Uri.parse(appDownloadUrl)),
                  icon: const Icon(Icons.download_outlined),
                  label: const Text('Buka tautan unduhan'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.border),
          ),
          child: const Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Alur akses karyawan',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                SizedBox(height: 12),
                _Step(
                  index: '1',
                  text: 'Daftarkan karyawan di menu Karyawan.',
                ),
                _Step(
                  index: '2',
                  text: 'Karyawan membuka tautan email dan membuat kata sandi.',
                ),
                _Step(
                  index: '3',
                  text: 'Instal APK, lalu masuk dengan NIK + kata sandi.',
                ),
              ],
            ),
          ),
        ),
        if (portal.employees.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            '${portal.employees.length} karyawan terdaftar · ${portal.pendingInvites} undangan tertunda',
            style: const TextStyle(color: AppColors.textFaint),
          ),
        ],
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.index, required this.text});

  final String index;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.mintDim,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              index,
              style: const TextStyle(
                color: AppColors.mint,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
