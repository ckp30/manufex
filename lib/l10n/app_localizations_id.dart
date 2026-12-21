// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get feedback => 'Feedback';

  @override
  String get workOrder => 'Work order';

  @override
  String get workOrders => 'Work order';

  @override
  String get barcode => 'Barcode';

  @override
  String get admin => 'Admin';

  @override
  String get finishedAndReject => 'Quality Control';

  @override
  String get oneReject => '1 reject';

  @override
  String get inbound => 'Inbound';

  @override
  String get outbound => 'Outbound';

  @override
  String get settings => 'Pengaturan';

  @override
  String get myAccount => 'Akun saya';

  @override
  String get accountInfo => 'Informasi akun';

  @override
  String get accountProfile => 'Profil akun';

  @override
  String get preferences => 'Pengaturan';

  @override
  String get language => 'Bahasa';

  @override
  String get storage => 'Penyimpanan';

  @override
  String get versionInfo => 'Informasi versi aplikasi';

  @override
  String get autoUpdate => 'Perbarui versi otomatis';

  @override
  String get help => 'Bantuan';

  @override
  String get helpCenter => 'Pusat bantuan';

  @override
  String get contact => 'Kontak';

  @override
  String get subscription => 'Langganan';

  @override
  String get pricingPlans => 'Paket harga';

  @override
  String get username => 'NIK / nomor induk';

  @override
  String get role => 'Peran';

  @override
  String get accountId => 'ID akun';

  @override
  String get name => 'Nama';

  @override
  String get issuedAccount =>
      'Akun ini diterbitkan oleh organisasi. Aplikasi tidak membuat akun sendiri.';

  @override
  String get languageSaved =>
      'Pilihan bahasa berlaku di seluruh tampilan dan disimpan di perangkat ini.';

  @override
  String get storageBody => 'Ukuran cache data operasional di perangkat ini.';

  @override
  String get clearCache => 'Hapus cache';

  @override
  String get clearCacheBody =>
      'Ini menghapus cache catatan produksi, mutu, gudang, dan inventori di perangkat ini. Sesi login tetap aktif. Catatan di server organisasi tidak berubah. Data lokal dapat diisi ulang saat sinkron berikutnya.';

  @override
  String get cancel => 'Batal';

  @override
  String get clearCacheFailed => 'Cache tidak terhapus.';

  @override
  String get clearCacheDone => 'Cache dihapus.';

  @override
  String get reloadDummyData => 'Muat ulang data dummy';

  @override
  String get reloadDummyDataBody =>
      'Menghapus data trial lokal lalu mengisi ulang WO, SO, BOM, dan event SOP sample. Sesi login tetap aktif. Data server tidak berubah.';

  @override
  String get reloadDummyDataDone => 'Data dummy dimuat ulang.';

  @override
  String get reloadDummyDataFailed => 'Data dummy gagal dimuat ulang.';

  @override
  String get versionBody => 'Versi yang terpasang di perangkat ini.';

  @override
  String get autoUpdateBody =>
      'Saat aktif, aplikasi memeriksa manifest rilis Cloudflare organisasi dan dapat mengunduh serta memasang APK Android terbaru.';

  @override
  String get helpBody =>
      'Pindai barcode untuk menghitung produksi, memeriksa mutu, atau menerima barang gudang sesuai peran akun Anda.';

  @override
  String get privacy => 'Kebijakan Privasi';

  @override
  String get terms => 'Ketentuan Penggunaan';

  @override
  String get policyRead =>
      'Saya sudah membaca Kebijakan Privasi dan Ketentuan Penggunaan.';

  @override
  String get contactBody =>
      'Hubungi administrator yang menerbitkan akun ini. Sebutkan nama pengguna di bawah saat meminta bantuan.';

  @override
  String get feedbackHint => 'Tulis masukan untuk organisasi';

  @override
  String get sendFeedback => 'Kirim masukan';

  @override
  String get feedbackEmpty => 'Tulis masukan terlebih dahulu.';

  @override
  String get feedbackIntro =>
      'Masukan dibagikan dari perangkat ini ke aplikasi yang Anda pilih.';

  @override
  String get back => 'Kembali';

  @override
  String get profile => 'Profil';

  @override
  String get logOut => 'Keluar';

  @override
  String get signIn => 'Masuk';

  @override
  String get signInSubtitle => 'Masuk ke lini produksi atau gudang.';

  @override
  String get enterUsername => 'Isi NIK / nomor induk';

  @override
  String get password => 'Kata sandi';

  @override
  String get enterPassword => 'Isi kata sandi';

  @override
  String get showPassword => 'Tampilkan kata sandi';

  @override
  String get hidePassword => 'Sembunyikan kata sandi';

  @override
  String get accessDenied => 'Akses ditolak';

  @override
  String get roleCannotOpen => 'Peran Anda tidak dapat membuka area ini.';

  @override
  String get goToMyArea => 'Ke area saya';

  @override
  String get mobileOnlyTitle => 'Hanya di perangkat ponsel';

  @override
  String get mobileOnlyBody =>
      'Akses web untuk aplikasi operasional Manufex diblokir. Aplikasi hanya dapat diakses di perangkat ponsel (Android & iOS). Akses web dikhususkan untuk portal langganan.';

  @override
  String get webPortalAccessHint =>
      'Gunakan browser web hanya untuk mengakses portal langganan (subscription portal).';

  @override
  String get versionLabel => 'Versi';

  @override
  String get startupFailed =>
      'Manufex tidak dapat dimulai. Tutup aplikasi lalu coba lagi.';

  @override
  String get productionLine => 'Lini produksi';

  @override
  String get trackingDashboard => 'Dashboard produksi';

  @override
  String get workOrderProgress => 'Progress work order';

  @override
  String get recentBoxes => 'Box terbaru';

  @override
  String get activeOrders => 'WO aktif';

  @override
  String get closedOrders => 'WO selesai';

  @override
  String get openBoxes => 'Box terbuka';

  @override
  String get inTransitBoxes => 'Dalam perjalanan';

  @override
  String get completedBoxes => 'Box selesai';

  @override
  String get warehouseReceived => 'Diterima gudang';

  @override
  String get rejectUnits => 'Unit reject';

  @override
  String get repairQueue => 'Antrian / selesai';

  @override
  String get openOrder => 'Berjalan';

  @override
  String get closedOrder => 'Selesai';

  @override
  String get reconnectPrinter => 'Sambungkan ulang printer';

  @override
  String get bluetoothDevices => 'Perangkat Bluetooth';

  @override
  String get nearbyBluetoothHint =>
      'Perangkat yang sudah dipasangkan. Nyalakan tombol untuk menyambungkan, matikan untuk memutus.';

  @override
  String get noBluetoothDevices =>
      'Tidak ada perangkat di sekitar. Pasangkan printer di pengaturan ponsel, lalu muat ulang.';

  @override
  String get bluetoothUnavailable =>
      'Bluetooth tidak tersedia. Nyalakan Bluetooth lalu coba lagi.';

  @override
  String get refresh => 'Muat ulang';

  @override
  String get couldNotConnectPrinter => 'Printer ini tidak dapat disambungkan.';

  @override
  String get findBluetoothDevice => 'Cari perangkat';

  @override
  String get countFinishedGoods => 'Hitung barang jadi';

  @override
  String get tryAgain => 'Coba lagi';

  @override
  String get waitingForBarcode => 'Menunggu scan barcode';

  @override
  String get workOrderDetected =>
      'Terdeteksi otomatis dari barcode. Barang acak langsung pindah work order.';

  @override
  String get choosePcsPerPack => 'Pilih pcs per kemasan';

  @override
  String get pcsPerPack => 'Pcs per kemasan';

  @override
  String get custom => 'Kustom';

  @override
  String get enterPcsPerPack => 'Isi pcs per kemasan';

  @override
  String get customCapacity => 'Kapasitas kustom';

  @override
  String get mixBox => 'Box campuran';

  @override
  String get mixBoxHint =>
      'Sisa di bawah 12 bisa dicampur dengan produk serupa yang beda tipe.';

  @override
  String get closeMixBox => 'Tutup box campuran';

  @override
  String get use => 'Pakai';

  @override
  String get dailyBatch => 'Batch harian';

  @override
  String get target => 'Target';

  @override
  String get noWorkOrder => 'Tidak ada work order';

  @override
  String get scanCounting => 'Hitungan scan';

  @override
  String get noOpenBox => 'Tidak ada box terbuka';

  @override
  String get productOngoing => 'Produk berjalan';

  @override
  String get batchComplete => 'Batch selesai';

  @override
  String get totalsTitle => 'Total per work order';

  @override
  String get totalsSubtitle =>
      'Jumlah yang sudah discan. Tidak berubah saat pemindaian.';

  @override
  String get noWorkOrdersYet => 'Belum ada work order.';

  @override
  String get productFallback => 'Produk';

  @override
  String get historyTitle => 'Riwayat produk';

  @override
  String get boxContentHistory => 'Riwayat isi box';

  @override
  String get boxContentHistorySubtitle => 'Isi box yang sudah discan.';

  @override
  String get noBoxContents => 'Belum ada isi box.';

  @override
  String get rejectHistory => 'Riwayat reject';

  @override
  String get rejectHistorySubtitle => 'Produk yang dipindai sebagai reject.';

  @override
  String get cameraUnavailable => 'Kamera tidak tersedia.';

  @override
  String get cameraUnavailableScan =>
      'Kamera tidak tersedia. Gunakan Cari atau Galeri.';

  @override
  String get cameraUnavailableBox =>
      'Kamera tidak tersedia. Izinkan akses kamera untuk memindai box.';

  @override
  String get alignCode => 'Arahkan kode';

  @override
  String get gallery => 'Galeri';

  @override
  String get search => 'Cari';

  @override
  String get packingTarget => 'Target packing';

  @override
  String get waitingScan => 'Menunggu scan';

  @override
  String get scanDetectsOrder =>
      'Scan barcode. Work order terdeteksi otomatis.';

  @override
  String get scanMovesOrder =>
      'Scan barcode barang. Work order berpindah otomatis.';

  @override
  String get searchBarcode => 'Cari barcode';

  @override
  String get productOrBarcode => 'Nama produk atau barcode';

  @override
  String get noMatchingBarcode => 'Tidak ada barcode yang cocok.';

  @override
  String get noCodeInPhoto => 'Tidak ada barcode atau QR di foto ini.';

  @override
  String get add => 'Tambah';

  @override
  String get create => 'Buat';

  @override
  String get update => 'Perbarui';

  @override
  String get delete => 'Hapus';

  @override
  String get workOrderHint =>
      'Operator melihat daftar ini di lini produksi. Barcode disalin dari produk katalog dengan nama yang sama.';

  @override
  String get editWorkOrder => 'Ubah work order';

  @override
  String get deleteWorkOrder => 'Hapus work order';

  @override
  String get createWorkOrder => 'Buat work order';

  @override
  String get updateWorkOrder => 'Perbarui work order';

  @override
  String get workOrderNumber => 'Nomor work order';

  @override
  String get productName => 'Nama produk';

  @override
  String get barcodeFromCatalog => 'Barcode diisi dari nama produk di katalog.';

  @override
  String get targetQuantity => 'Jumlah target';

  @override
  String get noCatalogBarcode =>
      'Tidak ada barcode katalog untuk nama produk ini.';

  @override
  String get addProduct => 'Tambah produk';

  @override
  String get createWorkOrdersHint => 'Buat work order untuk lini produksi';

  @override
  String get registered => 'Terdaftar';

  @override
  String get notRegistered => 'Tidak terdaftar';

  @override
  String get products => 'Produk';

  @override
  String get catalog => 'Katalog';

  @override
  String get formula => 'Formula';

  @override
  String get shortages => 'Kekurangan';

  @override
  String get history => 'Riwayat';

  @override
  String get labelTemplate => 'Label';

  @override
  String get labelTemplateHint =>
      'Atur judul dan baris yang tercetak pada label box.';

  @override
  String get labelPreview => 'Pratinjau label';

  @override
  String get labelTitle => 'Judul';

  @override
  String get labelSubtitle => 'Subjudul';

  @override
  String get showWorkOrder => 'Tampilkan work order';

  @override
  String get showBoxNumber => 'Tampilkan nomor box';

  @override
  String get showQuantity => 'Tampilkan jumlah';

  @override
  String get showDetail => 'Tampilkan isi campuran';

  @override
  String get showQr => 'Tampilkan QR';

  @override
  String get showPayload => 'Tampilkan teks QR';

  @override
  String get saveTemplate => 'Simpan template';

  @override
  String get templateSaved => 'Template label tersimpan.';

  @override
  String get templateTitleRequired => 'Judul label wajib diisi.';

  @override
  String get testPrint => 'Uji cetak label';

  @override
  String get testPrintSent => 'Label uji terkirim ke printer.';

  @override
  String get workOrderTarget => 'Target work order';

  @override
  String get shortageQuantity => 'Jumlah kekurangan';

  @override
  String get shortageHint =>
      'Membandingkan target work order dengan jumlah yang sudah dipindai.';

  @override
  String get noShortages => 'Tidak ada kekurangan work order.';

  @override
  String get noProductsYet => 'Belum ada produk.';

  @override
  String get deleteProduct => 'Hapus produk';

  @override
  String get updateProduct => 'Perbarui produk';

  @override
  String get createProduct => 'Buat produk';

  @override
  String get qualityControl => 'Kendali mutu';

  @override
  String get finishedAndRejectBody =>
      'Quality Control berperan memisahkan barang lolos dan barang reject. Barang lolos dilanjutkan ke operator produksi untuk dikemas, sedangkan barang reject dipindai di sini ke dalam box campuran reject, dicetakkan QR reject melalui printer thermal, dan dipantau di stok perbaikan.';

  @override
  String get scanRejectProduct => 'Scan produk reject';

  @override
  String get rejectPacking => 'Box campuran reject';

  @override
  String get noOpenRejectBox =>
      'Belum ada box campuran reject yang sedang diisi.';

  @override
  String get sealRejectBox => 'Buat & cetak QR reject';

  @override
  String get printRejectQr => 'Cetak QR';

  @override
  String get repairStock => 'Stok perbaikan';

  @override
  String get repairStockBody =>
      'Pindai atau masukkan QR box reject untuk mengubah tahap perbaikan.';

  @override
  String get noRepairBoxesYet => 'Belum ada box di stok perbaikan.';

  @override
  String get waitingRepair => 'Menunggu perbaikan';

  @override
  String get repairingNow => 'Sedang diperbaiki';

  @override
  String get repairFinished => 'Selesai diperbaiki';

  @override
  String get rejectQrLabel => 'QR atau nomor box reject';

  @override
  String get findRepair => 'Cari';

  @override
  String get startRepair => 'Mulai perbaikan';

  @override
  String get finishRepair => 'Selesai diperbaiki';

  @override
  String get returnToRepairStock => 'Kembali ke stok';

  @override
  String get rejectScans => 'Scan reject';

  @override
  String get noRejectsYet => 'Belum ada produk reject yang dipindai.';

  @override
  String get rejectRecorded => 'Reject tercatat';

  @override
  String get scanRejectTitle => 'Scan produk reject';

  @override
  String get scanRejectHint =>
      'Scan barang reject. Satu scan masuk ke box reject.';

  @override
  String get exportExcel => 'Ekspor Excel';

  @override
  String get totalFinished => 'Total selesai';

  @override
  String get totalReject => 'Total reject';

  @override
  String get excelFailed => 'Laporan Excel gagal dibuat.';

  @override
  String get warehouse => 'Gudang';

  @override
  String get productionStock => 'Stok produksi';

  @override
  String get noReceivedOrders => 'Belum ada order yang diterima.';

  @override
  String get matches => 'Sesuai';

  @override
  String get notYetMatching => 'Belum sesuai';

  @override
  String get scanInboundBox => 'Scan box inbound';

  @override
  String get buyerReturn => 'Pengembalian buyer';

  @override
  String get receipts => 'Penerimaan';

  @override
  String get noBoxesReceived => 'Belum ada box yang diterima.';

  @override
  String get warehouseSearch => 'Cari barang';

  @override
  String get warehouseSearchHint => 'Nama barang di gudang';

  @override
  String get warehouseSearchAction => 'Cari';

  @override
  String get warehouseSearchWaiting => 'Membaca box di gudang...';

  @override
  String get warehouseItemMissing => 'Barang itu tidak ada di stok gudang.';

  @override
  String get buyerName => 'Nama buyer';

  @override
  String get quantity => 'Jumlah';

  @override
  String get save => 'Simpan';

  @override
  String get scanOutboundBox => 'Scan box outbound';

  @override
  String get scanInboundBoxTitle => 'Scan box inbound';

  @override
  String get outboundHint =>
      'Isi demand buyer, lalu scan box. Invoice dibuat saat isi box sama dengan demand.';

  @override
  String get demandPcs => 'Demand (pcs)';

  @override
  String get scanBox => 'Scan box';

  @override
  String get createInvoice => 'Buat invoice';

  @override
  String get chooseProduct => 'Pilih produk.';

  @override
  String get boxNotFound => 'Box tidak ditemukan.';

  @override
  String get boxManifest => 'Manifes box';

  @override
  String get confirmReceipt => 'Konfirmasi penerimaan';

  @override
  String get receiptSaved => 'Penerimaan disimpan. Stok diperbarui.';

  @override
  String get expectedQty => 'Jumlah diharapkan';

  @override
  String get boxNo => 'No. box';

  @override
  String get checkForUpdates => 'Periksa pembaruan';

  @override
  String get checkingForUpdates => 'Memeriksa pembaruan...';

  @override
  String get updateUpToDate => 'Aplikasi sudah terbaru';

  @override
  String get updateUpToDateBody =>
      'Anda sudah menggunakan versi terbaru yang tersedia.';

  @override
  String get updateAvailableTitle => 'Pembaruan tersedia';

  @override
  String get updateAvailableBody =>
      'Versi lebih baru tersedia. Unduh dan pasang sekarang?';

  @override
  String get updateRequiredTitle => 'Pembaruan wajib';

  @override
  String get updateRequiredBody =>
      'Versi ini tidak lagi didukung. Perbarui aplikasi untuk melanjutkan.';

  @override
  String get downloadUpdate => 'Unduh pembaruan';

  @override
  String get downloadingUpdate => 'Mengunduh pembaruan...';

  @override
  String get installUpdate => 'Pasang pembaruan';

  @override
  String get installUpdateBody =>
      'APK sudah diunduh. Pasang untuk menyelesaikan pembaruan.';

  @override
  String get updateReadyToInstall => 'Pembaruan siap dipasang';

  @override
  String get currentVersionLabel => 'Versi saat ini';

  @override
  String get latestVersionLabel => 'Versi terbaru';

  @override
  String get releaseNotesLabel => 'Catatan rilis';

  @override
  String get updateNow => 'Perbarui sekarang';

  @override
  String get updateLater => 'Nanti';

  @override
  String get openInstallSettings => 'Buka pengaturan instalasi';

  @override
  String get updateManifestNotConfigured =>
      'URL manifest pembaruan belum dikonfigurasi.';

  @override
  String get updateCheckFailed => 'Gagal memeriksa pembaruan.';

  @override
  String get updateDownloadFailed => 'Gagal mengunduh pembaruan.';

  @override
  String get updateInstallFailed => 'Gagal membuka installer.';

  @override
  String get updateInstallPermissionBody =>
      'Izinkan Manufex memasang pembaruan aplikasi, lalu coba lagi.';

  @override
  String get noReleaseNotes => 'Tidak ada catatan rilis.';
}
