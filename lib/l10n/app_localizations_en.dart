// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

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
  String get settings => 'Settings';

  @override
  String get myAccount => 'My account';

  @override
  String get accountInfo => 'Account information';

  @override
  String get accountProfile => 'Account profile';

  @override
  String get preferences => 'Preferences';

  @override
  String get language => 'Language';

  @override
  String get storage => 'Storage';

  @override
  String get versionInfo => 'App version';

  @override
  String get autoUpdate => 'Update automatically';

  @override
  String get help => 'Help';

  @override
  String get helpCenter => 'Help center';

  @override
  String get contact => 'Contact';

  @override
  String get subscription => 'Subscription';

  @override
  String get pricingPlans => 'Pricing plans';

  @override
  String get username => 'Employee ID (NIK)';

  @override
  String get role => 'Role';

  @override
  String get accountId => 'Account ID';

  @override
  String get name => 'Name';

  @override
  String get issuedAccount =>
      'This account was issued by the organization. The app does not create accounts.';

  @override
  String get languageSaved =>
      'The language applies to the whole app and is stored on this device.';

  @override
  String get storageBody =>
      'Size of the operational data cache on this device.';

  @override
  String get clearCache => 'Clear cache';

  @override
  String get clearCacheBody =>
      'This clears the local production, quality, warehouse, and inventory cache. You stay signed in. Organization server records are unchanged. Local data can refill on the next sync.';

  @override
  String get cancel => 'Cancel';

  @override
  String get clearCacheFailed => 'Could not clear the cache.';

  @override
  String get clearCacheDone => 'Cache cleared.';

  @override
  String get reloadDummyData => 'Reload dummy data';

  @override
  String get reloadDummyDataBody =>
      'Clears local trial data and reseeds sample WO, SO, BOM, and SOP events. You stay signed in. Server data is unchanged.';

  @override
  String get reloadDummyDataDone => 'Dummy data reloaded.';

  @override
  String get reloadDummyDataFailed => 'Could not reload dummy data.';

  @override
  String get versionBody => 'The version installed on this device.';

  @override
  String get autoUpdateBody =>
      'When enabled, the app checks the organization\'s Cloudflare release manifest and can download and install the latest Android APK.';

  @override
  String get helpBody =>
      'Scan a barcode to count production, check quality, or receive warehouse goods for the role on your account.';

  @override
  String get privacy => 'Privacy Policy';

  @override
  String get terms => 'Terms of Use';

  @override
  String get policyRead =>
      'I have read the Privacy Policy and the Terms of Use.';

  @override
  String get contactBody =>
      'Contact the administrator who issued this account. Quote the username below when you ask for help.';

  @override
  String get feedbackHint => 'Write feedback for the organization';

  @override
  String get sendFeedback => 'Send feedback';

  @override
  String get feedbackEmpty => 'Write the feedback first.';

  @override
  String get feedbackIntro =>
      'Feedback is shared from this device through an app you choose.';

  @override
  String get back => 'Back';

  @override
  String get profile => 'Profile';

  @override
  String get logOut => 'Log out';

  @override
  String get signIn => 'Sign in';

  @override
  String get signInSubtitle => 'Sign in to the production or warehouse floor.';

  @override
  String get enterUsername => 'Enter your employee ID (NIK)';

  @override
  String get password => 'Password';

  @override
  String get enterPassword => 'Enter a password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get accessDenied => 'Access denied';

  @override
  String get roleCannotOpen => 'Your role cannot open this area.';

  @override
  String get goToMyArea => 'Go to my area';

  @override
  String get mobileOnlyTitle => 'Mobile phone only';

  @override
  String get mobileOnlyBody =>
      'Web access to the Manufex operational app is blocked. The app can only be accessed on a mobile phone (Android & iOS). Web access is reserved for the subscription portal.';

  @override
  String get webPortalAccessHint =>
      'Use a web browser only to access the subscription portal.';

  @override
  String get versionLabel => 'Version';

  @override
  String get startupFailed =>
      'Manufex could not start. Close the app and try again.';

  @override
  String get productionLine => 'Production Line';

  @override
  String get trackingDashboard => 'Production dashboard';

  @override
  String get workOrderProgress => 'Work order progress';

  @override
  String get recentBoxes => 'Recent boxes';

  @override
  String get activeOrders => 'Active WOs';

  @override
  String get closedOrders => 'Closed WOs';

  @override
  String get openBoxes => 'Open boxes';

  @override
  String get inTransitBoxes => 'In transit';

  @override
  String get completedBoxes => 'Completed boxes';

  @override
  String get warehouseReceived => 'Warehouse in';

  @override
  String get rejectUnits => 'Reject units';

  @override
  String get repairQueue => 'Queue / done';

  @override
  String get openOrder => 'Open';

  @override
  String get closedOrder => 'Closed';

  @override
  String get reconnectPrinter => 'Reconnect printer';

  @override
  String get bluetoothDevices => 'Bluetooth devices';

  @override
  String get nearbyBluetoothHint =>
      'Paired devices nearby. Turn a switch on to connect, or off to disconnect.';

  @override
  String get noBluetoothDevices =>
      'No devices nearby. Pair the printer in phone settings, then refresh.';

  @override
  String get bluetoothUnavailable =>
      'Bluetooth is unavailable. Turn it on and try again.';

  @override
  String get refresh => 'Refresh';

  @override
  String get couldNotConnectPrinter => 'Could not connect to this printer.';

  @override
  String get findBluetoothDevice => 'Find a device';

  @override
  String get countFinishedGoods => 'Count finished goods';

  @override
  String get tryAgain => 'Try again';

  @override
  String get waitingForBarcode => 'Waiting for a barcode scan';

  @override
  String get workOrderDetected =>
      'Detected from the barcode. A different product switches the work order.';

  @override
  String get choosePcsPerPack => 'Choose pcs per pack';

  @override
  String get pcsPerPack => 'Pcs per pack';

  @override
  String get custom => 'Custom';

  @override
  String get enterPcsPerPack => 'Enter pcs per pack';

  @override
  String get customCapacity => 'Custom capacity';

  @override
  String get mixBox => 'Mix box';

  @override
  String get mixBoxHint =>
      'Leftovers under 12 can be mixed with a similar product of another type.';

  @override
  String get closeMixBox => 'Close mix box';

  @override
  String get use => 'Use';

  @override
  String get dailyBatch => 'Daily batch';

  @override
  String get target => 'Target';

  @override
  String get noWorkOrder => 'No work order';

  @override
  String get scanCounting => 'Scan counting';

  @override
  String get noOpenBox => 'No open box';

  @override
  String get productOngoing => 'Product on going';

  @override
  String get batchComplete => 'Batch complete';

  @override
  String get totalsTitle => 'Total per work order';

  @override
  String get totalsSubtitle =>
      'Quantity already scanned. It does not change while scanning.';

  @override
  String get noWorkOrdersYet => 'No work orders yet.';

  @override
  String get productFallback => 'Product';

  @override
  String get historyTitle => 'Product history';

  @override
  String get boxContentHistory => 'Box content history';

  @override
  String get boxContentHistorySubtitle => 'Contents of boxes already scanned.';

  @override
  String get noBoxContents => 'No box contents yet.';

  @override
  String get rejectHistory => 'Reject history';

  @override
  String get rejectHistorySubtitle => 'Products scanned as rejected.';

  @override
  String get cameraUnavailable => 'Camera is unavailable.';

  @override
  String get cameraUnavailableScan =>
      'Camera is unavailable. Use Search or Gallery.';

  @override
  String get cameraUnavailableBox =>
      'Camera is unavailable. Allow camera access to scan a box.';

  @override
  String get alignCode => 'Align a code';

  @override
  String get gallery => 'Gallery';

  @override
  String get search => 'Search';

  @override
  String get packingTarget => 'Packing target';

  @override
  String get waitingScan => 'Waiting for a scan';

  @override
  String get scanDetectsOrder =>
      'Scan a barcode. The work order is detected automatically.';

  @override
  String get scanMovesOrder =>
      'Scan a product barcode. The work order switches automatically.';

  @override
  String get searchBarcode => 'Search barcode';

  @override
  String get productOrBarcode => 'Product name or barcode';

  @override
  String get noMatchingBarcode => 'No matching barcode.';

  @override
  String get noCodeInPhoto => 'No barcode or QR code in this photo.';

  @override
  String get add => 'Add';

  @override
  String get create => 'Create';

  @override
  String get update => 'Update';

  @override
  String get delete => 'Delete';

  @override
  String get workOrderHint =>
      'Operators see these on the production work order list. The barcode is copied from the catalog product with the same name.';

  @override
  String get editWorkOrder => 'Edit work order';

  @override
  String get deleteWorkOrder => 'Delete work order';

  @override
  String get createWorkOrder => 'Create work order';

  @override
  String get updateWorkOrder => 'Update work order';

  @override
  String get workOrderNumber => 'Work order number';

  @override
  String get productName => 'Product name';

  @override
  String get barcodeFromCatalog =>
      'Barcode is filled from the catalog product name.';

  @override
  String get targetQuantity => 'Target quantity';

  @override
  String get noCatalogBarcode =>
      'No catalog barcode matches this product name.';

  @override
  String get addProduct => 'Add product';

  @override
  String get createWorkOrdersHint =>
      'Create work orders for the production line';

  @override
  String get registered => 'Registered';

  @override
  String get notRegistered => 'Not registered';

  @override
  String get products => 'Products';

  @override
  String get catalog => 'Catalog';

  @override
  String get formula => 'Formula';

  @override
  String get shortages => 'Shortages';

  @override
  String get history => 'History';

  @override
  String get labelTemplate => 'Label';

  @override
  String get labelTemplateHint =>
      'Choose the heading and lines printed on a box label.';

  @override
  String get labelPreview => 'Label preview';

  @override
  String get labelTitle => 'Title';

  @override
  String get labelSubtitle => 'Subtitle';

  @override
  String get showWorkOrder => 'Show work order';

  @override
  String get showBoxNumber => 'Show box number';

  @override
  String get showQuantity => 'Show quantity';

  @override
  String get showDetail => 'Show mix lines';

  @override
  String get showQr => 'Show QR';

  @override
  String get showPayload => 'Show QR text';

  @override
  String get saveTemplate => 'Save template';

  @override
  String get templateSaved => 'Label template saved.';

  @override
  String get templateTitleRequired => 'The label title is required.';

  @override
  String get testPrint => 'Test print label';

  @override
  String get testPrintSent => 'The test label was sent to the printer.';

  @override
  String get workOrderTarget => 'Work order target';

  @override
  String get shortageQuantity => 'Quantity short';

  @override
  String get shortageHint =>
      'Compares each work order target with the quantity already scanned.';

  @override
  String get noShortages => 'No work order is short.';

  @override
  String get noProductsYet => 'No products yet.';

  @override
  String get deleteProduct => 'Delete product';

  @override
  String get updateProduct => 'Update product';

  @override
  String get createProduct => 'Create product';

  @override
  String get qualityControl => 'Quality control';

  @override
  String get finishedAndRejectBody =>
      'Quality Control separates passed and rejected goods. Passed goods go to production operators for packing, while rejected goods are scanned here into a mixed reject box, printed with a reject QR on the thermal printer, and tracked in repair stock.';

  @override
  String get scanRejectProduct => 'Scan rejected product';

  @override
  String get rejectPacking => 'Mixed reject box';

  @override
  String get noOpenRejectBox => 'No mixed reject box is being packed yet.';

  @override
  String get sealRejectBox => 'Create & print reject QR';

  @override
  String get printRejectQr => 'Print QR';

  @override
  String get repairStock => 'Repair stock';

  @override
  String get repairStockBody =>
      'Scan or enter the reject box QR to update its repair stage.';

  @override
  String get noRepairBoxesYet => 'No boxes in repair stock yet.';

  @override
  String get waitingRepair => 'Waiting for repair';

  @override
  String get repairingNow => 'In repair';

  @override
  String get repairFinished => 'Repair finished';

  @override
  String get rejectQrLabel => 'Reject QR or box number';

  @override
  String get findRepair => 'Find';

  @override
  String get startRepair => 'Start repair';

  @override
  String get finishRepair => 'Finish repair';

  @override
  String get returnToRepairStock => 'Return to stock';

  @override
  String get rejectScans => 'Reject scans';

  @override
  String get noRejectsYet => 'No rejected products have been scanned yet.';

  @override
  String get rejectRecorded => 'Reject recorded';

  @override
  String get scanRejectTitle => 'Scan rejected product';

  @override
  String get scanRejectHint =>
      'Scan a rejected item. One scan goes into the reject box.';

  @override
  String get exportExcel => 'Export Excel';

  @override
  String get totalFinished => 'Total finished';

  @override
  String get totalReject => 'Total rejected';

  @override
  String get excelFailed => 'The Excel report could not be created.';

  @override
  String get warehouse => 'Warehouse';

  @override
  String get productionStock => 'Production stock';

  @override
  String get noReceivedOrders => 'No orders have been received yet.';

  @override
  String get matches => 'Matches';

  @override
  String get notYetMatching => 'Not matching yet';

  @override
  String get scanInboundBox => 'Scan inbound box';

  @override
  String get buyerReturn => 'Buyer return';

  @override
  String get receipts => 'Receipts';

  @override
  String get noBoxesReceived => 'No boxes received yet.';

  @override
  String get warehouseSearch => 'Search item';

  @override
  String get warehouseSearchHint => 'Item name in the warehouse';

  @override
  String get warehouseSearchAction => 'Search';

  @override
  String get warehouseSearchWaiting => 'Reading the warehouse boxes...';

  @override
  String get warehouseItemMissing => 'That item is not in warehouse stock.';

  @override
  String get buyerName => 'Buyer name';

  @override
  String get quantity => 'Quantity';

  @override
  String get save => 'Save';

  @override
  String get scanOutboundBox => 'Scan outbound box';

  @override
  String get scanInboundBoxTitle => 'Scan inbound box';

  @override
  String get outboundHint =>
      'Enter the buyer demand, then scan boxes. The invoice is created when the box content matches the demand.';

  @override
  String get demandPcs => 'Demand (pcs)';

  @override
  String get scanBox => 'Scan box';

  @override
  String get createInvoice => 'Create invoice';

  @override
  String get chooseProduct => 'Choose a product.';

  @override
  String get boxNotFound => 'Box was not found.';

  @override
  String get boxManifest => 'Box manifest';

  @override
  String get confirmReceipt => 'Confirm receipt';

  @override
  String get receiptSaved => 'Receipt saved. Stock updated.';

  @override
  String get expectedQty => 'Expected qty';

  @override
  String get boxNo => 'Box no';

  @override
  String get checkForUpdates => 'Check for updates';

  @override
  String get checkingForUpdates => 'Checking for updates...';

  @override
  String get updateUpToDate => 'App is up to date';

  @override
  String get updateUpToDateBody =>
      'You are using the latest available version.';

  @override
  String get updateAvailableTitle => 'Update available';

  @override
  String get updateAvailableBody =>
      'A newer version is available. Download and install it now?';

  @override
  String get updateRequiredTitle => 'Update required';

  @override
  String get updateRequiredBody =>
      'This version is no longer supported. Please update to continue.';

  @override
  String get downloadUpdate => 'Download update';

  @override
  String get downloadingUpdate => 'Downloading update...';

  @override
  String get installUpdate => 'Install update';

  @override
  String get installUpdateBody =>
      'The APK has been downloaded. Install it to finish the update.';

  @override
  String get updateReadyToInstall => 'Update ready to install';

  @override
  String get currentVersionLabel => 'Current version';

  @override
  String get latestVersionLabel => 'Latest version';

  @override
  String get releaseNotesLabel => 'Release notes';

  @override
  String get updateNow => 'Update now';

  @override
  String get updateLater => 'Later';

  @override
  String get openInstallSettings => 'Open install settings';

  @override
  String get updateManifestNotConfigured =>
      'Update manifest URL is not configured.';

  @override
  String get updateCheckFailed => 'Could not check for updates.';

  @override
  String get updateDownloadFailed => 'Could not download the update.';

  @override
  String get updateInstallFailed => 'Could not open the installer.';

  @override
  String get updateInstallPermissionBody =>
      'Allow Manufex to install app updates, then try again.';

  @override
  String get noReleaseNotes => 'No release notes.';
}
