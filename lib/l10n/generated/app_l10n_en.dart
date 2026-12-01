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
}
