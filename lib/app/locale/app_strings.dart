import 'package:flutter/widgets.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';
import 'package:manufex/l10n/app_localizations.dart';

class AppStrings {
  const AppStrings(this._l);

  final AppLocalizations _l;

  bool get indonesian => _l.localeName == 'id';

  static const supportedLocales = AppLocalizations.supportedLocales;

  static AppStrings of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_AppStringsScope>();
    if (scope != null) return scope.strings;
    final l10n = AppLocalizations.of(context);
    if (l10n != null) return AppStrings(l10n);
    return AppStrings.fromBool(true);
  }

  factory AppStrings.fromBool(bool indonesian) {
    return AppStrings(lookupAppLocalizations(Locale(indonesian ? 'id' : 'en')));
  }

  String get settings => _l.settings;
  String get myAccount => _l.myAccount;
  String get accountInfo => _l.accountInfo;
  String get accountProfile => _l.accountProfile;
  String get preferences => _l.preferences;
  String get language => _l.language;
  String get storage => _l.storage;
  String get versionInfo => _l.versionInfo;
  String get autoUpdate => _l.autoUpdate;
  String get help => _l.help;
  String get helpCenter => _l.helpCenter;
  String get contact => _l.contact;
  String get subscription => _l.subscription;
  String get pricingPlans => _l.pricingPlans;
  String get feedback => _l.feedback;
  String get username => _l.username;
  String get role => _l.role;
  String get accountId => _l.accountId;
  String get name => _l.name;
  String get issuedAccount => _l.issuedAccount;
  String get languageSaved => _l.languageSaved;
  String get storageBody => _l.storageBody;
  String get clearCache => _l.clearCache;
  String get clearCacheBody => _l.clearCacheBody;
  String get cancel => _l.cancel;
  String get clearCacheFailed => _l.clearCacheFailed;
  String get clearCacheDone => _l.clearCacheDone;
  String get reloadDummyData => _l.reloadDummyData;
  String get reloadDummyDataBody => _l.reloadDummyDataBody;
  String get reloadDummyDataDone => _l.reloadDummyDataDone;
  String get reloadDummyDataFailed => _l.reloadDummyDataFailed;
  String get versionBody => _l.versionBody;
  String get autoUpdateBody => _l.autoUpdateBody;
  String get checkForUpdates => _l.checkForUpdates;
  String get checkingForUpdates => _l.checkingForUpdates;
  String get updateUpToDate => _l.updateUpToDate;
  String get updateUpToDateBody => _l.updateUpToDateBody;
  String get updateAvailableTitle => _l.updateAvailableTitle;
  String get updateAvailableBody => _l.updateAvailableBody;
  String get updateRequiredTitle => _l.updateRequiredTitle;
  String get updateRequiredBody => _l.updateRequiredBody;
  String get downloadUpdate => _l.downloadUpdate;
  String get downloadingUpdate => _l.downloadingUpdate;
  String get installUpdate => _l.installUpdate;
  String get installUpdateBody => _l.installUpdateBody;
  String get updateReadyToInstall => _l.updateReadyToInstall;
  String get currentVersionLabel => _l.currentVersionLabel;
  String get latestVersionLabel => _l.latestVersionLabel;
  String get releaseNotesLabel => _l.releaseNotesLabel;
  String get updateNow => _l.updateNow;
  String get updateLater => _l.updateLater;
  String get openInstallSettings => _l.openInstallSettings;
  String get updateManifestNotConfigured => _l.updateManifestNotConfigured;
  String get updateCheckFailed => _l.updateCheckFailed;
  String get updateDownloadFailed => _l.updateDownloadFailed;
  String get updateInstallFailed => _l.updateInstallFailed;
  String get updateInstallPermissionBody => _l.updateInstallPermissionBody;
  String get noReleaseNotes => _l.noReleaseNotes;
  String get helpBody => _l.helpBody;
  String get privacy => _l.privacy;
  String get terms => _l.terms;
  String get policyRead => _l.policyRead;
  String get contactBody => _l.contactBody;
  String get feedbackHint => _l.feedbackHint;
  String get sendFeedback => _l.sendFeedback;
  String get feedbackEmpty => _l.feedbackEmpty;
  String get feedbackIntro => _l.feedbackIntro;

  String get back => _l.back;
  String get profile => _l.profile;
  String get logOut => _l.logOut;
  String get signIn => _l.signIn;
  String get signInSubtitle => _l.signInSubtitle;
  String get enterUsername => _l.enterUsername;
  String get password => _l.password;
  String get enterPassword => _l.enterPassword;
  String get showPassword => _l.showPassword;
  String get hidePassword => _l.hidePassword;
  String get accessDenied => _l.accessDenied;
  String get roleCannotOpen => _l.roleCannotOpen;
  String get goToMyArea => _l.goToMyArea;
  String get mobileOnlyTitle => _l.mobileOnlyTitle;
  String get mobileOnlyBody => _l.mobileOnlyBody;
  String get webPortalAccessHint => _l.webPortalAccessHint;
  String get versionLabel => _l.versionLabel;
  String get startupFailed => _l.startupFailed;

  String roleName(UserRole role) => switch (role) {
    UserRole.operator =>
      indonesian ? 'Operator produksi' : 'Production operator',
    UserRole.waterSpider => indonesian ? 'Water spider' : 'Water spider',
    UserRole.warehouseStaff => indonesian ? 'Staf gudang' : 'Warehouse staff',
    UserRole.qualityControl => indonesian ? 'Kendali mutu' : 'Quality control',
    UserRole.admin => 'Admin',
    UserRole.inventory => indonesian ? 'Inventory' : 'Inventory',
    UserRole.sales => 'Sales',
    UserRole.ppic => 'PPIC',
  };

  String get productionLine => _l.productionLine;
  String get trackingDashboard => _l.trackingDashboard;
  String get trackingWelcome => indonesian
      ? 'Ringkasan produksi hari ini'
      : "Today's production overview";
  String trackingWelcomeNamed(String name) =>
      indonesian ? 'Halo, $name' : 'Hello, $name';
  String get workOrderProgress => _l.workOrderProgress;
  String get recentBoxes => _l.recentBoxes;
  String get activeOrders => _l.activeOrders;
  String get closedOrders => _l.closedOrders;
  String get openBoxes => _l.openBoxes;
  String get inTransitBoxes => _l.inTransitBoxes;
  String get completedBoxes => _l.completedBoxes;
  String get warehouseReceived => _l.warehouseReceived;
  String get rejectUnits => _l.rejectUnits;
  String get repairQueue => _l.repairQueue;
  String get openOrder => _l.openOrder;
  String get closedOrder => _l.closedOrder;
  String orderFillLine(int produced, int target, int remaining) => indonesian
      ? '$produced / $target pcs · sisa $remaining'
      : '$produced / $target pcs · $remaining left';
  String openWorkspace(UserRole role) => switch (role) {
    UserRole.operator =>
      indonesian ? 'Buka lini produksi' : 'Open production line',
    UserRole.waterSpider =>
      indonesian ? 'Buka lini produksi' : 'Open production line',
    UserRole.warehouseStaff => indonesian ? 'Buka gudang' : 'Open warehouse',
    UserRole.qualityControl =>
      indonesian ? 'Buka kendali mutu' : 'Open quality control',
    UserRole.admin => indonesian ? 'Buka katalog' : 'Open catalog',
    UserRole.inventory => indonesian ? 'Buka inventory' : 'Open inventory',
    UserRole.sales => indonesian ? 'Buka sales' : 'Open sales',
    UserRole.ppic => indonesian ? 'Buka PPIC' : 'Open PPIC',
  };
  String boxStatusLabel(String status) => switch (status) {
    'In-Production' => indonesian ? 'Produksi' : 'In production',
    'In-Transit' => indonesian ? 'Transit' : 'In transit',
    'Locked' => indonesian ? 'Terkunci QC' : 'QC locked',
    'QC-Passed' => indonesian ? 'Lolos QC' : 'QC passed',
    'Completed' => indonesian ? 'Selesai' : 'Completed',
    _ => status,
  };
  String get reconnectPrinter => _l.reconnectPrinter;
  String get bluetoothDevices => _l.bluetoothDevices;
  String get nearbyBluetoothHint => _l.nearbyBluetoothHint;
  String get noBluetoothDevices => _l.noBluetoothDevices;
  String get bluetoothUnavailable => _l.bluetoothUnavailable;
  String get refresh => _l.refresh;
  String get couldNotConnectPrinter => _l.couldNotConnectPrinter;
  String get findBluetoothDevice => _l.findBluetoothDevice;
  String get countFinishedGoods => _l.countFinishedGoods;
  String printerStatus(String name, {required bool connected}) => indonesian
      ? (connected ? '$name tersambung' : '$name offline')
      : (connected ? '$name connected' : '$name offline');
  String get tryAgain => _l.tryAgain;
  String get workOrder => _l.workOrder;
  String get waitingForBarcode => _l.waitingForBarcode;
  String get workOrderDetected => _l.workOrderDetected;
  String get chooseWorkOrderManual =>
      indonesian ? 'Pilih work order' : 'Select work order';
  String get choosePcsPerPack => _l.choosePcsPerPack;
  String get pcsPerPack => _l.pcsPerPack;
  String get custom => _l.custom;
  String get enterPcsPerPack => _l.enterPcsPerPack;
  String get customCapacity => _l.customCapacity;
  String get mixBox => _l.mixBox;
  String get mixBoxHint => _l.mixBoxHint;
  String get closeMixBox => _l.closeMixBox;
  String get use => _l.use;
  String get dailyBatch => _l.dailyBatch;
  String dailyBatchSubtitle(int orders, int produced) {
    final orderLabel = orders == 1
        ? '1 work order'
        : (indonesian ? '$orders work order' : '$orders work orders');
    return indonesian
        ? '$orderLabel · $produced diproduksi'
        : '$orderLabel · $produced produced';
  }

  String get target => _l.target;
  String get noWorkOrder => _l.noWorkOrder;
  String percentReached(int percent) =>
      indonesian ? '$percent% tercapai' : '$percent% reached';
  String get scanCounting => _l.scanCounting;
  String get noOpenBox => _l.noOpenBox;
  String boxCapacityLine(String boxNumber, int capacity) =>
      '$boxNumber · $capacity pcs';
  String get productOngoing => _l.productOngoing;
  String get batchComplete => _l.batchComplete;
  String get totalsTitle => _l.totalsTitle;
  String get totalsSubtitle => _l.totalsSubtitle;
  String get noWorkOrdersYet => _l.noWorkOrdersYet;
  String get productFallback => _l.productFallback;
  String get historyTitle => _l.historyTitle;
  String get boxContentHistory => _l.boxContentHistory;
  String get boxContentHistorySubtitle => _l.boxContentHistorySubtitle;
  String get noBoxContents => _l.noBoxContents;
  String get rejectHistory => _l.rejectHistory;
  String get rejectHistorySubtitle => _l.rejectHistorySubtitle;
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

  String get cameraUnavailable => _l.cameraUnavailable;
  String get cameraUnavailableScan => _l.cameraUnavailableScan;
  String get cameraUnavailableBox => _l.cameraUnavailableBox;
  String get alignCode => _l.alignCode;
  String get gallery => _l.gallery;
  String get search => _l.search;
  String get packingTarget => _l.packingTarget;
  String get waitingScan => _l.waitingScan;
  String get scanDetectsOrder => _l.scanDetectsOrder;
  String get scanMovesOrder => _l.scanMovesOrder;
  String get searchBarcode => _l.searchBarcode;
  String get productOrBarcode => _l.productOrBarcode;
  String get noMatchingBarcode => _l.noMatchingBarcode;
  String get noCodeInPhoto => _l.noCodeInPhoto;

  String get workOrders => _l.workOrders;
  String get add => _l.add;
  String get create => _l.create;
  String get update => _l.update;
  String get delete => _l.delete;
  String get workOrderHint => _l.workOrderHint;
  String barcodeTarget(String barcode, int target) => indonesian
      ? 'Barcode $barcode · target $target'
      : 'Barcode $barcode · target $target';
  String get editWorkOrder => _l.editWorkOrder;
  String get deleteWorkOrder => _l.deleteWorkOrder;
  String deleteWorkOrderBody(String number, String product) =>
      indonesian ? 'Hapus $number · $product?' : 'Delete $number · $product?';
  String get createWorkOrder => _l.createWorkOrder;
  String get updateWorkOrder => _l.updateWorkOrder;
  String get workOrderNumber => _l.workOrderNumber;
  String get productName => _l.productName;
  String get barcode => _l.barcode;
  String get barcodeFromCatalog => _l.barcodeFromCatalog;
  String barcodeValue(String code) => 'Barcode $code';
  String get targetQuantity => _l.targetQuantity;
  String get noCatalogBarcode => _l.noCatalogBarcode;

  String get admin => _l.admin;
  String get addProduct => _l.addProduct;
  String get createWorkOrdersHint => _l.createWorkOrdersHint;
  String get registered => _l.registered;
  String get notRegistered => _l.notRegistered;
  String get products => _l.products;
  String get catalog => _l.catalog;
  String get formula => _l.formula;
  String get shortages => _l.shortages;
  String get history => _l.history;
  String get labelTemplate => _l.labelTemplate;
  String get labelTemplateHint => _l.labelTemplateHint;
  String get labelPreview => _l.labelPreview;
  String get labelTitle => _l.labelTitle;
  String get labelSubtitle => _l.labelSubtitle;
  String get showWorkOrder => _l.showWorkOrder;
  String get showBoxNumber => _l.showBoxNumber;
  String get showQuantity => _l.showQuantity;
  String get showDetail => _l.showDetail;
  String get showQr => _l.showQr;
  String get showPayload => _l.showPayload;
  String get saveTemplate => _l.saveTemplate;
  String get templateSaved => _l.templateSaved;
  String get templateTitleRequired => _l.templateTitleRequired;
  String get testPrint => _l.testPrint;
  String get testPrintSent => _l.testPrintSent;
  String get workOrderTarget => _l.workOrderTarget;
  String get shortageQuantity => _l.shortageQuantity;
  String get shortageHint => _l.shortageHint;
  String get noShortages => _l.noShortages;
  String get noProductsYet => _l.noProductsYet;
  String get deleteProduct => _l.deleteProduct;
  String deleteProductBody(String name) =>
      indonesian ? 'Hapus $name?' : 'Delete $name?';
  String get updateProduct => _l.updateProduct;
  String get createProduct => _l.createProduct;
  String registeredScanHint(bool registered) => registered
      ? (indonesian
            ? 'Scan barcode ini menambah 1 unit.'
            : 'Scans of this barcode add 1 unit.')
      : (indonesian
            ? 'Scan barcode ini ditolak.'
            : 'Scans of this barcode are rejected.');

  String get qualityControl => _l.qualityControl;
  String get finishedAndReject => _l.finishedAndReject;
  String get finishedAndRejectBody => _l.finishedAndRejectBody;
  String get scanRejectProduct => _l.scanRejectProduct;
  String get rejectPacking => _l.rejectPacking;
  String get noOpenRejectBox => _l.noOpenRejectBox;
  String get sealRejectBox => _l.sealRejectBox;
  String get printRejectQr => _l.printRejectQr;
  String get repairStock => _l.repairStock;
  String get repairStockBody => _l.repairStockBody;
  String get noRepairBoxesYet => _l.noRepairBoxesYet;
  String get waitingRepair => _l.waitingRepair;
  String get repairingNow => _l.repairingNow;
  String get repairFinished => _l.repairFinished;
  String get rejectQrLabel => _l.rejectQrLabel;
  String get findRepair => _l.findRepair;
  String get startRepair => _l.startRepair;
  String get finishRepair => _l.finishRepair;
  String get returnToRepairStock => _l.returnToRepairStock;
  String rejectPackedInto(String boxNumber) => indonesian
      ? 'Masuk ke box campuran $boxNumber.'
      : 'Packed into mixed box $boxNumber.';
  String get rejectScans => _l.rejectScans;
  String get noRejectsYet => _l.noRejectsYet;
  String get oneReject => _l.oneReject;
  String get rejectRecorded => _l.rejectRecorded;
  String get scanRejectTitle => _l.scanRejectTitle;
  String rejectCount(int count) => '$count reject';
  String get scanRejectHint => _l.scanRejectHint;

  String get exportExcel => _l.exportExcel;
  String get totalFinished => _l.totalFinished;
  String get totalReject => _l.totalReject;
  String finishedRejectLine(int finished, int rejected) => indonesian
      ? 'Selesai $finished · Reject $rejected'
      : 'Finished $finished · Rejected $rejected';
  String get excelFailed => _l.excelFailed;

  String get warehouse => _l.warehouse;
  String get productionStock => _l.productionStock;
  String stockMovement(int received, int shipped, int returned) => indonesian
      ? 'Diterima $received · Terkirim $shipped · Kembali $returned'
      : 'Received $received · Shipped $shipped · Returned $returned';
  String syncState(String status) => switch (status) {
    'pending' => indonesian ? 'Menunggu' : 'Waiting',
    'syncing' => indonesian ? 'Mengirim' : 'Sending',
    'synced' => indonesian ? 'Tersinkron' : 'Synced',
    'failed' => indonesian ? 'Gagal' : 'Failed',
    _ => status,
  };
  String get inbound => _l.inbound;
  String get noReceivedOrders => _l.noReceivedOrders;
  String boxFill(int received, int target) => indonesian
      ? 'Isi box $received / target $target'
      : 'Box content $received / target $target';
  String get matches => _l.matches;
  String get notYetMatching => _l.notYetMatching;
  String get scanInboundBox => _l.scanInboundBox;
  String get outbound => _l.outbound;
  String get buyerReturn => _l.buyerReturn;
  String get receipts => _l.receipts;
  String get noBoxesReceived => _l.noBoxesReceived;
  String get warehouseSearch => _l.warehouseSearch;
  String get warehouseSearchHint => _l.warehouseSearchHint;
  String get warehouseSearchAction => _l.warehouseSearchAction;
  String get warehouseSearchWaiting => _l.warehouseSearchWaiting;
  String warehouseItemStock(String name, int quantity) => indonesian
      ? '$name berjumlah $quantity dalam stok gudang.'
      : '$name has $quantity in warehouse stock.';
  String warehouseBoxCount(int count) => indonesian
      ? 'Barang ini ada di $count box.'
      : 'This item is in $count ${count == 1 ? 'box' : 'boxes'}.';
  String warehouseBoxContent(String code, int quantity) =>
      indonesian ? '$code · isi $quantity' : '$code · $quantity inside';
  String get warehouseItemMissing => _l.warehouseItemMissing;
  String receivedLine(int received, int expected) => indonesian
      ? 'Diterima $received / $expected'
      : 'Received $received / $expected';
  String get buyerName => _l.buyerName;
  String get quantity => _l.quantity;
  String get save => _l.save;
  String get scanOutboundBox => _l.scanOutboundBox;
  String get scanInboundBoxTitle => _l.scanInboundBoxTitle;
  String get outboundHint => _l.outboundHint;
  String get demandPcs => _l.demandPcs;
  String get scanBox => _l.scanBox;
  String scannedDemand(int scanned, int demand) => indonesian
      ? 'Discán $scanned / demand $demand'
      : 'Scanned $scanned / demand $demand';
  String get createInvoice => _l.createInvoice;
  String invoiceNumber(String number) => 'Invoice $number';
  String get chooseProduct => _l.chooseProduct;
  String get boxNotFound => _l.boxNotFound;
  String invoiceCreated(String number) =>
      indonesian ? 'Invoice $number dibuat.' : 'Invoice $number created.';
  String get boxManifest => _l.boxManifest;
  String get confirmReceipt => _l.confirmReceipt;
  String get receiptSaved => _l.receiptSaved;
  String manifestProgress(int target, int received, {required bool matches}) =>
      indonesian
      ? 'Target $target · diterima $received · ${matches ? this.matches : notYetMatching}'
      : 'Target $target · received $received · ${matches ? this.matches : notYetMatching}';
  String get expectedQty => _l.expectedQty;
  String get boxNo => _l.boxNo;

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
    'NIK atau kata sandi salah.',
    'Invalid employee ID or password.',
  ),
  'This NIK matches more than one employee. Contact your administrator.': (
    'NIK ini dipakai lebih dari satu karyawan. Hubungi administrator.',
    'This NIK matches more than one employee. Contact your administrator.',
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
  'Reject quantity must be within the received count.': (
    'Jumlah reject harus di dalam jumlah yang diterima.',
    'Reject quantity must be within the received count.',
  ),
  'Repair code was not found.': (
    'Kode perbaikan tidak ditemukan.',
    'Repair code was not found.',
  ),
  'Box reject masih kosong.': (
    'Box reject masih kosong.',
    'The reject box is still empty.',
  ),
  'QR reject tidak ditemukan.': (
    'QR reject tidak ditemukan.',
    'Reject QR was not found.',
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
