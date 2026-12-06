import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_l10n_en.dart';
import 'app_l10n_he.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppL10n
/// returned by `AppL10n.of(context)`.
///
/// Applications need to include `AppL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppL10n.localizationsDelegates,
///   supportedLocales: AppL10n.supportedLocales,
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
/// be consistent with the languages listed in the AppL10n.supportedLocales
/// property.
abstract class AppL10n {
  AppL10n(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppL10n of(BuildContext context) {
    return Localizations.of<AppL10n>(context, AppL10n)!;
  }

  static const LocalizationsDelegate<AppL10n> delegate = _AppL10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('he'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'ZT Wallet'**
  String get appTitle;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied. It will be cleared from the clipboard soon.'**
  String get copied;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @call.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get call;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @pin.
  ///
  /// In en, this message translates to:
  /// **'Pin to the top'**
  String get pin;

  /// No description provided for @unpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get unpin;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @field.
  ///
  /// In en, this message translates to:
  /// **'Field'**
  String get field;

  /// No description provided for @reveal.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get reveal;

  /// No description provided for @hide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hide;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @revealTitle.
  ///
  /// In en, this message translates to:
  /// **'Show a hidden detail'**
  String get revealTitle;

  /// No description provided for @revealMessage.
  ///
  /// In en, this message translates to:
  /// **'Confirm it\'s you to see or copy card and document numbers.'**
  String get revealMessage;

  /// No description provided for @couldNotOpen.
  ///
  /// In en, this message translates to:
  /// **'Your wallet couldn\'t be opened. Try again in a moment.'**
  String get couldNotOpen;

  /// No description provided for @couldNotSave.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. Try again.'**
  String get couldNotSave;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search your wallet'**
  String get searchHint;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @allItems.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allItems;

  /// No description provided for @nothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches. Hidden numbers aren\'t searched.'**
  String get nothingFound;

  /// No description provided for @emptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your wallet is empty'**
  String get emptyTitle;

  /// No description provided for @emptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add your cards, ID, insurance, membership cards and tickets. Everything is encrypted on this phone before it syncs, so only you can read it.'**
  String get emptyBody;

  /// No description provided for @addWhat.
  ///
  /// In en, this message translates to:
  /// **'What would you like to add?'**
  String get addWhat;

  /// No description provided for @typePayment.
  ///
  /// In en, this message translates to:
  /// **'Payment card'**
  String get typePayment;

  /// No description provided for @typePaymentHint.
  ///
  /// In en, this message translates to:
  /// **'Credit, debit or prepaid card'**
  String get typePaymentHint;

  /// No description provided for @typeIdentity.
  ///
  /// In en, this message translates to:
  /// **'ID or passport'**
  String get typeIdentity;

  /// No description provided for @typeIdentityHint.
  ///
  /// In en, this message translates to:
  /// **'ID card, passport, driving licence'**
  String get typeIdentityHint;

  /// No description provided for @typeInsurance.
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get typeInsurance;

  /// No description provided for @typeInsuranceHint.
  ///
  /// In en, this message translates to:
  /// **'Health, travel, car or home policy'**
  String get typeInsuranceHint;

  /// No description provided for @typeLoyalty.
  ///
  /// In en, this message translates to:
  /// **'Membership card'**
  String get typeLoyalty;

  /// No description provided for @typeLoyaltyHint.
  ///
  /// In en, this message translates to:
  /// **'Loyalty, club or library card'**
  String get typeLoyaltyHint;

  /// No description provided for @typePass.
  ///
  /// In en, this message translates to:
  /// **'Ticket or pass'**
  String get typePass;

  /// No description provided for @typePassHint.
  ///
  /// In en, this message translates to:
  /// **'Boarding pass, event ticket, voucher'**
  String get typePassHint;

  /// No description provided for @typeCustom.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get typeCustom;

  /// No description provided for @typeCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Anything else, with your own fields'**
  String get typeCustomHint;

  /// No description provided for @sectionPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment cards'**
  String get sectionPayment;

  /// No description provided for @sectionIdentity.
  ///
  /// In en, this message translates to:
  /// **'IDs and passports'**
  String get sectionIdentity;

  /// No description provided for @sectionInsurance.
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get sectionInsurance;

  /// No description provided for @sectionLoyalty.
  ///
  /// In en, this message translates to:
  /// **'Membership cards'**
  String get sectionLoyalty;

  /// No description provided for @sectionPass.
  ///
  /// In en, this message translates to:
  /// **'Tickets and passes'**
  String get sectionPass;

  /// No description provided for @sectionCustom.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get sectionCustom;

  /// No description provided for @fieldCardholder.
  ///
  /// In en, this message translates to:
  /// **'Name on card'**
  String get fieldCardholder;

  /// No description provided for @fieldCardNumber.
  ///
  /// In en, this message translates to:
  /// **'Card number'**
  String get fieldCardNumber;

  /// No description provided for @fieldCardExpiry.
  ///
  /// In en, this message translates to:
  /// **'Expiry (MM/YY)'**
  String get fieldCardExpiry;

  /// No description provided for @fieldIssuer.
  ///
  /// In en, this message translates to:
  /// **'Bank or issuer'**
  String get fieldIssuer;

  /// No description provided for @fieldBillingAddress.
  ///
  /// In en, this message translates to:
  /// **'Billing address'**
  String get fieldBillingAddress;

  /// No description provided for @fieldDocumentKind.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get fieldDocumentKind;

  /// No description provided for @fieldDocumentNumber.
  ///
  /// In en, this message translates to:
  /// **'Document number'**
  String get fieldDocumentNumber;

  /// No description provided for @fieldFullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fieldFullName;

  /// No description provided for @fieldBirthDate.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get fieldBirthDate;

  /// No description provided for @fieldIssueDate.
  ///
  /// In en, this message translates to:
  /// **'Issued on'**
  String get fieldIssueDate;

  /// No description provided for @fieldExpiryDate.
  ///
  /// In en, this message translates to:
  /// **'Expires on'**
  String get fieldExpiryDate;

  /// No description provided for @fieldCountry.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get fieldCountry;

  /// No description provided for @fieldInsurer.
  ///
  /// In en, this message translates to:
  /// **'Insurer'**
  String get fieldInsurer;

  /// No description provided for @fieldPolicyNumber.
  ///
  /// In en, this message translates to:
  /// **'Policy number'**
  String get fieldPolicyNumber;

  /// No description provided for @fieldInsured.
  ///
  /// In en, this message translates to:
  /// **'Who is covered'**
  String get fieldInsured;

  /// No description provided for @fieldValidFrom.
  ///
  /// In en, this message translates to:
  /// **'Valid from'**
  String get fieldValidFrom;

  /// No description provided for @fieldClaimsPhone.
  ///
  /// In en, this message translates to:
  /// **'Claims phone'**
  String get fieldClaimsPhone;

  /// No description provided for @fieldShop.
  ///
  /// In en, this message translates to:
  /// **'Shop or club'**
  String get fieldShop;

  /// No description provided for @fieldMemberNumber.
  ///
  /// In en, this message translates to:
  /// **'Member number'**
  String get fieldMemberNumber;

  /// No description provided for @fieldMemberName.
  ///
  /// In en, this message translates to:
  /// **'Member name'**
  String get fieldMemberName;

  /// No description provided for @fieldPassKind.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get fieldPassKind;

  /// No description provided for @fieldWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get fieldWhen;

  /// No description provided for @fieldPlace.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get fieldPlace;

  /// No description provided for @fieldReference.
  ///
  /// In en, this message translates to:
  /// **'Booking reference'**
  String get fieldReference;

  /// No description provided for @fieldSeat.
  ///
  /// In en, this message translates to:
  /// **'Seat'**
  String get fieldSeat;

  /// No description provided for @kindIdCard.
  ///
  /// In en, this message translates to:
  /// **'ID card'**
  String get kindIdCard;

  /// No description provided for @kindPassport.
  ///
  /// In en, this message translates to:
  /// **'Passport'**
  String get kindPassport;

  /// No description provided for @kindDrivingLicence.
  ///
  /// In en, this message translates to:
  /// **'Driving licence'**
  String get kindDrivingLicence;

  /// No description provided for @kindResidencePermit.
  ///
  /// In en, this message translates to:
  /// **'Residence permit'**
  String get kindResidencePermit;

  /// No description provided for @kindBoardingPass.
  ///
  /// In en, this message translates to:
  /// **'Boarding pass'**
  String get kindBoardingPass;

  /// No description provided for @kindTicket.
  ///
  /// In en, this message translates to:
  /// **'Ticket'**
  String get kindTicket;

  /// No description provided for @kindVoucher.
  ///
  /// In en, this message translates to:
  /// **'Voucher'**
  String get kindVoucher;

  /// No description provided for @kindOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get kindOther;

  /// No description provided for @expired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get expired;

  /// No description provided for @expiresInDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Expires today} =1{Expires tomorrow} other{Expires in {days} days}}'**
  String expiresInDays(int days);

  /// No description provided for @moveToFolder.
  ///
  /// In en, this message translates to:
  /// **'Move to folder'**
  String get moveToFolder;

  /// No description provided for @noFolder.
  ///
  /// In en, this message translates to:
  /// **'No folder'**
  String get noFolder;

  /// No description provided for @noFoldersYet.
  ///
  /// In en, this message translates to:
  /// **'No folders yet. Make them in Settings, Folders.'**
  String get noFoldersYet;

  /// No description provided for @trashQuestion.
  ///
  /// In en, this message translates to:
  /// **'Move {name} to the trash?'**
  String trashQuestion(String name);

  /// No description provided for @trashBody.
  ///
  /// In en, this message translates to:
  /// **'It stays in the trash for 30 days, on all your devices, then it is deleted for good.'**
  String get trashBody;

  /// No description provided for @moveToTrash.
  ///
  /// In en, this message translates to:
  /// **'Move to trash'**
  String get moveToTrash;

  /// No description provided for @movedToTrash.
  ///
  /// In en, this message translates to:
  /// **'Moved to the trash'**
  String get movedToTrash;

  /// No description provided for @gone.
  ///
  /// In en, this message translates to:
  /// **'This item was deleted.'**
  String get gone;

  /// No description provided for @noDetails.
  ///
  /// In en, this message translates to:
  /// **'No details yet. Tap Edit to add them.'**
  String get noDetails;

  /// No description provided for @securityCode.
  ///
  /// In en, this message translates to:
  /// **'Security code (CVV)'**
  String get securityCode;

  /// No description provided for @securityCodeNotHere.
  ///
  /// In en, this message translates to:
  /// **'Not on this phone. Security codes are never synced; add it here if you want it on this phone too.'**
  String get securityCodeNotHere;

  /// No description provided for @securityCodeOnlyHere.
  ///
  /// In en, this message translates to:
  /// **'Optional. Kept on this phone only: never synced, backed up or exported.'**
  String get securityCodeOnlyHere;

  /// No description provided for @securityCodeSavedHere.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. Type a new one to change it.'**
  String get securityCodeSavedHere;

  /// No description provided for @forgetSecurityCode.
  ///
  /// In en, this message translates to:
  /// **'Remove the code from this phone'**
  String get forgetSecurityCode;

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get title;

  /// No description provided for @titleHint.
  ///
  /// In en, this message translates to:
  /// **'Optional, like \"Travel card\"'**
  String get titleHint;

  /// No description provided for @addType.
  ///
  /// In en, this message translates to:
  /// **'Add {type}'**
  String addType(String type);

  /// No description provided for @editType.
  ///
  /// In en, this message translates to:
  /// **'Edit {type}'**
  String editType(String type);

  /// No description provided for @addField.
  ///
  /// In en, this message translates to:
  /// **'Add a field'**
  String get addField;

  /// No description provided for @fieldName.
  ///
  /// In en, this message translates to:
  /// **'Field name'**
  String get fieldName;

  /// No description provided for @fieldValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get fieldValue;

  /// No description provided for @hideValue.
  ///
  /// In en, this message translates to:
  /// **'Hide this value'**
  String get hideValue;

  /// No description provided for @removeField.
  ///
  /// In en, this message translates to:
  /// **'Remove field'**
  String get removeField;

  /// No description provided for @folder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get folder;

  /// No description provided for @pickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get pickDate;

  /// No description provided for @cardExpiryHint.
  ///
  /// In en, this message translates to:
  /// **'MM/YY'**
  String get cardExpiryHint;

  /// No description provided for @cardExpiryInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use month and year, like 08/27'**
  String get cardExpiryInvalid;

  /// No description provided for @cardNumberLooksWrong.
  ///
  /// In en, this message translates to:
  /// **'This number doesn\'t look right. Check it against the card.'**
  String get cardNumberLooksWrong;

  /// No description provided for @clearClipboard.
  ///
  /// In en, this message translates to:
  /// **'Clear copied details'**
  String get clearClipboard;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @afterSeconds.
  ///
  /// In en, this message translates to:
  /// **'After {n} seconds'**
  String afterSeconds(int n);

  /// No description provided for @folders.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get folders;

  /// No description provided for @foldersHint.
  ///
  /// In en, this message translates to:
  /// **'Group cards and documents, like Family or Work'**
  String get foldersHint;

  /// No description provided for @foldersCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{One folder} other{{n} folders}}'**
  String foldersCount(int n);

  /// No description provided for @foldersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No folders yet. A folder groups cards and documents, like Family or Travel.'**
  String get foldersEmpty;

  /// No description provided for @folderItems.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Empty} =1{One item} other{{n} items}}'**
  String folderItems(int n);

  /// No description provided for @newFolder.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get newFolder;

  /// No description provided for @renameFolder.
  ///
  /// In en, this message translates to:
  /// **'Rename folder'**
  String get renameFolder;

  /// No description provided for @folderName.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get folderName;

  /// No description provided for @folderNameTaken.
  ///
  /// In en, this message translates to:
  /// **'There is already a folder with this name'**
  String get folderNameTaken;

  /// No description provided for @deleteFolder.
  ///
  /// In en, this message translates to:
  /// **'Delete folder'**
  String get deleteFolder;

  /// No description provided for @deleteFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteFolderTitle(String name);

  /// No description provided for @deleteFolderBody.
  ///
  /// In en, this message translates to:
  /// **'What is in it stays in your wallet, outside any folder.'**
  String get deleteFolderBody;

  /// No description provided for @trash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trash;

  /// No description provided for @trashEmpty.
  ///
  /// In en, this message translates to:
  /// **'The trash is empty'**
  String get trashEmpty;

  /// No description provided for @trashCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{One item} other{{n} items}}'**
  String trashCount(int n);

  /// No description provided for @trashHint.
  ///
  /// In en, this message translates to:
  /// **'Items stay here for 30 days, then they are deleted for good.'**
  String get trashHint;

  /// No description provided for @daysLeft.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Deleted today} =1{Deleted in a day} other{Deleted in {n} days}}'**
  String daysLeft(int n);

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Put back'**
  String get restore;

  /// No description provided for @deleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete for good'**
  String get deleteForever;

  /// No description provided for @deleteForeverTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name} for good?'**
  String deleteForeverTitle(String name);

  /// No description provided for @deleteForeverBody.
  ///
  /// In en, this message translates to:
  /// **'It will be deleted on all your devices, and its security code on this phone with it.'**
  String get deleteForeverBody;

  /// No description provided for @scans.
  ///
  /// In en, this message translates to:
  /// **'Scans'**
  String get scans;

  /// No description provided for @addScan.
  ///
  /// In en, this message translates to:
  /// **'Add a scan'**
  String get addScan;

  /// No description provided for @addAnotherScan.
  ///
  /// In en, this message translates to:
  /// **'Add another scan'**
  String get addAnotherScan;

  /// No description provided for @scanReading.
  ///
  /// In en, this message translates to:
  /// **'Reading the scan…'**
  String get scanReading;

  /// No description provided for @scanFront.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get scanFront;

  /// No description provided for @scanBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get scanBack;

  /// No description provided for @scanPage.
  ///
  /// In en, this message translates to:
  /// **'Page {number}'**
  String scanPage(int number);

  /// No description provided for @scanTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get scanTakePhoto;

  /// No description provided for @scanChoosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo'**
  String get scanChoosePhoto;

  /// No description provided for @scanChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get scanChooseFile;

  /// No description provided for @scanChooseFileHint.
  ///
  /// In en, this message translates to:
  /// **'A PDF or a picture'**
  String get scanChooseFileHint;

  /// No description provided for @scanNotPicture.
  ///
  /// In en, this message translates to:
  /// **'That file isn\'t a picture or a PDF.'**
  String get scanNotPicture;

  /// No description provided for @scanTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That file is too big. A scan can be up to 20 MB.'**
  String get scanTooLarge;

  /// No description provided for @scanCouldNotKeep.
  ///
  /// In en, this message translates to:
  /// **'The scan couldn\'t be kept. Try again.'**
  String get scanCouldNotKeep;

  /// No description provided for @scanCouldNotOpen.
  ///
  /// In en, this message translates to:
  /// **'This scan couldn\'t be opened. It may still be on its way from your other phone.'**
  String get scanCouldNotOpen;

  /// No description provided for @scanRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove scan'**
  String get scanRemove;

  /// No description provided for @scanSaveCopy.
  ///
  /// In en, this message translates to:
  /// **'Save a copy'**
  String get scanSaveCopy;

  /// No description provided for @scanSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get scanSaved;

  /// No description provided for @cropTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get cropTitle;

  /// No description provided for @cropHint.
  ///
  /// In en, this message translates to:
  /// **'Move and zoom the photo so the card or page fills the frame.'**
  String get cropHint;

  /// No description provided for @cropCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get cropCard;

  /// No description provided for @cropPage.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get cropPage;

  /// No description provided for @cropWhole.
  ///
  /// In en, this message translates to:
  /// **'Whole'**
  String get cropWhole;

  /// No description provided for @rotate.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get rotate;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @foundTitle.
  ///
  /// In en, this message translates to:
  /// **'Found on the scan'**
  String get foundTitle;

  /// No description provided for @foundBody.
  ///
  /// In en, this message translates to:
  /// **'Tick what to fill in, and check each value: reading a photo can get a letter wrong.'**
  String get foundBody;

  /// No description provided for @foundSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get foundSkip;

  /// No description provided for @foundFill.
  ///
  /// In en, this message translates to:
  /// **'Fill in'**
  String get foundFill;

  /// No description provided for @addCode.
  ///
  /// In en, this message translates to:
  /// **'Add a barcode or QR code'**
  String get addCode;

  /// No description provided for @changeCode.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeCode;

  /// No description provided for @removeCode.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeCode;

  /// No description provided for @scanCode.
  ///
  /// In en, this message translates to:
  /// **'Scan with the camera'**
  String get scanCode;

  /// No description provided for @scanCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the barcode or QR code.'**
  String get scanCodeHint;

  /// No description provided for @cameraRefused.
  ///
  /// In en, this message translates to:
  /// **'The camera isn\'t allowed. Allow it in the phone\'s settings to scan.'**
  String get cameraRefused;

  /// No description provided for @typeCode.
  ///
  /// In en, this message translates to:
  /// **'Type it in'**
  String get typeCode;

  /// No description provided for @codeValue.
  ///
  /// In en, this message translates to:
  /// **'Number or text'**
  String get codeValue;

  /// No description provided for @codeFormat.
  ///
  /// In en, this message translates to:
  /// **'Kind of code'**
  String get codeFormat;

  /// No description provided for @codeInvalid.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be a {format} code. Check the number or pick another kind.'**
  String codeInvalid(String format);

  /// No description provided for @codeFromPicture.
  ///
  /// In en, this message translates to:
  /// **'Read from a picture'**
  String get codeFromPicture;

  /// No description provided for @codeFromPictureHint.
  ///
  /// In en, this message translates to:
  /// **'A screenshot or photo of a QR code'**
  String get codeFromPictureHint;

  /// No description provided for @codeNotFound.
  ///
  /// In en, this message translates to:
  /// **'No QR code was found in that picture.'**
  String get codeNotFound;

  /// No description provided for @codeCannotDraw.
  ///
  /// In en, this message translates to:
  /// **'This code can\'t be drawn. Check its value.'**
  String get codeCannotDraw;

  /// No description provided for @codeTapToShow.
  ///
  /// In en, this message translates to:
  /// **'Tap to show it full screen for the scanner'**
  String get codeTapToShow;

  /// No description provided for @remindBeforeExpiry.
  ///
  /// In en, this message translates to:
  /// **'Remind me before it expires'**
  String get remindBeforeExpiry;

  /// No description provided for @remindBeforeExpiryHint.
  ///
  /// In en, this message translates to:
  /// **'How many days before is set in Settings'**
  String get remindBeforeExpiryHint;

  /// No description provided for @pickDateTime.
  ///
  /// In en, this message translates to:
  /// **'Pick a day and time'**
  String get pickDateTime;

  /// No description provided for @importPass.
  ///
  /// In en, this message translates to:
  /// **'Import a pass (.pkpass)'**
  String get importPass;

  /// No description provided for @importPassHint.
  ///
  /// In en, this message translates to:
  /// **'A boarding pass, ticket or store card file'**
  String get importPassHint;

  /// No description provided for @passNotReadable.
  ///
  /// In en, this message translates to:
  /// **'That file isn\'t a pass that can be read.'**
  String get passNotReadable;

  /// No description provided for @reminderNamed.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Expires tomorrow, {date}.} other{Expires in {days} days, on {date}.}}'**
  String reminderNamed(int days, String date);

  /// No description provided for @reminderHidden.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Something in your wallet expires tomorrow.} other{Something in your wallet expires in {days} days.}}'**
  String reminderHidden(int days);

  /// No description provided for @remindersChannel.
  ///
  /// In en, this message translates to:
  /// **'Expiry reminders'**
  String get remindersChannel;

  /// No description provided for @settingReminders.
  ///
  /// In en, this message translates to:
  /// **'Expiry reminders'**
  String get settingReminders;

  /// No description provided for @settingRemindersOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingRemindersOff;

  /// No description provided for @reminderDaysSummary.
  ///
  /// In en, this message translates to:
  /// **'{days} days before'**
  String reminderDaysSummary(String days);

  /// No description provided for @reminderDaysTitle.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get reminderDaysTitle;

  /// No description provided for @reminderDaysChoice.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day before} other{{days} days before}}'**
  String reminderDaysChoice(int days);

  /// No description provided for @settingReminderNames.
  ///
  /// In en, this message translates to:
  /// **'Show names in reminders'**
  String get settingReminderNames;

  /// No description provided for @settingReminderNamesHint.
  ///
  /// In en, this message translates to:
  /// **'Off: \"Something in your wallet expires in 30 days\", so the lock screen doesn\'t say what you carry.'**
  String get settingReminderNamesHint;

  /// No description provided for @settingWidget.
  ///
  /// In en, this message translates to:
  /// **'Show details on the home screen'**
  String get settingWidget;

  /// No description provided for @settingWidgetHint.
  ///
  /// In en, this message translates to:
  /// **'Off: the widget shows a lock. On: the name and barcode of the membership card you pick are stored unencrypted on this phone for the home screen.'**
  String get settingWidgetHint;

  /// No description provided for @addToCalendar.
  ///
  /// In en, this message translates to:
  /// **'Add to calendar'**
  String get addToCalendar;

  /// No description provided for @calendarExpires.
  ///
  /// In en, this message translates to:
  /// **'{name} expires'**
  String calendarExpires(String name);

  /// No description provided for @noCalendarApp.
  ///
  /// In en, this message translates to:
  /// **'No calendar app on this phone took the event.'**
  String get noCalendarApp;

  /// No description provided for @widgetShow.
  ///
  /// In en, this message translates to:
  /// **'Show on the home screen'**
  String get widgetShow;

  /// No description provided for @widgetRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from the home screen'**
  String get widgetRemove;

  /// No description provided for @widgetConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Show this card on the home screen?'**
  String get widgetConfirmTitle;

  /// No description provided for @widgetConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Its name and barcode are stored unencrypted on this phone, so the home screen can show them while the wallet is locked. Then add the \"Membership card\" widget from your home screen\'s widget list.'**
  String get widgetConfirmBody;

  /// No description provided for @widgetShown.
  ///
  /// In en, this message translates to:
  /// **'It\'s on the home screen widget now.'**
  String get widgetShown;

  /// No description provided for @familyShare.
  ///
  /// In en, this message translates to:
  /// **'Show in a family circle'**
  String get familyShare;

  /// No description provided for @familyPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Show in a family circle'**
  String get familyPickTitle;

  /// No description provided for @familyPickBody.
  ///
  /// In en, this message translates to:
  /// **'Everyone in the circle can see this item\'s details, including numbers, in their own ZT Wallet and in ZT Family. Scans and a card\'s security code stay with you.'**
  String get familyPickBody;

  /// No description provided for @familyNotShown.
  ///
  /// In en, this message translates to:
  /// **'Not shown'**
  String get familyNotShown;

  /// No description provided for @familyCircleUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Family circle'**
  String get familyCircleUnnamed;

  /// No description provided for @familyShownIn.
  ///
  /// In en, this message translates to:
  /// **'Shown in {circle}'**
  String familyShownIn(String circle);

  /// No description provided for @familyShownHint.
  ///
  /// In en, this message translates to:
  /// **'Others there see the details, not the scans or security code'**
  String get familyShownHint;

  /// No description provided for @familyThroughFolder.
  ///
  /// In en, this message translates to:
  /// **'Through the folder {folder}'**
  String familyThroughFolder(String folder);

  /// No description provided for @familyFolderNote.
  ///
  /// In en, this message translates to:
  /// **'Everything in the folder {folder} is shown in {circle}.'**
  String familyFolderNote(String folder, String circle);

  /// No description provided for @familyFolderShare.
  ///
  /// In en, this message translates to:
  /// **'Show the folder in a family circle'**
  String get familyFolderShare;

  /// No description provided for @familyFolderBody.
  ///
  /// In en, this message translates to:
  /// **'Everyone in the circle can see the details of every item in this folder, including numbers, now and as you add more. Scans and security codes stay with you.'**
  String get familyFolderBody;

  /// No description provided for @familyNoCircles.
  ///
  /// In en, this message translates to:
  /// **'Join a family circle in ZT Family first. Then you can show cards and documents there.'**
  String get familyNoCircles;

  /// No description provided for @familySection.
  ///
  /// In en, this message translates to:
  /// **'From your family'**
  String get familySection;

  /// No description provided for @familyFrom.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String familyFrom(String name);

  /// No description provided for @familySomeone.
  ///
  /// In en, this message translates to:
  /// **'someone in the family'**
  String get familySomeone;

  /// No description provided for @familySharedBy.
  ///
  /// In en, this message translates to:
  /// **'Shared by {name} in {circle}'**
  String familySharedBy(String name, String circle);

  /// No description provided for @familyReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Only {name} can change it.'**
  String familyReadOnly(String name);

  /// No description provided for @familySharedIcon.
  ///
  /// In en, this message translates to:
  /// **'Shown in a family circle'**
  String get familySharedIcon;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @pickTitle.
  ///
  /// In en, this message translates to:
  /// **'Insert into ZT Keyboard'**
  String get pickTitle;

  /// No description provided for @pickFillTitle.
  ///
  /// In en, this message translates to:
  /// **'Fill a card in ZT Browser'**
  String get pickFillTitle;

  /// No description provided for @pickHint.
  ///
  /// In en, this message translates to:
  /// **'Only the detail you tap goes to the keyboard, typed in the field you came from.'**
  String get pickHint;

  /// No description provided for @pickCardHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a card. Only this goes to the keyboard: {detail}.'**
  String pickCardHint(String detail);

  /// No description provided for @pickFillHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a card. Its number, expiry and name go to ZT Browser for this form, and the security code when it is kept on this phone.'**
  String get pickFillHint;

  /// No description provided for @pickNoCards.
  ///
  /// In en, this message translates to:
  /// **'No payment cards in the wallet yet.'**
  String get pickNoCards;

  /// No description provided for @pickNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing in the wallet yet.'**
  String get pickNothing;

  /// No description provided for @pickMissing.
  ///
  /// In en, this message translates to:
  /// **'That card doesn\'t have this detail saved.'**
  String get pickMissing;

  /// No description provided for @pickNoDetails.
  ///
  /// In en, this message translates to:
  /// **'Nothing to insert from this item.'**
  String get pickNoDetails;

  /// No description provided for @settingImport.
  ///
  /// In en, this message translates to:
  /// **'Import cards'**
  String get settingImport;

  /// No description provided for @settingImportHint.
  ///
  /// In en, this message translates to:
  /// **'From Proton Pass, Bitwarden or Catima'**
  String get settingImportHint;

  /// No description provided for @importPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Password for this export'**
  String get importPasswordTitle;

  /// No description provided for @importPasswordBody.
  ///
  /// In en, this message translates to:
  /// **'Catima asked for this password when you exported.'**
  String get importPasswordBody;

  /// No description provided for @importPasswordField.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get importPasswordField;

  /// No description provided for @importWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'That password doesn\'t open this file. Try again.'**
  String get importWrongPassword;

  /// No description provided for @importUnknown.
  ///
  /// In en, this message translates to:
  /// **'The Wallet can\'t read this file. Use the unencrypted JSON export from Proton Pass or Bitwarden, or Catima\'s export.'**
  String get importUnknown;

  /// No description provided for @importEncrypted.
  ///
  /// In en, this message translates to:
  /// **'This export is encrypted. Export again without encryption (in Proton Pass: JSON without a PGP passphrase; in Bitwarden: .json, not password protected), import it, then delete it.'**
  String get importEncrypted;

  /// No description provided for @importNothing.
  ///
  /// In en, this message translates to:
  /// **'There are no payment or loyalty cards in this file.'**
  String get importNothing;

  /// No description provided for @importTitle.
  ///
  /// In en, this message translates to:
  /// **'Import from {source}?'**
  String importTitle(String source);

  /// No description provided for @importPayment.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{One payment card} other{{n} payment cards}}'**
  String importPayment(int n);

  /// No description provided for @importLoyalty.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{One loyalty card} other{{n} loyalty cards}}'**
  String importLoyalty(int n);

  /// No description provided for @importCodesNote.
  ///
  /// In en, this message translates to:
  /// **'Security codes (CVV) are kept on this phone only. They are never synced or backed up.'**
  String get importCodesNote;

  /// No description provided for @importLeftOut.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{One other entry (a login, note or identity) is not read.} other{{n} other entries (logins, notes, identities) are not read.}}'**
  String importLeftOut(int n);

  /// No description provided for @importDeleteFile.
  ///
  /// In en, this message translates to:
  /// **'The export file isn\'t encrypted: delete it once the cards are in.'**
  String get importDeleteFile;

  /// No description provided for @importAction.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importAction;

  /// No description provided for @importWorking.
  ///
  /// In en, this message translates to:
  /// **'Importing…'**
  String get importWorking;

  /// No description provided for @importDone.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No new cards: they were all in the Wallet already.} =1{One card imported.} other{{n} cards imported.}}'**
  String importDone(int n);

  /// No description provided for @importSkipped.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{One was already in the Wallet.} other{{n} were already in the Wallet.}}'**
  String importSkipped(int n);

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Some cards couldn\'t be saved. Try again.'**
  String get importFailed;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// No description provided for @tabletPickItem.
  ///
  /// In en, this message translates to:
  /// **'Pick a card or document to see it here.'**
  String get tabletPickItem;
}

class _AppL10nDelegate extends LocalizationsDelegate<AppL10n> {
  const _AppL10nDelegate();

  @override
  Future<AppL10n> load(Locale locale) {
    return SynchronousFuture<AppL10n>(lookupAppL10n(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'he'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppL10nDelegate old) => false;
}

AppL10n lookupAppL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppL10nEn();
    case 'he':
      return AppL10nHe();
  }

  throw FlutterError(
    'AppL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
