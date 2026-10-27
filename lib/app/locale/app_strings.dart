import 'package:flutter/widgets.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';

class AppStrings {
  const AppStrings(this.indonesian);

  final bool indonesian;

  static const supportedLocales = [Locale('id'), Locale('en')];

  static AppStrings of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_AppStringsScope>();
    return scope?.strings ?? const AppStrings(true);
  }

  String get settings => indonesian ? 'Pengaturan' : 'Settings';
  String get myAccount => indonesian ? 'Akun saya' : 'My account';
  String get accountInfo =>
      indonesian ? 'Informasi akun' : 'Account information';
  String get accountProfile => indonesian ? 'Profil akun' : 'Account profile';
  String get preferences => indonesian ? 'Pengaturan' : 'Preferences';
  String get language => indonesian ? 'Bahasa' : 'Language';
  String get storage => indonesian ? 'Penyimpanan' : 'Storage';
  String get versionInfo =>
      indonesian ? 'Informasi versi aplikasi' : 'App version';
  String get autoUpdate =>
      indonesian ? 'Perbarui versi otomatis' : 'Update automatically';
  String get help => indonesian ? 'Bantuan' : 'Help';
  String get helpCenter => indonesian ? 'Pusat bantuan' : 'Help center';
  String get contact => indonesian ? 'Kontak' : 'Contact';
  String get subscription => indonesian ? 'Langganan' : 'Subscription';
  String get pricingPlans => indonesian ? 'Paket harga' : 'Pricing plans';
  String get feedback => 'Feedback';
  String get username => indonesian ? 'Nama pengguna' : 'Username';
  String get role => indonesian ? 'Peran' : 'Role';
  String get accountId => indonesian ? 'ID akun' : 'Account ID';
  String get name => indonesian ? 'Nama' : 'Name';
  String get issuedAccount => indonesian
      ? 'Akun ini diterbitkan oleh organisasi. Aplikasi tidak membuat akun sendiri.'
      : 'This account was issued by the organization. The app does not create accounts.';
  String get languageSaved => indonesian
      ? 'Pilihan bahasa berlaku di seluruh tampilan dan disimpan di perangkat ini.'
      : 'The language applies to the whole app and is stored on this device.';
  String get storageBody => indonesian
      ? 'Data operasional di perangkat ini.'
      : 'Operational data stored on this device.';
  String get erase =>
      indonesian ? 'Hapus data di perangkat ini' : 'Erase data on this device';
  String get eraseBody => indonesian
      ? 'Ini menghapus catatan produksi, mutu, dan gudang di perangkat ini, membersihkan sesi, lalu mengeluarkan Anda. Catatan yang sudah tersinkron di server organisasi tetap ada. Akun yang diterbitkan tidak dihapus.'
      : 'This removes production, quality, and warehouse records on this device, clears the session, and signs you out. Records already synced to the organization server stay there. The issued account is not deleted.';
  String get cancel => indonesian ? 'Batal' : 'Cancel';
  String get eraseFailed => indonesian
      ? 'Data di perangkat ini tidak terhapus.'
      : 'Could not erase data on this device.';
  String get versionBody => indonesian
      ? 'Versi yang terpasang di perangkat ini.'
      : 'The version installed on this device.';
  String get autoUpdateBody => indonesian
      ? 'Pilihan ini tersimpan di perangkat. Pembaruan aplikasi tetap diterbitkan oleh organisasi.'
      : 'This choice is stored on the device. App updates are still published by the organization.';
  String get helpBody => indonesian
      ? 'Pindai barcode untuk menghitung produksi, memeriksa mutu, atau menerima barang gudang sesuai peran akun Anda.'
      : 'Scan a barcode to count production, check quality, or receive warehouse goods for the role on your account.';
  String get privacy => indonesian ? 'Kebijakan Privasi' : 'Privacy Policy';
  String get terms => indonesian ? 'Ketentuan Penggunaan' : 'Terms of Use';
  String get policyRead => indonesian
      ? 'Saya sudah membaca Kebijakan Privasi dan Ketentuan Penggunaan.'
      : 'I have read the Privacy Policy and the Terms of Use.';
  String get contactBody => indonesian
      ? 'Hubungi administrator yang menerbitkan akun ini. Sebutkan nama pengguna di bawah saat meminta bantuan.'
      : 'Contact the administrator who issued this account. Quote the username below when you ask for help.';
  String get feedbackHint => indonesian
      ? 'Tulis masukan untuk organisasi'
      : 'Write feedback for the organization';
  String get sendFeedback => indonesian ? 'Kirim masukan' : 'Send feedback';
  String get feedbackEmpty => indonesian
      ? 'Tulis masukan terlebih dahulu.'
      : 'Write the feedback first.';
  String get feedbackIntro => indonesian
      ? 'Masukan dibagikan dari perangkat ini ke aplikasi yang Anda pilih.'
      : 'Feedback is shared from this device through an app you choose.';

  String get back => indonesian ? 'Kembali' : 'Back';
  String get profile => indonesian ? 'Profil' : 'Profile';
  String get logOut => indonesian ? 'Keluar' : 'Log out';
  String get signIn => indonesian ? 'Masuk' : 'Sign in';
  String get signInSubtitle => indonesian
      ? 'Masuk ke lini produksi atau gudang.'
      : 'Sign in to the production or warehouse floor.';
  String get enterUsername =>
      indonesian ? 'Isi nama pengguna' : 'Enter a username';
  String get password => indonesian ? 'Kata sandi' : 'Password';
  String get enterPassword =>
      indonesian ? 'Isi kata sandi' : 'Enter a password';
  String get showPassword =>
      indonesian ? 'Tampilkan kata sandi' : 'Show password';
  String get hidePassword =>
      indonesian ? 'Sembunyikan kata sandi' : 'Hide password';
  String get mockAccounts => indonesian
      ? 'Akun percobaan\n'
            'operator / operator123  → Lini produksi\n'
            'admin / admin123  → Admin\n'
            'quality / quality123  → Kendali mutu\n'
            'warehouse / warehouse123  → Penerimaan gudang\n'
            'inventory / inventory123  → Stok bahan dan barang perlengkapan'
      : 'Mock accounts\n'
            'operator / operator123  → Production Line\n'
            'admin / admin123  → Admin\n'
            'quality / quality123  → Quality Control\n'
            'warehouse / warehouse123  → Warehouse Receipt\n'
            'inventory / inventory123  → Materials and supplies stock';
  String get accessDenied => indonesian ? 'Akses ditolak' : 'Access denied';
  String get roleCannotOpen => indonesian
      ? 'Peran Anda tidak dapat membuka area ini.'
      : 'Your role cannot open this area.';
  String get goToMyArea => indonesian ? 'Ke area saya' : 'Go to my area';
  String get mobileOnlyTitle => indonesian
      ? 'Hanya di perangkat ponsel'
      : 'Mobile phone only';
  String get mobileOnlyBody => indonesian
      ? 'Akses web untuk aplikasi operasional Manufex diblokir. Aplikasi hanya dapat diakses di perangkat ponsel (Android & iOS). Akses web dikhususkan untuk portal langganan.'
      : 'Web access to the Manufex operational app is blocked. The app can only be accessed on a mobile phone (Android & iOS). Web access is reserved for the subscription portal.';
  String get webPortalAccessHint => indonesian
      ? 'Gunakan browser web hanya untuk mengakses portal langganan (subscription portal).'
      : 'Use a web browser only to access the subscription portal.';
  String get versionLabel => indonesian ? 'Versi' : 'Version';
  String get startupFailed => indonesian
      ? 'Manufex tidak dapat dimulai. Tutup aplikasi lalu coba lagi.'
      : 'Manufex could not start. Close the app and try again.';

  String roleName(UserRole role) => switch (role) {
    UserRole.operator =>
      indonesian ? 'Operator produksi' : 'Production operator',
    UserRole.warehouseStaff => indonesian ? 'Staf gudang' : 'Warehouse staff',
    UserRole.qualityControl => indonesian ? 'Kendali mutu' : 'Quality control',
    UserRole.admin => 'Admin',
    UserRole.inventory => indonesian ? 'Inventory' : 'Inventory',
  };

  String get productionLine => indonesian ? 'Lini produksi' : 'Production Line';
  String get reconnectPrinter =>
      indonesian ? 'Sambungkan ulang printer' : 'Reconnect printer';
  String get bluetoothDevices =>
      indonesian ? 'Perangkat Bluetooth' : 'Bluetooth devices';
  String get nearbyBluetoothHint => indonesian
      ? 'Perangkat yang sudah dipasangkan. Nyalakan tombol untuk menyambungkan, matikan untuk memutus.'
      : 'Paired devices nearby. Turn a switch on to connect, or off to disconnect.';
  String get noBluetoothDevices => indonesian
      ? 'Tidak ada perangkat di sekitar. Pasangkan printer di pengaturan ponsel, lalu muat ulang.'
      : 'No devices nearby. Pair the printer in phone settings, then refresh.';
  String get bluetoothUnavailable => indonesian
      ? 'Bluetooth tidak tersedia. Nyalakan Bluetooth lalu coba lagi.'
      : 'Bluetooth is unavailable. Turn it on and try again.';
  String get refresh => indonesian ? 'Muat ulang' : 'Refresh';
  String get couldNotConnectPrinter => indonesian
      ? 'Printer ini tidak dapat disambungkan.'
      : 'Could not connect to this printer.';
  String get findBluetoothDevice =>
      indonesian ? 'Cari perangkat' : 'Find a device';
  String get countFinishedGoods =>
      indonesian ? 'Hitung barang jadi' : 'Count finished goods';
  String printerStatus(String name, {required bool connected}) => indonesian
      ? (connected ? '$name tersambung' : '$name offline')
      : (connected ? '$name connected' : '$name offline');
  String get tryAgain => indonesian ? 'Coba lagi' : 'Try again';
  String get workOrder => 'Work order';
  String get waitingForBarcode =>
      indonesian ? 'Menunggu scan barcode' : 'Waiting for a barcode scan';
  String get workOrderDetected => indonesian
      ? 'Terdeteksi otomatis dari barcode. Barang acak langsung pindah work order.'
      : 'Detected from the barcode. A different product switches the work order.';
  String get choosePcsPerPack =>
      indonesian ? 'Pilih pcs per kemasan' : 'Choose pcs per pack';
  String get pcsPerPack => indonesian ? 'Pcs per kemasan' : 'Pcs per pack';
  String get custom => indonesian ? 'Kustom' : 'Custom';
  String get enterPcsPerPack =>
      indonesian ? 'Isi pcs per kemasan' : 'Enter pcs per pack';
  String get customCapacity =>
      indonesian ? 'Kapasitas kustom' : 'Custom capacity';
  String get mixBox => indonesian ? 'Box campuran' : 'Mix box';
  String get mixBoxHint => indonesian
      ? 'Sisa di bawah 12 bisa dicampur dengan produk serupa yang beda tipe.'
      : 'Leftovers under 12 can be mixed with a similar product of another type.';
  String get closeMixBox => indonesian ? 'Tutup box campuran' : 'Close mix box';
  String get use => indonesian ? 'Pakai' : 'Use';
  String get dailyBatch => indonesian ? 'Batch harian' : 'Daily batch';
  String dailyBatchSubtitle(int orders, int produced) {
    final orderLabel = orders == 1
        ? '1 work order'
        : (indonesian ? '$orders work order' : '$orders work orders');
    return indonesian
        ? '$orderLabel · $produced diproduksi'
        : '$orderLabel · $produced produced';
  }

  String get target => indonesian ? 'Target' : 'Target';
  String get noWorkOrder =>
      indonesian ? 'Tidak ada work order' : 'No work order';
  String percentReached(int percent) =>
      indonesian ? '$percent% tercapai' : '$percent% reached';
  String get scanCounting => indonesian ? 'Hitungan scan' : 'Scan counting';
  String get noOpenBox => indonesian ? 'Tidak ada box terbuka' : 'No open box';
  String boxCapacityLine(String boxNumber, int capacity) =>
      '$boxNumber · $capacity pcs';
  String get productOngoing =>
      indonesian ? 'Produk berjalan' : 'Product on going';
  String get batchComplete => indonesian ? 'Batch selesai' : 'Batch complete';
  String get totalsTitle =>
      indonesian ? 'Total per work order' : 'Total per work order';
  String get totalsSubtitle => indonesian
      ? 'Jumlah yang sudah discan. Tidak berubah saat pemindaian.'
      : 'Quantity already scanned. It does not change while scanning.';
  String get noWorkOrdersYet =>
      indonesian ? 'Belum ada work order.' : 'No work orders yet.';
  String get productFallback => indonesian ? 'Produk' : 'Product';
  String get historyTitle => indonesian ? 'Riwayat produk' : 'Product history';
  String get boxContentHistory =>
      indonesian ? 'Riwayat isi box' : 'Box content history';
  String get boxContentHistorySubtitle => indonesian
      ? 'Isi box yang sudah discan.'
      : 'Contents of boxes already scanned.';
  String get noBoxContents =>
      indonesian ? 'Belum ada isi box.' : 'No box contents yet.';
  String get rejectHistory => indonesian ? 'Riwayat reject' : 'Reject history';
  String get rejectHistorySubtitle => indonesian
      ? 'Produk yang dipindai sebagai reject.'
      : 'Products scanned as rejected.';
  String boxStatusPacking() => indonesian ? 'Sedang dikemas' : 'Being packed';
  String boxStatusReady() => indonesian ? 'Siap dikemas' : 'Ready to pack';
  String boxStatusDone() => indonesian ? 'Selesai' : 'Completed';

  String stamp(DateTime value) {
    final local = value.toLocal();
    const idMonths = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    const enMonths = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final months = indonesian ? idMonths : enMonths;
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.day} ${months[local.month - 1]} ${local.year}, $hour:$minute';
  }

  String get cameraUnavailable =>
      indonesian ? 'Kamera tidak tersedia.' : 'Camera is unavailable.';
  String get cameraUnavailableScan => indonesian
      ? 'Kamera tidak tersedia. Gunakan Cari atau Galeri.'
      : 'Camera is unavailable. Use Search or Gallery.';
  String get cameraUnavailableBox => indonesian
      ? 'Kamera tidak tersedia. Izinkan akses kamera untuk memindai box.'
      : 'Camera is unavailable. Allow camera access to scan a box.';
  String get alignCode => indonesian ? 'Arahkan kode' : 'Align a code';
  String get gallery => indonesian ? 'Galeri' : 'Gallery';
  String get search => indonesian ? 'Cari' : 'Search';
  String get packingTarget => indonesian ? 'Target packing' : 'Packing target';
  String get waitingScan => indonesian ? 'Menunggu scan' : 'Waiting for a scan';
  String get scanDetectsOrder => indonesian
      ? 'Scan barcode. Work order terdeteksi otomatis.'
      : 'Scan a barcode. The work order is detected automatically.';
  String get scanMovesOrder => indonesian
      ? 'Scan barcode barang. Work order berpindah otomatis.'
      : 'Scan a product barcode. The work order switches automatically.';
  String get searchBarcode => indonesian ? 'Cari barcode' : 'Search barcode';
  String get productOrBarcode =>
      indonesian ? 'Nama produk atau barcode' : 'Product name or barcode';
  String get noMatchingBarcode =>
      indonesian ? 'Tidak ada barcode yang cocok.' : 'No matching barcode.';
  String get noCodeInPhoto => indonesian
      ? 'Tidak ada barcode atau QR di foto ini.'
      : 'No barcode or QR code in this photo.';

  String get workOrders => 'Work order';
  String get add => indonesian ? 'Tambah' : 'Add';
  String get create => indonesian ? 'Buat' : 'Create';
  String get update => indonesian ? 'Perbarui' : 'Update';
  String get delete => indonesian ? 'Hapus' : 'Delete';
  String get workOrderHint => indonesian
      ? 'Operator melihat daftar ini di lini produksi. Barcode disalin dari produk katalog dengan nama yang sama.'
      : 'Operators see these on the production work order list. The barcode is copied from the catalog product with the same name.';
  String barcodeTarget(String barcode, int target) => indonesian
      ? 'Barcode $barcode · target $target'
      : 'Barcode $barcode · target $target';
  String get editWorkOrder =>
      indonesian ? 'Ubah work order' : 'Edit work order';
  String get deleteWorkOrder =>
      indonesian ? 'Hapus work order' : 'Delete work order';
  String deleteWorkOrderBody(String number, String product) =>
      indonesian ? 'Hapus $number · $product?' : 'Delete $number · $product?';
  String get createWorkOrder =>
      indonesian ? 'Buat work order' : 'Create work order';
  String get updateWorkOrder =>
      indonesian ? 'Perbarui work order' : 'Update work order';
  String get workOrderNumber =>
      indonesian ? 'Nomor work order' : 'Work order number';
  String get productName => indonesian ? 'Nama produk' : 'Product name';
  String get barcode => 'Barcode';
  String get barcodeFromCatalog => indonesian
      ? 'Barcode diisi dari nama produk di katalog.'
      : 'Barcode is filled from the catalog product name.';
  String barcodeValue(String code) => 'Barcode $code';
  String get targetQuantity => indonesian ? 'Jumlah target' : 'Target quantity';
  String get noCatalogBarcode => indonesian
      ? 'Tidak ada barcode katalog untuk nama produk ini.'
      : 'No catalog barcode matches this product name.';

  String get admin => 'Admin';
  String get addProduct => indonesian ? 'Tambah produk' : 'Add product';
  String get createWorkOrdersHint => indonesian
      ? 'Buat work order untuk lini produksi'
      : 'Create work orders for the production line';
  String get registered => indonesian ? 'Terdaftar' : 'Registered';
  String get notRegistered => indonesian ? 'Tidak terdaftar' : 'Not registered';
  String get products => indonesian ? 'Produk' : 'Products';
  String get catalog => indonesian ? 'Katalog' : 'Catalog';
  String get formula => indonesian ? 'Formula' : 'Formula';
  String get shortages => indonesian ? 'Kekurangan' : 'Shortages';
  String get history => indonesian ? 'Riwayat' : 'History';
  String get labelTemplate => indonesian ? 'Label' : 'Label';
  String get labelTemplateHint => indonesian
      ? 'Atur judul dan baris yang tercetak pada label box.'
      : 'Choose the heading and lines printed on a box label.';
  String get labelPreview => indonesian ? 'Pratinjau label' : 'Label preview';
  String get labelTitle => indonesian ? 'Judul' : 'Title';
  String get labelSubtitle => indonesian ? 'Subjudul' : 'Subtitle';
  String get showWorkOrder =>
      indonesian ? 'Tampilkan work order' : 'Show work order';
  String get showBoxNumber =>
      indonesian ? 'Tampilkan nomor box' : 'Show box number';
  String get showQuantity => indonesian ? 'Tampilkan jumlah' : 'Show quantity';
  String get showDetail =>
      indonesian ? 'Tampilkan isi campuran' : 'Show mix lines';
  String get showQr => indonesian ? 'Tampilkan QR' : 'Show QR';
  String get showPayload => indonesian ? 'Tampilkan teks QR' : 'Show QR text';
  String get saveTemplate => indonesian ? 'Simpan template' : 'Save template';
  String get templateSaved =>
      indonesian ? 'Template label tersimpan.' : 'Label template saved.';
  String get templateTitleRequired =>
      indonesian ? 'Judul label wajib diisi.' : 'The label title is required.';
  String get testPrint => indonesian ? 'Uji cetak label' : 'Test print label';
  String get testPrintSent => indonesian
      ? 'Label uji terkirim ke printer.'
      : 'The test label was sent to the printer.';
  String get workOrderTarget =>
      indonesian ? 'Target work order' : 'Work order target';
  String get shortageQuantity =>
      indonesian ? 'Jumlah kekurangan' : 'Quantity short';
  String get shortageHint => indonesian
      ? 'Membandingkan target work order dengan jumlah yang sudah dipindai.'
      : 'Compares each work order target with the quantity already scanned.';
  String get noShortages => indonesian
      ? 'Tidak ada kekurangan work order.'
      : 'No work order is short.';
  String get noProductsYet =>
      indonesian ? 'Belum ada produk.' : 'No products yet.';
  String get deleteProduct => indonesian ? 'Hapus produk' : 'Delete product';
  String deleteProductBody(String name) =>
      indonesian ? 'Hapus $name?' : 'Delete $name?';
  String get updateProduct => indonesian ? 'Perbarui produk' : 'Update product';
  String get createProduct => indonesian ? 'Buat produk' : 'Create product';
  String registeredScanHint(bool registered) => registered
      ? (indonesian
            ? 'Scan barcode ini menambah 1 unit.'
            : 'Scans of this barcode add 1 unit.')
      : (indonesian
            ? 'Scan barcode ini ditolak.'
            : 'Scans of this barcode are rejected.');

  String get qualityControl => indonesian ? 'Kendali mutu' : 'Quality control';
  String get finishedAndReject =>
      indonesian ? 'Selesai dan reject' : 'Finished and rejected';
  String get finishedAndRejectBody => indonesian
      ? 'Selesai dihitung produksi. Reject adalah produk yang dipindai di sini.'
      : 'Finished goods are counted in production. Rejects are the products scanned here.';
  String get scanRejectProduct =>
      indonesian ? 'Scan produk reject' : 'Scan rejected product';
  String get rejectScans => indonesian ? 'Scan reject' : 'Reject scans';
  String get noRejectsYet => indonesian
      ? 'Belum ada produk reject yang dipindai.'
      : 'No rejected products have been scanned yet.';
  String get oneReject => '1 reject';
  String get rejectRecorded =>
      indonesian ? 'Reject tercatat' : 'Reject recorded';
  String get scanRejectTitle =>
      indonesian ? 'Scan produk reject' : 'Scan rejected product';
  String rejectCount(int count) => '$count reject';
  String get scanRejectHint => indonesian
      ? 'Scan barang reject. Satu scan dikirim sebagai 1 reject.'
      : 'Scan a rejected item. One scan is sent as 1 reject.';

  String get exportExcel => indonesian ? 'Ekspor Excel' : 'Export Excel';
  String get totalFinished => indonesian ? 'Total selesai' : 'Total finished';
  String get totalReject => indonesian ? 'Total reject' : 'Total rejected';
  String finishedRejectLine(int finished, int rejected) => indonesian
      ? 'Selesai $finished · Reject $rejected'
      : 'Finished $finished · Rejected $rejected';
  String get excelFailed => indonesian
      ? 'Laporan Excel gagal dibuat.'
      : 'The Excel report could not be created.';

  String get warehouse => indonesian ? 'Gudang' : 'Warehouse';
  String get productionStock =>
      indonesian ? 'Stok produksi' : 'Production stock';
  String stockMovement(int received, int shipped, int returned) => indonesian
      ? 'Diterima $received · Terkirim $shipped · Kembali $returned'
      : 'Received $received · Shipped $shipped · Returned $returned';
  String get inbound => 'Inbound';
  String get noReceivedOrders => indonesian
      ? 'Belum ada order yang diterima.'
      : 'No orders have been received yet.';
  String boxFill(int received, int target) => indonesian
      ? 'Isi box $received / target $target'
      : 'Box content $received / target $target';
  String get matches => indonesian ? 'Sesuai' : 'Matches';
  String get notYetMatching => indonesian ? 'Belum sesuai' : 'Not matching yet';
  String get scanInboundBox =>
      indonesian ? 'Scan box inbound' : 'Scan inbound box';
  String get outbound => 'Outbound';
  String get buyerReturn => indonesian ? 'Pengembalian buyer' : 'Buyer return';
  String get receipts => indonesian ? 'Penerimaan' : 'Receipts';
  String get noBoxesReceived =>
      indonesian ? 'Belum ada box yang diterima.' : 'No boxes received yet.';
  String receivedLine(int received, int expected) => indonesian
      ? 'Diterima $received / $expected'
      : 'Received $received / $expected';
  String get buyerName => indonesian ? 'Nama buyer' : 'Buyer name';
  String get quantity => indonesian ? 'Jumlah' : 'Quantity';
  String get save => indonesian ? 'Simpan' : 'Save';
  String get scanOutboundBox =>
      indonesian ? 'Scan box outbound' : 'Scan outbound box';
  String get scanInboundBoxTitle =>
      indonesian ? 'Scan box inbound' : 'Scan inbound box';
  String get outboundHint => indonesian
      ? 'Isi demand buyer, lalu scan box. Invoice dibuat saat isi box sama dengan demand.'
      : 'Enter the buyer demand, then scan boxes. The invoice is created when the box content matches the demand.';
  String get demandPcs => indonesian ? 'Demand (pcs)' : 'Demand (pcs)';
  String get scanBox => indonesian ? 'Scan box' : 'Scan box';
  String scannedDemand(int scanned, int demand) => indonesian
      ? 'Discán $scanned / demand $demand'
      : 'Scanned $scanned / demand $demand';
  String get createInvoice => indonesian ? 'Buat invoice' : 'Create invoice';
  String invoiceNumber(String number) => 'Invoice $number';
  String get chooseProduct =>
      indonesian ? 'Pilih produk.' : 'Choose a product.';
  String get boxNotFound =>
      indonesian ? 'Box tidak ditemukan.' : 'Box was not found.';
  String invoiceCreated(String number) =>
      indonesian ? 'Invoice $number dibuat.' : 'Invoice $number created.';
  String get boxManifest => indonesian ? 'Manifes box' : 'Box manifest';
  String get confirmReceipt =>
      indonesian ? 'Konfirmasi penerimaan' : 'Confirm receipt';
  String get receiptSaved => indonesian
      ? 'Penerimaan disimpan. Stok diperbarui.'
      : 'Receipt saved. Stock updated.';
  String manifestProgress(int target, int received, {required bool matches}) =>
      indonesian
      ? 'Target $target · diterima $received · ${matches ? this.matches : notYetMatching}'
      : 'Target $target · received $received · ${matches ? this.matches : notYetMatching}';
  String get expectedQty => indonesian ? 'Jumlah diharapkan' : 'Expected qty';
  String get boxNo => indonesian ? 'No. box' : 'Box no';

  String labelPrinted(String boxNumber, String woNumber, int quantity) =>
      indonesian
      ? 'Box $boxNumber tercetak · $woNumber · qty $quantity'
      : 'Box $boxNumber printed · $woNumber · qty $quantity';

  String phrase(String source) {
    final pair = _phrases[source];
    if (pair != null) return indonesian ? pair.$1 : pair.$2;
    final stock = RegExp(r'^Demand melebihi stok (.+) \((\d+)\)\.$')
        .firstMatch(source);
    if (stock != null) {
      final name = stock.group(1)!;
      final count = stock.group(2)!;
      return indonesian
          ? 'Demand melebihi stok $name ($count).'
          : 'Demand exceeds the stock of $name ($count).';
    }
    return source;
  }
}

const _phrases = <String, (String, String)>{
  'Invalid username or password.': (
    'Nama pengguna atau kata sandi salah.',
    'Invalid username or password.',
  ),
  'Barcode tidak sesuai work order': (
    'Barcode tidak sesuai work order',
    'Barcode does not match the work order',
  ),
  'Work order sudah selesai': (
    'Work order sudah selesai',
    'The work order is already finished',
  ),
  'Pilih ukuran packing dulu': (
    'Pilih ukuran packing dulu',
    'Choose a pack size first',
  ),
  'Select a work order and packaging first.': (
    'Pilih work order dan kemasan terlebih dahulu.',
    'Select a work order and packaging first.',
  ),
  'Production line could not be updated.': (
    'Lini produksi tidak dapat diperbarui.',
    'Production line could not be updated.',
  ),
  'Work order or packaging is missing.': (
    'Work order atau kemasan tidak ada.',
    'Work order or packaging is missing.',
  ),
  'Work order target is already met.': (
    'Target work order sudah terpenuhi.',
    'Work order target is already met.',
  ),
  'There is no open box for this packaging.': (
    'Tidak ada box terbuka untuk kemasan ini.',
    'There is no open box for this packaging.',
  ),
  'This work order already has boxes on the production line.': (
    'Work order ini masih punya box berisi barang.',
    'This work order already has boxes on the production line.',
  ),
  'Leftover must be under 12 before it can join the mix box.': (
    'Sisa produk masih 12 atau lebih. Pakai box standar dulu.',
    'Leftover must be under 12 before it can join the mix box.',
  ),
  'Only a similar product can join this mix box.': (
    'Hanya produk serupa yang beda tipe yang boleh masuk box campuran.',
    'Only a similar product of another type can join this mix box.',
  ),
  'The mix box is empty.': (
    'Box campuran masih kosong.',
    'The mix box is empty.',
  ),
  'Capacity must be at least 1.': (
    'Kapasitas minimal 1.',
    'Capacity must be at least 1.',
  ),
  'Packaging name is required.': (
    'Nama kemasan wajib diisi.',
    'Packaging name is required.',
  ),
  'The server rejected this delete.': (
    'Server menolak penghapusan ini.',
    'The server rejected this delete.',
  ),
  'That work order no longer exists.': (
    'Work order itu sudah tidak ada.',
    'That work order no longer exists.',
  ),
  'Work order number is required.': (
    'Nomor work order wajib diisi.',
    'Work order number is required.',
  ),
  'Product name is required.': (
    'Nama produk wajib diisi.',
    'Product name is required.',
  ),
  'Barcode is required.': ('Barcode wajib diisi.', 'Barcode is required.'),
  'Target must be at least 1.': (
    'Target minimal 1.',
    'Target must be at least 1.',
  ),
  'That work order number is already used.': (
    'Nomor work order itu sudah dipakai.',
    'That work order number is already used.',
  ),
  'That barcode is already used.': (
    'Barcode itu sudah dipakai.',
    'That barcode is already used.',
  ),
  'Nama buyer wajib diisi.': (
    'Nama buyer wajib diisi.',
    'Buyer name is required.',
  ),
  'Demand harus lebih dari 0.': (
    'Demand harus lebih dari 0.',
    'Demand must be greater than 0.',
  ),
  'Isi demand buyer terlebih dahulu.': (
    'Isi demand buyer terlebih dahulu.',
    'Enter the buyer demand first.',
  ),
  'Box belum diterima.': (
    'Box belum diterima.',
    'The box has not been received yet.',
  ),
  'Isi box tidak sesuai demand.': (
    'Isi box tidak sesuai demand.',
    'The box content does not match the demand.',
  ),
  'Box ini sudah discan.': (
    'Box ini sudah discan.',
    'This box has already been scanned.',
  ),
  'Isi box melebihi sisa demand.': (
    'Isi box melebihi sisa demand.',
    'The box content exceeds the remaining demand.',
  ),
  'Isi box belum sesuai demand.': (
    'Isi box belum sesuai demand.',
    'The box content does not match the demand yet.',
  ),
  'Buyer dan produk wajib diisi.': (
    'Buyer dan produk wajib diisi.',
    'Buyer and product are required.',
  ),
  'Jumlah pengembalian harus lebih dari 0.': (
    'Jumlah pengembalian harus lebih dari 0.',
    'The return quantity must be greater than 0.',
  ),
  'No box matches this QR code.': (
    'Tidak ada box yang cocok dengan kode QR ini.',
    'No box matches this QR code.',
  ),
  'This box is still in production.': (
    'Box ini masih dalam produksi.',
    'This box is still in production.',
  ),
  'Work order for this box is missing.': (
    'Work order untuk box ini tidak ada.',
    'Work order for this box is missing.',
  ),
  'This box has not been received yet.': (
    'Box ini belum diterima.',
    'This box has not been received yet.',
  ),
  'A reject reason is required.': (
    'Alasan reject wajib diisi.',
    'A reject reason is required.',
  ),
};

class AppStringsHost extends StatelessWidget {
  const AppStringsHost({required this.strings, required this.child, super.key});

  final AppStrings strings;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return _AppStringsScope(strings: strings, child: child);
  }
}

class _AppStringsScope extends InheritedWidget {
  const _AppStringsScope({required this.strings, required super.child});

  final AppStrings strings;

  @override
  bool updateShouldNotify(_AppStringsScope oldWidget) {
    return oldWidget.strings.indonesian != strings.indonesian;
  }
}
