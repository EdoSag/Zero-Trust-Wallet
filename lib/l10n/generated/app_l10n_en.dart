// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppL10nEn extends AppL10n {
  AppL10nEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'ZT Wallet';

  @override
  String get settings => 'Settings';

  @override
  String get add => 'Add';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get copied => 'Copied. It will be cleared from the clipboard soon.';

  @override
  String get copy => 'Copy';

  @override
  String get call => 'Call';

  @override
  String get edit => 'Edit';

  @override
  String get pin => 'Pin to the top';

  @override
  String get unpin => 'Unpin';

  @override
  String get note => 'Note';

  @override
  String get field => 'Field';

  @override
  String get reveal => 'Show';

  @override
  String get hide => 'Hide';

  @override
  String get clear => 'Clear';

  @override
  String get revealTitle => 'Show a hidden detail';

  @override
  String get revealMessage =>
      'Confirm it\'s you to see or copy card and document numbers.';

  @override
  String get couldNotOpen =>
      'Your wallet couldn\'t be opened. Try again in a moment.';

  @override
  String get couldNotSave => 'Couldn\'t save. Try again.';

  @override
  String get searchHint => 'Search your wallet';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get allItems => 'All';

  @override
  String get nothingFound =>
      'Nothing matches. Hidden numbers aren\'t searched.';

  @override
  String get emptyTitle => 'Your wallet is empty';

  @override
  String get emptyBody =>
      'Add your cards, ID, insurance, membership cards and tickets. Everything is encrypted on this phone before it syncs, so only you can read it.';

  @override
  String get addWhat => 'What would you like to add?';

  @override
  String get typePayment => 'Payment card';

  @override
  String get typePaymentHint => 'Credit, debit or prepaid card';

  @override
  String get typeIdentity => 'ID or passport';

  @override
  String get typeIdentityHint => 'ID card, passport, driving licence';

  @override
  String get typeInsurance => 'Insurance';

  @override
  String get typeInsuranceHint => 'Health, travel, car or home policy';

  @override
  String get typeLoyalty => 'Membership card';

  @override
  String get typeLoyaltyHint => 'Loyalty, club or library card';

  @override
  String get typePass => 'Ticket or pass';

  @override
  String get typePassHint => 'Boarding pass, event ticket, voucher';

  @override
  String get typeCustom => 'Other';

  @override
  String get typeCustomHint => 'Anything else, with your own fields';

  @override
  String get sectionPayment => 'Payment cards';

  @override
  String get sectionIdentity => 'IDs and passports';

  @override
  String get sectionInsurance => 'Insurance';

  @override
  String get sectionLoyalty => 'Membership cards';

  @override
  String get sectionPass => 'Tickets and passes';

  @override
  String get sectionCustom => 'Other';

  @override
  String get fieldCardholder => 'Name on card';

  @override
  String get fieldCardNumber => 'Card number';

  @override
  String get fieldCardExpiry => 'Expiry (MM/YY)';

  @override
  String get fieldIssuer => 'Bank or issuer';

  @override
  String get fieldBillingAddress => 'Billing address';

  @override
  String get fieldDocumentKind => 'Document';

  @override
  String get fieldDocumentNumber => 'Document number';

  @override
  String get fieldFullName => 'Full name';

  @override
  String get fieldBirthDate => 'Date of birth';

  @override
  String get fieldIssueDate => 'Issued on';

  @override
  String get fieldExpiryDate => 'Expires on';

  @override
  String get fieldCountry => 'Country';

  @override
  String get fieldInsurer => 'Insurer';

  @override
  String get fieldPolicyNumber => 'Policy number';

  @override
  String get fieldInsured => 'Who is covered';

  @override
  String get fieldValidFrom => 'Valid from';

  @override
  String get fieldClaimsPhone => 'Claims phone';

  @override
  String get fieldShop => 'Shop or club';

  @override
  String get fieldMemberNumber => 'Member number';

  @override
  String get fieldMemberName => 'Member name';

  @override
  String get fieldPassKind => 'Kind';

  @override
  String get fieldWhen => 'When';

  @override
  String get fieldPlace => 'Where';

  @override
  String get fieldReference => 'Booking reference';

  @override
  String get fieldSeat => 'Seat';

  @override
  String get kindIdCard => 'ID card';

  @override
  String get kindPassport => 'Passport';

  @override
  String get kindDrivingLicence => 'Driving licence';

  @override
  String get kindResidencePermit => 'Residence permit';

  @override
  String get kindBoardingPass => 'Boarding pass';

  @override
  String get kindTicket => 'Ticket';

  @override
  String get kindVoucher => 'Voucher';

  @override
  String get kindOther => 'Other';

  @override
  String get expired => 'Expired';

  @override
  String expiresInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Expires in $days days',
      one: 'Expires tomorrow',
      zero: 'Expires today',
    );
    return '$_temp0';
  }

  @override
  String get moveToFolder => 'Move to folder';

  @override
  String get noFolder => 'No folder';

  @override
  String get noFoldersYet => 'No folders yet. Make them in Settings, Folders.';

  @override
  String trashQuestion(String name) {
    return 'Move $name to the trash?';
  }

  @override
  String get trashBody =>
      'It stays in the trash for 30 days, on all your devices, then it is deleted for good.';

  @override
  String get moveToTrash => 'Move to trash';

  @override
  String get movedToTrash => 'Moved to the trash';

  @override
  String get gone => 'This item was deleted.';

  @override
  String get noDetails => 'No details yet. Tap Edit to add them.';

  @override
  String get securityCode => 'Security code (CVV)';

  @override
  String get securityCodeNotHere =>
      'Not on this phone. Security codes are never synced; add it here if you want it on this phone too.';

  @override
  String get securityCodeOnlyHere =>
      'Optional. Kept on this phone only: never synced, backed up or exported.';

  @override
  String get securityCodeSavedHere =>
      'Saved on this phone. Type a new one to change it.';

  @override
  String get forgetSecurityCode => 'Remove the code from this phone';

  @override
  String get title => 'Name';

  @override
  String get titleHint => 'Optional, like \"Travel card\"';

  @override
  String addType(String type) {
    return 'Add $type';
  }

  @override
  String editType(String type) {
    return 'Edit $type';
  }

  @override
  String get addField => 'Add a field';

  @override
  String get fieldName => 'Field name';

  @override
  String get fieldValue => 'Value';

  @override
  String get hideValue => 'Hide this value';

  @override
  String get removeField => 'Remove field';

  @override
  String get folder => 'Folder';

  @override
  String get pickDate => 'Pick a date';

  @override
  String get cardExpiryHint => 'MM/YY';

  @override
  String get cardExpiryInvalid => 'Use month and year, like 08/27';

  @override
  String get cardNumberLooksWrong =>
      'This number doesn\'t look right. Check it against the card.';

  @override
  String get clearClipboard => 'Clear copied details';

  @override
  String get never => 'Never';

  @override
  String afterSeconds(int n) {
    return 'After $n seconds';
  }

  @override
  String get folders => 'Folders';

  @override
  String get foldersHint => 'Group cards and documents, like Family or Work';

  @override
  String foldersCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n folders',
      one: 'One folder',
    );
    return '$_temp0';
  }

  @override
  String get foldersEmpty =>
      'No folders yet. A folder groups cards and documents, like Family or Travel.';

  @override
  String folderItems(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n items',
      one: 'One item',
      zero: 'Empty',
    );
    return '$_temp0';
  }

  @override
  String get newFolder => 'New folder';

  @override
  String get renameFolder => 'Rename folder';

  @override
  String get folderName => 'Folder name';

  @override
  String get folderNameTaken => 'There is already a folder with this name';

  @override
  String get deleteFolder => 'Delete folder';

  @override
  String deleteFolderTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get deleteFolderBody =>
      'What is in it stays in your wallet, outside any folder.';

  @override
  String get trash => 'Trash';

  @override
  String get trashEmpty => 'The trash is empty';

  @override
  String trashCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n items',
      one: 'One item',
    );
    return '$_temp0';
  }

  @override
  String get trashHint =>
      'Items stay here for 30 days, then they are deleted for good.';

  @override
  String daysLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Deleted in $n days',
      one: 'Deleted in a day',
      zero: 'Deleted today',
    );
    return '$_temp0';
  }

  @override
  String get restore => 'Put back';

  @override
  String get deleteForever => 'Delete for good';

  @override
  String deleteForeverTitle(String name) {
    return 'Delete $name for good?';
  }

  @override
  String get deleteForeverBody =>
      'It will be deleted on all your devices, and its security code on this phone with it.';

  @override
  String get scans => 'Scans';

  @override
  String get addScan => 'Add a scan';

  @override
  String get addAnotherScan => 'Add another scan';

  @override
  String get scanReading => 'Reading the scan…';

  @override
  String get scanFront => 'Front';

  @override
  String get scanBack => 'Back';

  @override
  String scanPage(int number) {
    return 'Page $number';
  }

  @override
  String get scanTakePhoto => 'Take a photo';

  @override
  String get scanChoosePhoto => 'Choose a photo';

  @override
  String get scanChooseFile => 'Choose a file';

  @override
  String get scanChooseFileHint => 'A PDF or a picture';

  @override
  String get scanNotPicture => 'That file isn\'t a picture or a PDF.';

  @override
  String get scanTooLarge => 'That file is too big. A scan can be up to 20 MB.';

  @override
  String get scanCouldNotKeep => 'The scan couldn\'t be kept. Try again.';

  @override
  String get scanCouldNotOpen =>
      'This scan couldn\'t be opened. It may still be on its way from your other phone.';

  @override
  String get scanRemove => 'Remove scan';

  @override
  String get scanSaveCopy => 'Save a copy';

  @override
  String get scanSaved => 'Saved.';

  @override
  String get cropTitle => 'Crop';

  @override
  String get cropHint =>
      'Move and zoom the photo so the card or page fills the frame.';

  @override
  String get cropCard => 'Card';

  @override
  String get cropPage => 'Page';

  @override
  String get cropWhole => 'Whole';

  @override
  String get rotate => 'Rotate';

  @override
  String get done => 'Done';

  @override
  String get foundTitle => 'Found on the scan';

  @override
  String get foundBody =>
      'Tick what to fill in, and check each value: reading a photo can get a letter wrong.';

  @override
  String get foundSkip => 'Skip';

  @override
  String get foundFill => 'Fill in';

  @override
  String get addCode => 'Add a barcode or QR code';

  @override
  String get changeCode => 'Change';

  @override
  String get removeCode => 'Remove';

  @override
  String get scanCode => 'Scan with the camera';

  @override
  String get scanCodeHint => 'Point the camera at the barcode or QR code.';

  @override
  String get cameraRefused =>
      'The camera isn\'t allowed. Allow it in the phone\'s settings to scan.';

  @override
  String get typeCode => 'Type it in';

  @override
  String get codeValue => 'Number or text';

  @override
  String get codeFormat => 'Kind of code';

  @override
  String codeInvalid(String format) {
    return 'This can\'t be a $format code. Check the number or pick another kind.';
  }

  @override
  String get codeFromPicture => 'Read from a picture';

  @override
  String get codeFromPictureHint => 'A screenshot or photo of a QR code';

  @override
  String get codeNotFound => 'No QR code was found in that picture.';

  @override
  String get codeCannotDraw => 'This code can\'t be drawn. Check its value.';

  @override
  String get codeTapToShow => 'Tap to show it full screen for the scanner';

  @override
  String get remindBeforeExpiry => 'Remind me before it expires';

  @override
  String get remindBeforeExpiryHint =>
      'How many days before is set in Settings';

  @override
  String get pickDateTime => 'Pick a day and time';

  @override
  String get importPass => 'Import a pass (.pkpass)';

  @override
  String get importPassHint => 'A boarding pass, ticket or store card file';

  @override
  String get passNotReadable => 'That file isn\'t a pass that can be read.';

  @override
  String reminderNamed(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Expires in $days days, on $date.',
      one: 'Expires tomorrow, $date.',
    );
    return '$_temp0';
  }

  @override
  String reminderHidden(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Something in your wallet expires in $days days.',
      one: 'Something in your wallet expires tomorrow.',
    );
    return '$_temp0';
  }

  @override
  String get remindersChannel => 'Expiry reminders';

  @override
  String get settingReminders => 'Expiry reminders';

  @override
  String get settingRemindersOff => 'Off';

  @override
  String reminderDaysSummary(String days) {
    return '$days days before';
  }

  @override
  String get reminderDaysTitle => 'Remind me';

  @override
  String reminderDaysChoice(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days before',
      one: '1 day before',
    );
    return '$_temp0';
  }

  @override
  String get settingReminderNames => 'Show names in reminders';

  @override
  String get settingReminderNamesHint =>
      'Off: \"Something in your wallet expires in 30 days\", so the lock screen doesn\'t say what you carry.';

  @override
  String get settingWidget => 'Show details on the home screen';

  @override
  String get settingWidgetHint =>
      'Off: the widget shows a lock. On: the name and barcode of the membership card you pick are stored unencrypted on this phone for the home screen.';

  @override
  String get addToCalendar => 'Add to calendar';

  @override
  String calendarExpires(String name) {
    return '$name expires';
  }

  @override
  String get noCalendarApp => 'No calendar app on this phone took the event.';

  @override
  String get widgetShow => 'Show on the home screen';

  @override
  String get widgetRemove => 'Remove from the home screen';

  @override
  String get widgetConfirmTitle => 'Show this card on the home screen?';

  @override
  String get widgetConfirmBody =>
      'Its name and barcode are stored unencrypted on this phone, so the home screen can show them while the wallet is locked. Then add the \"Membership card\" widget from your home screen\'s widget list.';

  @override
  String get widgetShown => 'It\'s on the home screen widget now.';

  @override
  String get familyShare => 'Show in a family circle';

  @override
  String get familyPickTitle => 'Show in a family circle';

  @override
  String get familyPickBody =>
      'Everyone in the circle can see this item\'s details, including numbers, in their own ZT Wallet and in ZT Family. Scans and a card\'s security code stay with you.';

  @override
  String get familyNotShown => 'Not shown';

  @override
  String get familyCircleUnnamed => 'Family circle';

  @override
  String familyShownIn(String circle) {
    return 'Shown in $circle';
  }

  @override
  String get familyShownHint =>
      'Others there see the details, not the scans or security code';

  @override
  String familyThroughFolder(String folder) {
    return 'Through the folder $folder';
  }

  @override
  String familyFolderNote(String folder, String circle) {
    return 'Everything in the folder $folder is shown in $circle.';
  }

  @override
  String get familyFolderShare => 'Show the folder in a family circle';

  @override
  String get familyFolderBody =>
      'Everyone in the circle can see the details of every item in this folder, including numbers, now and as you add more. Scans and security codes stay with you.';

  @override
  String get familyNoCircles =>
      'Join a family circle in ZT Family first. Then you can show cards and documents there.';

  @override
  String get familySection => 'From your family';

  @override
  String familyFrom(String name) {
    return 'From $name';
  }

  @override
  String get familySomeone => 'someone in the family';

  @override
  String familySharedBy(String name, String circle) {
    return 'Shared by $name in $circle';
  }

  @override
  String familyReadOnly(String name) {
    return 'Only $name can change it.';
  }

  @override
  String get familySharedIcon => 'Shown in a family circle';

  @override
  String get ok => 'OK';

  @override
  String get pickTitle => 'Insert into ZT Keyboard';

  @override
  String get pickFillTitle => 'Fill a card in ZT Browser';

  @override
  String get pickHint =>
      'Only the detail you tap goes to the keyboard, typed in the field you came from.';

  @override
  String pickCardHint(String detail) {
    return 'Pick a card. Only this goes to the keyboard: $detail.';
  }

  @override
  String get pickFillHint =>
      'Pick a card. Its number, expiry and name go to ZT Browser for this form, and the security code when it is kept on this phone.';

  @override
  String get pickNoCards => 'No payment cards in the wallet yet.';

  @override
  String get pickNothing => 'Nothing in the wallet yet.';

  @override
  String get pickMissing => 'That card doesn\'t have this detail saved.';

  @override
  String get pickNoDetails => 'Nothing to insert from this item.';

  @override
  String get settingImport => 'Import cards';

  @override
  String get settingImportHint => 'From Proton Pass, Bitwarden or Catima';

  @override
  String get importPasswordTitle => 'Password for this export';

  @override
  String get importPasswordBody =>
      'Catima asked for this password when you exported.';

  @override
  String get importPasswordField => 'Password';

  @override
  String get importWrongPassword =>
      'That password doesn\'t open this file. Try again.';

  @override
  String get importUnknown =>
      'The Wallet can\'t read this file. Use the unencrypted JSON export from Proton Pass or Bitwarden, or Catima\'s export.';

  @override
  String get importEncrypted =>
      'This export is encrypted. Export again without encryption (in Proton Pass: JSON without a PGP passphrase; in Bitwarden: .json, not password protected), import it, then delete it.';

  @override
  String get importNothing =>
      'There are no payment or loyalty cards in this file.';

  @override
  String importTitle(String source) {
    return 'Import from $source?';
  }

  @override
  String importPayment(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n payment cards',
      one: 'One payment card',
    );
    return '$_temp0';
  }

  @override
  String importLoyalty(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n loyalty cards',
      one: 'One loyalty card',
    );
    return '$_temp0';
  }

  @override
  String get importCodesNote =>
      'Security codes (CVV) are kept on this phone only. They are never synced or backed up.';

  @override
  String importLeftOut(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n other entries (logins, notes, identities) are not read.',
      one: 'One other entry (a login, note or identity) is not read.',
    );
    return '$_temp0';
  }

  @override
  String get importDeleteFile =>
      'The export file isn\'t encrypted: delete it once the cards are in.';

  @override
  String get importAction => 'Import';

  @override
  String get importWorking => 'Importing…';

  @override
  String importDone(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n cards imported.',
      one: 'One card imported.',
      zero: 'No new cards: they were all in the Wallet already.',
    );
    return '$_temp0';
  }

  @override
  String importSkipped(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n were already in the Wallet.',
      one: 'One was already in the Wallet.',
    );
    return '$_temp0';
  }

  @override
  String get importFailed => 'Some cards couldn\'t be saved. Try again.';

  @override
  String get balance => 'Balance';

  @override
  String get tabletPickItem => 'Pick a card or document to see it here.';
}
