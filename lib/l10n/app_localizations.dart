import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @feedback.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get feedback;

  /// No description provided for @workOrder.
  ///
  /// In en, this message translates to:
  /// **'Work order'**
  String get workOrder;

  /// No description provided for @workOrders.
  ///
  /// In en, this message translates to:
  /// **'Work order'**
  String get workOrders;

  /// No description provided for @barcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get barcode;

  /// No description provided for @admin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get admin;

  /// No description provided for @finishedAndReject.
  ///
  /// In en, this message translates to:
  /// **'Quality Control'**
  String get finishedAndReject;

  /// No description provided for @oneReject.
  ///
  /// In en, this message translates to:
  /// **'1 reject'**
  String get oneReject;

  /// No description provided for @inbound.
  ///
  /// In en, this message translates to:
  /// **'Inbound'**
  String get inbound;

  /// No description provided for @outbound.
  ///
  /// In en, this message translates to:
  /// **'Outbound'**
  String get outbound;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @myAccount.
  ///
  /// In en, this message translates to:
  /// **'My account'**
  String get myAccount;

  /// No description provided for @accountInfo.
  ///
  /// In en, this message translates to:
  /// **'Account information'**
  String get accountInfo;

  /// No description provided for @accountProfile.
  ///
  /// In en, this message translates to:
  /// **'Account profile'**
  String get accountProfile;

  /// No description provided for @preferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferences;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @storage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get storage;

  /// No description provided for @versionInfo.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get versionInfo;

  /// No description provided for @autoUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update automatically'**
  String get autoUpdate;

  /// No description provided for @help.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get help;

  /// No description provided for @helpCenter.
  ///
  /// In en, this message translates to:
  /// **'Help center'**
  String get helpCenter;

  /// No description provided for @contact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get contact;

  /// No description provided for @subscription.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get subscription;

  /// No description provided for @pricingPlans.
  ///
  /// In en, this message translates to:
  /// **'Pricing plans'**
  String get pricingPlans;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Employee ID (NIK)'**
  String get username;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @accountId.
  ///
  /// In en, this message translates to:
  /// **'Account ID'**
  String get accountId;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @issuedAccount.
  ///
  /// In en, this message translates to:
  /// **'This account was issued by the organization. The app does not create accounts.'**
  String get issuedAccount;

  /// No description provided for @languageSaved.
  ///
  /// In en, this message translates to:
  /// **'The language applies to the whole app and is stored on this device.'**
  String get languageSaved;

  /// No description provided for @storageBody.
  ///
  /// In en, this message translates to:
  /// **'Size of the operational data cache on this device.'**
  String get storageBody;

  /// No description provided for @clearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear cache'**
  String get clearCache;

  /// No description provided for @clearCacheBody.
  ///
  /// In en, this message translates to:
  /// **'This clears the local production, quality, warehouse, and inventory cache. You stay signed in. Organization server records are unchanged. Local data can refill on the next sync.'**
  String get clearCacheBody;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @clearCacheFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not clear the cache.'**
  String get clearCacheFailed;

  /// No description provided for @clearCacheDone.
  ///
  /// In en, this message translates to:
  /// **'Cache cleared.'**
  String get clearCacheDone;

  /// No description provided for @reloadDummyData.
  ///
  /// In en, this message translates to:
  /// **'Reload dummy data'**
  String get reloadDummyData;

  /// No description provided for @reloadDummyDataBody.
  ///
  /// In en, this message translates to:
  /// **'Clears local trial data and reseeds sample WO, SO, BOM, and SOP events. You stay signed in. Server data is unchanged.'**
  String get reloadDummyDataBody;

  /// No description provided for @reloadDummyDataDone.
  ///
  /// In en, this message translates to:
  /// **'Dummy data reloaded.'**
  String get reloadDummyDataDone;

  /// No description provided for @reloadDummyDataFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not reload dummy data.'**
  String get reloadDummyDataFailed;

  /// No description provided for @versionBody.
  ///
  /// In en, this message translates to:
  /// **'The version installed on this device.'**
  String get versionBody;

  /// No description provided for @autoUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'When enabled, the app checks the organization\'s Cloudflare release manifest and can download and install the latest Android APK.'**
  String get autoUpdateBody;

  /// No description provided for @helpBody.
  ///
  /// In en, this message translates to:
  /// **'Scan a barcode to count production, check quality, or receive warehouse goods for the role on your account.'**
  String get helpBody;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacy;

  /// No description provided for @terms.
  ///
  /// In en, this message translates to:
  /// **'Terms of Use'**
  String get terms;

  /// No description provided for @policyRead.
  ///
  /// In en, this message translates to:
  /// **'I have read the Privacy Policy and the Terms of Use.'**
  String get policyRead;

  /// No description provided for @contactBody.
  ///
  /// In en, this message translates to:
  /// **'Contact the administrator who issued this account. Quote the username below when you ask for help.'**
  String get contactBody;

  /// No description provided for @feedbackHint.
  ///
  /// In en, this message translates to:
  /// **'Write feedback for the organization'**
  String get feedbackHint;

  /// No description provided for @sendFeedback.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get sendFeedback;

  /// No description provided for @feedbackEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write the feedback first.'**
  String get feedbackEmpty;

  /// No description provided for @feedbackIntro.
  ///
  /// In en, this message translates to:
  /// **'Feedback is shared from this device through an app you choose.'**
  String get feedbackIntro;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @logOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logOut;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to the production or warehouse floor.'**
  String get signInSubtitle;

  /// No description provided for @enterUsername.
  ///
  /// In en, this message translates to:
  /// **'Enter your employee ID (NIK)'**
  String get enterUsername;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @enterPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter a password'**
  String get enterPassword;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @accessDenied.
  ///
  /// In en, this message translates to:
  /// **'Access denied'**
  String get accessDenied;

  /// No description provided for @roleCannotOpen.
  ///
  /// In en, this message translates to:
  /// **'Your role cannot open this area.'**
  String get roleCannotOpen;

  /// No description provided for @goToMyArea.
  ///
  /// In en, this message translates to:
  /// **'Go to my area'**
  String get goToMyArea;

  /// No description provided for @mobileOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Mobile phone only'**
  String get mobileOnlyTitle;

  /// No description provided for @mobileOnlyBody.
  ///
  /// In en, this message translates to:
  /// **'Web access to the Manufex operational app is blocked. The app can only be accessed on a mobile phone (Android & iOS). Web access is reserved for the subscription portal.'**
  String get mobileOnlyBody;

  /// No description provided for @webPortalAccessHint.
  ///
  /// In en, this message translates to:
  /// **'Use a web browser only to access the subscription portal.'**
  String get webPortalAccessHint;

  /// No description provided for @versionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get versionLabel;

  /// No description provided for @startupFailed.
  ///
  /// In en, this message translates to:
  /// **'Manufex could not start. Close the app and try again.'**
  String get startupFailed;

  /// No description provided for @productionLine.
  ///
  /// In en, this message translates to:
  /// **'Production Line'**
  String get productionLine;

  /// No description provided for @trackingDashboard.
  ///
  /// In en, this message translates to:
  /// **'Production dashboard'**
  String get trackingDashboard;

  /// No description provided for @workOrderProgress.
  ///
  /// In en, this message translates to:
  /// **'Work order progress'**
  String get workOrderProgress;

  /// No description provided for @recentBoxes.
  ///
  /// In en, this message translates to:
  /// **'Recent boxes'**
  String get recentBoxes;

  /// No description provided for @activeOrders.
  ///
  /// In en, this message translates to:
  /// **'Active WOs'**
  String get activeOrders;

  /// No description provided for @closedOrders.
  ///
  /// In en, this message translates to:
  /// **'Closed WOs'**
  String get closedOrders;

  /// No description provided for @openBoxes.
  ///
  /// In en, this message translates to:
  /// **'Open boxes'**
  String get openBoxes;

  /// No description provided for @inTransitBoxes.
  ///
  /// In en, this message translates to:
  /// **'In transit'**
  String get inTransitBoxes;

  /// No description provided for @completedBoxes.
  ///
  /// In en, this message translates to:
  /// **'Completed boxes'**
  String get completedBoxes;

  /// No description provided for @warehouseReceived.
  ///
  /// In en, this message translates to:
  /// **'Warehouse in'**
  String get warehouseReceived;

  /// No description provided for @rejectUnits.
  ///
  /// In en, this message translates to:
  /// **'Reject units'**
  String get rejectUnits;

  /// No description provided for @repairQueue.
  ///
  /// In en, this message translates to:
  /// **'Queue / done'**
  String get repairQueue;

  /// No description provided for @openOrder.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openOrder;

  /// No description provided for @closedOrder.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get closedOrder;

  /// No description provided for @reconnectPrinter.
  ///
  /// In en, this message translates to:
  /// **'Reconnect printer'**
  String get reconnectPrinter;

  /// No description provided for @bluetoothDevices.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth devices'**
  String get bluetoothDevices;

  /// No description provided for @nearbyBluetoothHint.
  ///
  /// In en, this message translates to:
  /// **'Paired devices nearby. Turn a switch on to connect, or off to disconnect.'**
  String get nearbyBluetoothHint;

  /// No description provided for @noBluetoothDevices.
  ///
  /// In en, this message translates to:
  /// **'No devices nearby. Pair the printer in phone settings, then refresh.'**
  String get noBluetoothDevices;

  /// No description provided for @bluetoothUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth is unavailable. Turn it on and try again.'**
  String get bluetoothUnavailable;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @couldNotConnectPrinter.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to this printer.'**
  String get couldNotConnectPrinter;

  /// No description provided for @findBluetoothDevice.
  ///
  /// In en, this message translates to:
  /// **'Find a device'**
  String get findBluetoothDevice;

  /// No description provided for @countFinishedGoods.
  ///
  /// In en, this message translates to:
  /// **'Count finished goods'**
  String get countFinishedGoods;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @waitingForBarcode.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a barcode scan'**
  String get waitingForBarcode;

  /// No description provided for @workOrderDetected.
  ///
  /// In en, this message translates to:
  /// **'Detected from the barcode. A different product switches the work order.'**
  String get workOrderDetected;

  /// No description provided for @choosePcsPerPack.
  ///
  /// In en, this message translates to:
  /// **'Choose pcs per pack'**
  String get choosePcsPerPack;

  /// No description provided for @pcsPerPack.
  ///
  /// In en, this message translates to:
  /// **'Pcs per pack'**
  String get pcsPerPack;

  /// No description provided for @custom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom;

  /// No description provided for @enterPcsPerPack.
  ///
  /// In en, this message translates to:
  /// **'Enter pcs per pack'**
  String get enterPcsPerPack;

  /// No description provided for @customCapacity.
  ///
  /// In en, this message translates to:
  /// **'Custom capacity'**
  String get customCapacity;

  /// No description provided for @mixBox.
  ///
  /// In en, this message translates to:
  /// **'Mix box'**
  String get mixBox;

  /// No description provided for @mixBoxHint.
  ///
  /// In en, this message translates to:
  /// **'Leftovers under 12 can be mixed with a similar product of another type.'**
  String get mixBoxHint;

  /// No description provided for @closeMixBox.
  ///
  /// In en, this message translates to:
  /// **'Close mix box'**
  String get closeMixBox;

  /// No description provided for @use.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get use;

  /// No description provided for @dailyBatch.
  ///
  /// In en, this message translates to:
  /// **'Daily batch'**
  String get dailyBatch;

  /// No description provided for @target.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get target;

  /// No description provided for @noWorkOrder.
  ///
  /// In en, this message translates to:
  /// **'No work order'**
  String get noWorkOrder;

  /// No description provided for @scanCounting.
  ///
  /// In en, this message translates to:
  /// **'Scan counting'**
  String get scanCounting;

  /// No description provided for @noOpenBox.
  ///
  /// In en, this message translates to:
  /// **'No open box'**
  String get noOpenBox;

  /// No description provided for @productOngoing.
  ///
  /// In en, this message translates to:
  /// **'Product on going'**
  String get productOngoing;

  /// No description provided for @batchComplete.
  ///
  /// In en, this message translates to:
  /// **'Batch complete'**
  String get batchComplete;

  /// No description provided for @totalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Total per work order'**
  String get totalsTitle;

  /// No description provided for @totalsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Quantity already scanned. It does not change while scanning.'**
  String get totalsSubtitle;

  /// No description provided for @noWorkOrdersYet.
  ///
  /// In en, this message translates to:
  /// **'No work orders yet.'**
  String get noWorkOrdersYet;

  /// No description provided for @productFallback.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get productFallback;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'Product history'**
  String get historyTitle;

  /// No description provided for @boxContentHistory.
  ///
  /// In en, this message translates to:
  /// **'Box content history'**
  String get boxContentHistory;

  /// No description provided for @boxContentHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Contents of boxes already scanned.'**
  String get boxContentHistorySubtitle;

  /// No description provided for @noBoxContents.
  ///
  /// In en, this message translates to:
  /// **'No box contents yet.'**
  String get noBoxContents;

  /// No description provided for @rejectHistory.
  ///
  /// In en, this message translates to:
  /// **'Reject history'**
  String get rejectHistory;

  /// No description provided for @rejectHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Products scanned as rejected.'**
  String get rejectHistorySubtitle;

  /// No description provided for @cameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera is unavailable.'**
  String get cameraUnavailable;

  /// No description provided for @cameraUnavailableScan.
  ///
  /// In en, this message translates to:
  /// **'Camera is unavailable. Use Search or Gallery.'**
  String get cameraUnavailableScan;

  /// No description provided for @cameraUnavailableBox.
  ///
  /// In en, this message translates to:
  /// **'Camera is unavailable. Allow camera access to scan a box.'**
  String get cameraUnavailableBox;

  /// No description provided for @alignCode.
  ///
  /// In en, this message translates to:
  /// **'Align a code'**
  String get alignCode;

  /// No description provided for @gallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get gallery;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @packingTarget.
  ///
  /// In en, this message translates to:
  /// **'Packing target'**
  String get packingTarget;

  /// No description provided for @waitingScan.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a scan'**
  String get waitingScan;

  /// No description provided for @scanDetectsOrder.
  ///
  /// In en, this message translates to:
  /// **'Scan a barcode. The work order is detected automatically.'**
  String get scanDetectsOrder;

  /// No description provided for @scanMovesOrder.
  ///
  /// In en, this message translates to:
  /// **'Scan a product barcode. The work order switches automatically.'**
  String get scanMovesOrder;

  /// No description provided for @searchBarcode.
  ///
  /// In en, this message translates to:
  /// **'Search barcode'**
  String get searchBarcode;

  /// No description provided for @productOrBarcode.
  ///
  /// In en, this message translates to:
  /// **'Product name or barcode'**
  String get productOrBarcode;

  /// No description provided for @noMatchingBarcode.
  ///
  /// In en, this message translates to:
  /// **'No matching barcode.'**
  String get noMatchingBarcode;

  /// No description provided for @noCodeInPhoto.
  ///
  /// In en, this message translates to:
  /// **'No barcode or QR code in this photo.'**
  String get noCodeInPhoto;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @workOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Operators see these on the production work order list. The barcode is copied from the catalog product with the same name.'**
  String get workOrderHint;

  /// No description provided for @editWorkOrder.
  ///
  /// In en, this message translates to:
  /// **'Edit work order'**
  String get editWorkOrder;

  /// No description provided for @deleteWorkOrder.
  ///
  /// In en, this message translates to:
  /// **'Delete work order'**
  String get deleteWorkOrder;

  /// No description provided for @createWorkOrder.
  ///
  /// In en, this message translates to:
  /// **'Create work order'**
  String get createWorkOrder;

  /// No description provided for @updateWorkOrder.
  ///
  /// In en, this message translates to:
  /// **'Update work order'**
  String get updateWorkOrder;

  /// No description provided for @workOrderNumber.
  ///
  /// In en, this message translates to:
  /// **'Work order number'**
  String get workOrderNumber;

  /// No description provided for @productName.
  ///
  /// In en, this message translates to:
  /// **'Product name'**
  String get productName;

  /// No description provided for @barcodeFromCatalog.
  ///
  /// In en, this message translates to:
  /// **'Barcode is filled from the catalog product name.'**
  String get barcodeFromCatalog;

  /// No description provided for @targetQuantity.
  ///
  /// In en, this message translates to:
  /// **'Target quantity'**
  String get targetQuantity;

  /// No description provided for @noCatalogBarcode.
  ///
  /// In en, this message translates to:
  /// **'No catalog barcode matches this product name.'**
  String get noCatalogBarcode;

  /// No description provided for @addProduct.
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get addProduct;

  /// No description provided for @createWorkOrdersHint.
  ///
  /// In en, this message translates to:
  /// **'Create work orders for the production line'**
  String get createWorkOrdersHint;

  /// No description provided for @registered.
  ///
  /// In en, this message translates to:
  /// **'Registered'**
  String get registered;

  /// No description provided for @notRegistered.
  ///
  /// In en, this message translates to:
  /// **'Not registered'**
  String get notRegistered;

  /// No description provided for @products.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get products;

  /// No description provided for @catalog.
  ///
  /// In en, this message translates to:
  /// **'Catalog'**
  String get catalog;

  /// No description provided for @formula.
  ///
  /// In en, this message translates to:
  /// **'Formula'**
  String get formula;

  /// No description provided for @shortages.
  ///
  /// In en, this message translates to:
  /// **'Shortages'**
  String get shortages;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @labelTemplate.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get labelTemplate;

  /// No description provided for @labelTemplateHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the heading and lines printed on a box label.'**
  String get labelTemplateHint;

  /// No description provided for @labelPreview.
  ///
  /// In en, this message translates to:
  /// **'Label preview'**
  String get labelPreview;

  /// No description provided for @labelTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get labelTitle;

  /// No description provided for @labelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Subtitle'**
  String get labelSubtitle;

  /// No description provided for @showWorkOrder.
  ///
  /// In en, this message translates to:
  /// **'Show work order'**
  String get showWorkOrder;

  /// No description provided for @showBoxNumber.
  ///
  /// In en, this message translates to:
  /// **'Show box number'**
  String get showBoxNumber;

  /// No description provided for @showQuantity.
  ///
  /// In en, this message translates to:
  /// **'Show quantity'**
  String get showQuantity;

  /// No description provided for @showDetail.
  ///
  /// In en, this message translates to:
  /// **'Show mix lines'**
  String get showDetail;

  /// No description provided for @showQr.
  ///
  /// In en, this message translates to:
  /// **'Show QR'**
  String get showQr;

  /// No description provided for @showPayload.
  ///
  /// In en, this message translates to:
  /// **'Show QR text'**
  String get showPayload;

  /// No description provided for @saveTemplate.
  ///
  /// In en, this message translates to:
  /// **'Save template'**
  String get saveTemplate;

  /// No description provided for @templateSaved.
  ///
  /// In en, this message translates to:
  /// **'Label template saved.'**
  String get templateSaved;

  /// No description provided for @templateTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'The label title is required.'**
  String get templateTitleRequired;

  /// No description provided for @testPrint.
  ///
  /// In en, this message translates to:
  /// **'Test print label'**
  String get testPrint;

  /// No description provided for @testPrintSent.
  ///
  /// In en, this message translates to:
  /// **'The test label was sent to the printer.'**
  String get testPrintSent;

  /// No description provided for @workOrderTarget.
  ///
  /// In en, this message translates to:
  /// **'Work order target'**
  String get workOrderTarget;

  /// No description provided for @shortageQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity short'**
  String get shortageQuantity;

  /// No description provided for @shortageHint.
  ///
  /// In en, this message translates to:
  /// **'Compares each work order target with the quantity already scanned.'**
  String get shortageHint;

  /// No description provided for @noShortages.
  ///
  /// In en, this message translates to:
  /// **'No work order is short.'**
  String get noShortages;

  /// No description provided for @noProductsYet.
  ///
  /// In en, this message translates to:
  /// **'No products yet.'**
  String get noProductsYet;

  /// No description provided for @deleteProduct.
  ///
  /// In en, this message translates to:
  /// **'Delete product'**
  String get deleteProduct;

  /// No description provided for @updateProduct.
  ///
  /// In en, this message translates to:
  /// **'Update product'**
  String get updateProduct;

  /// No description provided for @createProduct.
  ///
  /// In en, this message translates to:
  /// **'Create product'**
  String get createProduct;

  /// No description provided for @qualityControl.
  ///
  /// In en, this message translates to:
  /// **'Quality control'**
  String get qualityControl;

  /// No description provided for @finishedAndRejectBody.
  ///
  /// In en, this message translates to:
  /// **'Quality Control separates passed and rejected goods. Passed goods go to production operators for packing, while rejected goods are scanned here into a mixed reject box, printed with a reject QR on the thermal printer, and tracked in repair stock.'**
  String get finishedAndRejectBody;

  /// No description provided for @scanRejectProduct.
  ///
  /// In en, this message translates to:
  /// **'Scan rejected product'**
  String get scanRejectProduct;

  /// No description provided for @rejectPacking.
  ///
  /// In en, this message translates to:
  /// **'Mixed reject box'**
  String get rejectPacking;

  /// No description provided for @noOpenRejectBox.
  ///
  /// In en, this message translates to:
  /// **'No mixed reject box is being packed yet.'**
  String get noOpenRejectBox;

  /// No description provided for @sealRejectBox.
  ///
  /// In en, this message translates to:
  /// **'Create & print reject QR'**
  String get sealRejectBox;

  /// No description provided for @printRejectQr.
  ///
  /// In en, this message translates to:
  /// **'Print QR'**
  String get printRejectQr;

  /// No description provided for @repairStock.
  ///
  /// In en, this message translates to:
  /// **'Repair stock'**
  String get repairStock;

  /// No description provided for @repairStockBody.
  ///
  /// In en, this message translates to:
  /// **'Scan or enter the reject box QR to update its repair stage.'**
  String get repairStockBody;

  /// No description provided for @noRepairBoxesYet.
  ///
  /// In en, this message translates to:
  /// **'No boxes in repair stock yet.'**
  String get noRepairBoxesYet;

  /// No description provided for @waitingRepair.
  ///
  /// In en, this message translates to:
  /// **'Waiting for repair'**
  String get waitingRepair;

  /// No description provided for @repairingNow.
  ///
  /// In en, this message translates to:
  /// **'In repair'**
  String get repairingNow;

  /// No description provided for @repairFinished.
  ///
  /// In en, this message translates to:
  /// **'Repair finished'**
  String get repairFinished;

  /// No description provided for @rejectQrLabel.
  ///
  /// In en, this message translates to:
  /// **'Reject QR or box number'**
  String get rejectQrLabel;

  /// No description provided for @findRepair.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get findRepair;

  /// No description provided for @startRepair.
  ///
  /// In en, this message translates to:
  /// **'Start repair'**
  String get startRepair;

  /// No description provided for @finishRepair.
  ///
  /// In en, this message translates to:
  /// **'Finish repair'**
  String get finishRepair;

  /// No description provided for @returnToRepairStock.
  ///
  /// In en, this message translates to:
  /// **'Return to stock'**
  String get returnToRepairStock;

  /// No description provided for @rejectScans.
  ///
  /// In en, this message translates to:
  /// **'Reject scans'**
  String get rejectScans;

  /// No description provided for @noRejectsYet.
  ///
  /// In en, this message translates to:
  /// **'No rejected products have been scanned yet.'**
  String get noRejectsYet;

  /// No description provided for @rejectRecorded.
  ///
  /// In en, this message translates to:
  /// **'Reject recorded'**
  String get rejectRecorded;

  /// No description provided for @scanRejectTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan rejected product'**
  String get scanRejectTitle;

  /// No description provided for @scanRejectHint.
  ///
  /// In en, this message translates to:
  /// **'Scan a rejected item. One scan goes into the reject box.'**
  String get scanRejectHint;

  /// No description provided for @exportExcel.
  ///
  /// In en, this message translates to:
  /// **'Export Excel'**
  String get exportExcel;

  /// No description provided for @totalFinished.
  ///
  /// In en, this message translates to:
  /// **'Total finished'**
  String get totalFinished;

  /// No description provided for @totalReject.
  ///
  /// In en, this message translates to:
  /// **'Total rejected'**
  String get totalReject;

  /// No description provided for @excelFailed.
  ///
  /// In en, this message translates to:
  /// **'The Excel report could not be created.'**
  String get excelFailed;

  /// No description provided for @warehouse.
  ///
  /// In en, this message translates to:
  /// **'Warehouse'**
  String get warehouse;

  /// No description provided for @productionStock.
  ///
  /// In en, this message translates to:
  /// **'Production stock'**
  String get productionStock;

  /// No description provided for @noReceivedOrders.
  ///
  /// In en, this message translates to:
  /// **'No orders have been received yet.'**
  String get noReceivedOrders;

  /// No description provided for @matches.
  ///
  /// In en, this message translates to:
  /// **'Matches'**
  String get matches;

  /// No description provided for @notYetMatching.
  ///
  /// In en, this message translates to:
  /// **'Not matching yet'**
  String get notYetMatching;

  /// No description provided for @scanInboundBox.
  ///
  /// In en, this message translates to:
  /// **'Scan inbound box'**
  String get scanInboundBox;

  /// No description provided for @buyerReturn.
  ///
  /// In en, this message translates to:
  /// **'Buyer return'**
  String get buyerReturn;

  /// No description provided for @receipts.
  ///
  /// In en, this message translates to:
  /// **'Receipts'**
  String get receipts;

  /// No description provided for @noBoxesReceived.
  ///
  /// In en, this message translates to:
  /// **'No boxes received yet.'**
  String get noBoxesReceived;

  /// No description provided for @warehouseSearch.
  ///
  /// In en, this message translates to:
  /// **'Search item'**
  String get warehouseSearch;

  /// No description provided for @warehouseSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Item name in the warehouse'**
  String get warehouseSearchHint;

  /// No description provided for @warehouseSearchAction.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get warehouseSearchAction;

  /// No description provided for @warehouseSearchWaiting.
  ///
  /// In en, this message translates to:
  /// **'Reading the warehouse boxes...'**
  String get warehouseSearchWaiting;

  /// No description provided for @warehouseItemMissing.
  ///
  /// In en, this message translates to:
  /// **'That item is not in warehouse stock.'**
  String get warehouseItemMissing;

  /// No description provided for @buyerName.
  ///
  /// In en, this message translates to:
  /// **'Buyer name'**
  String get buyerName;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @scanOutboundBox.
  ///
  /// In en, this message translates to:
  /// **'Scan outbound box'**
  String get scanOutboundBox;

  /// No description provided for @scanInboundBoxTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan inbound box'**
  String get scanInboundBoxTitle;

  /// No description provided for @outboundHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the buyer demand, then scan boxes. The invoice is created when the box content matches the demand.'**
  String get outboundHint;

  /// No description provided for @demandPcs.
  ///
  /// In en, this message translates to:
  /// **'Demand (pcs)'**
  String get demandPcs;

  /// No description provided for @scanBox.
  ///
  /// In en, this message translates to:
  /// **'Scan box'**
  String get scanBox;

  /// No description provided for @createInvoice.
  ///
  /// In en, this message translates to:
  /// **'Create invoice'**
  String get createInvoice;

  /// No description provided for @chooseProduct.
  ///
  /// In en, this message translates to:
  /// **'Choose a product.'**
  String get chooseProduct;

  /// No description provided for @boxNotFound.
  ///
  /// In en, this message translates to:
  /// **'Box was not found.'**
  String get boxNotFound;

  /// No description provided for @boxManifest.
  ///
  /// In en, this message translates to:
  /// **'Box manifest'**
  String get boxManifest;

  /// No description provided for @confirmReceipt.
  ///
  /// In en, this message translates to:
  /// **'Confirm receipt'**
  String get confirmReceipt;

  /// No description provided for @receiptSaved.
  ///
  /// In en, this message translates to:
  /// **'Receipt saved. Stock updated.'**
  String get receiptSaved;

  /// No description provided for @expectedQty.
  ///
  /// In en, this message translates to:
  /// **'Expected qty'**
  String get expectedQty;

  /// No description provided for @boxNo.
  ///
  /// In en, this message translates to:
  /// **'Box no'**
  String get boxNo;

  /// No description provided for @checkForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkForUpdates;

  /// No description provided for @checkingForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates...'**
  String get checkingForUpdates;

  /// No description provided for @updateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'App is up to date'**
  String get updateUpToDate;

  /// No description provided for @updateUpToDateBody.
  ///
  /// In en, this message translates to:
  /// **'You are using the latest available version.'**
  String get updateUpToDateBody;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateAvailableTitle;

  /// No description provided for @updateAvailableBody.
  ///
  /// In en, this message translates to:
  /// **'A newer version is available. Download and install it now?'**
  String get updateAvailableBody;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredBody.
  ///
  /// In en, this message translates to:
  /// **'This version is no longer supported. Please update to continue.'**
  String get updateRequiredBody;

  /// No description provided for @downloadUpdate.
  ///
  /// In en, this message translates to:
  /// **'Download update'**
  String get downloadUpdate;

  /// No description provided for @downloadingUpdate.
  ///
  /// In en, this message translates to:
  /// **'Downloading update...'**
  String get downloadingUpdate;

  /// No description provided for @installUpdate.
  ///
  /// In en, this message translates to:
  /// **'Install update'**
  String get installUpdate;

  /// No description provided for @installUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'The APK has been downloaded. Install it to finish the update.'**
  String get installUpdateBody;

  /// No description provided for @updateReadyToInstall.
  ///
  /// In en, this message translates to:
  /// **'Update ready to install'**
  String get updateReadyToInstall;

  /// No description provided for @currentVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Current version'**
  String get currentVersionLabel;

  /// No description provided for @latestVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Latest version'**
  String get latestVersionLabel;

  /// No description provided for @releaseNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Release notes'**
  String get releaseNotesLabel;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get updateNow;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @openInstallSettings.
  ///
  /// In en, this message translates to:
  /// **'Open install settings'**
  String get openInstallSettings;

  /// No description provided for @updateManifestNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Update manifest URL is not configured.'**
  String get updateManifestNotConfigured;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not check for updates.'**
  String get updateCheckFailed;

  /// No description provided for @updateDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not download the update.'**
  String get updateDownloadFailed;

  /// No description provided for @updateInstallFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the installer.'**
  String get updateInstallFailed;

  /// No description provided for @updateInstallPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'Allow Manufex to install app updates, then try again.'**
  String get updateInstallPermissionBody;

  /// No description provided for @noReleaseNotes.
  ///
  /// In en, this message translates to:
  /// **'No release notes.'**
  String get noReleaseNotes;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
