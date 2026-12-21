import 'package:flutter/material.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';

class SopStep {
  const SopStep({required this.title, required this.detail});

  final String title;
  final String detail;
}

List<SopStep> sopStepsFor(UserRole role) {
  return switch (role) {
    UserRole.sales => const [
      SopStep(
        title: 'Entry Sales Order',
        detail:
            'Masukkan PO buyer: item, qty, target date, spesifikasi, alamat.',
      ),
      SopStep(
        title: 'Pricing & credit check',
        detail: 'Validasi harga minimum dan limit kredit buyer.',
      ),
      SopStep(
        title: 'Konfirmasi ke buyer',
        detail: 'Kirim SO confirmation setelah jadwal PPIC tersedia.',
      ),
      SopStep(
        title: 'Order tracking',
        detail: 'Pantau status SO dan update buyer jika terlambat.',
      ),
    ],
    UserRole.ppic => const [
      SopStep(
        title: 'Pemeriksaan demand',
        detail: 'Tinjau SO berstatus pending planning.',
      ),
      SopStep(
        title: 'MRP run',
        detail: 'Hitung kebutuhan bahan vs stok on-hand dan on-order.',
      ),
      SopStep(
        title: 'Purchase requisition',
        detail: 'Terbitkan PR otomatis jika bahan kurang.',
      ),
      SopStep(
        title: 'Work order & release',
        detail: 'Buat WO, set target start/end, lalu release ke lantai.',
      ),
    ],
    UserRole.operator => const [
      SopStep(
        title: 'Start WO',
        detail: 'Buka WO released dan tekan Start WO.',
      ),
      SopStep(
        title: 'Input progress',
        detail: 'Scan hasil jadi (good product) tiap shift/jam.',
      ),
      SopStep(
        title: 'Complete WO',
        detail:
            'WO tertutup otomatis saat target tercapai. Tombol Complete '
            'hanya aktif setelah target terpenuhi + konfirmasi.',
      ),
    ],
    UserRole.waterSpider => const [
      SopStep(
        title: 'Issue material',
        detail: 'Catat konsumsi bahan baku ke proses produksi.',
      ),
      SopStep(
        title: 'Downtime',
        detail: 'Catat henti mesin / downtime saat proses berjalan.',
      ),
      SopStep(title: 'Scrap', detail: 'Catat kuantitas scrap/material rusak.'),
    ],
    UserRole.qualityControl => const [
      SopStep(
        title: 'Antrean inspeksi',
        detail: 'Buka daftar In-Line / Final Inspection.',
      ),
      SopStep(
        title: 'Input hasil',
        detail: 'Catat passed, rework, dan rejected.',
      ),
      SopStep(title: 'Quarantine', detail: 'Kunci batch/lot yang gagal QC.'),
      SopStep(
        title: 'Release goods',
        detail: 'Lolos QC → Available for FG + CoA/label.',
      ),
    ],
    UserRole.warehouseStaff => const [
      SopStep(
        title: 'Putaway',
        detail: 'Scan barang QC-passed dan set lokasi rak/bin.',
      ),
      SopStep(
        title: 'Generate pick list',
        detail: 'Buat pick list dari SO/demand siap kirim.',
      ),
      SopStep(
        title: 'Picking & packing',
        detail: 'Scan verifikasi item/qty sebelum packing.',
      ),
      SopStep(
        title: 'Delivery Order',
        detail: 'Dispatch DO dan kurangi stok finished goods.',
      ),
    ],
    UserRole.admin => const [
      SopStep(
        title: 'Hak akses user',
        detail: 'Kelola role karyawan di Studio.',
      ),
      SopStep(
        title: 'Master data',
        detail: 'Kunci/perbarui BOM, katalog, dan aturan master.',
      ),
      SopStep(title: 'Audit log', detail: 'Tinjau riwayat transaksi kritikal.'),
      SopStep(
        title: 'Maintenance',
        detail: 'Pastikan sync sehat dan data integer.',
      ),
    ],
    UserRole.inventory => const [
      SopStep(
        title: 'Master bahan',
        detail: 'Kelola UoM, item inventory, dan stok on-hand.',
      ),
      SopStep(title: 'BOM aktif', detail: 'Jaga formula BOM untuk MRP PPIC.'),
    ],
  };
}

class SopChecklistCard extends StatelessWidget {
  const SopChecklistCard({required this.role, super.key});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final steps = sopStepsFor(role);
    return Card(
      color: AppColors.surfaceHigh.withValues(alpha: 0.65),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SOP · ${role.displayLabel}',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < steps.length; i++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: AppColors.mint.withValues(alpha: 0.2),
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.mint,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          steps[i].title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          steps[i].detail,
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (i < steps.length - 1) const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}
