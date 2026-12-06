// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_l10n.dart';

// ignore_for_file: type=lint

/// The translations for Hebrew (`he`).
class AppL10nHe extends AppL10n {
  AppL10nHe([String locale = 'he']) : super(locale);

  @override
  String get appTitle => 'ZT Wallet';

  @override
  String get settings => 'הגדרות';

  @override
  String get add => 'הוספה';

  @override
  String get cancel => 'ביטול';

  @override
  String get save => 'שמירה';

  @override
  String get copied => 'הועתק. הוא יימחק מהלוח בקרוב.';

  @override
  String get copy => 'העתקה';

  @override
  String get call => 'חיוג';

  @override
  String get edit => 'עריכה';

  @override
  String get pin => 'הצמדה למעלה';

  @override
  String get unpin => 'ביטול ההצמדה';

  @override
  String get note => 'הערה';

  @override
  String get field => 'שדה';

  @override
  String get reveal => 'הצגה';

  @override
  String get hide => 'הסתרה';

  @override
  String get clear => 'ניקוי';

  @override
  String get revealTitle => 'הצגת פרט מוסתר';

  @override
  String get revealMessage =>
      'כדי לראות או להעתיק מספרי כרטיסים ומסמכים צריך לאשר את הזהות.';

  @override
  String get couldNotOpen =>
      'לא הצלחנו לפתוח את הארנק. כדאי לנסות שוב בעוד רגע.';

  @override
  String get couldNotSave => 'השמירה נכשלה. כדאי לנסות שוב.';

  @override
  String get searchHint => 'חיפוש בארנק';

  @override
  String get clearSearch => 'ניקוי החיפוש';

  @override
  String get allItems => 'הכול';

  @override
  String get nothingFound => 'לא נמצא דבר. מספרים מוסתרים לא נכללים בחיפוש.';

  @override
  String get emptyTitle => 'הארנק ריק';

  @override
  String get emptyBody =>
      'אפשר להוסיף כרטיסי אשראי, תעודות, ביטוחים, כרטיסי מועדון וכרטיסים לאירועים. הכול מוצפן בטלפון הזה לפני הסנכרון, כך שרק לך יש גישה.';

  @override
  String get addWhat => 'מה להוסיף?';

  @override
  String get typePayment => 'כרטיס אשראי';

  @override
  String get typePaymentHint => 'כרטיס אשראי, דביט או נטען';

  @override
  String get typeIdentity => 'תעודה או דרכון';

  @override
  String get typeIdentityHint => 'תעודת זהות, דרכון, רישיון נהיגה';

  @override
  String get typeInsurance => 'ביטוח';

  @override
  String get typeInsuranceHint => 'פוליסת בריאות, נסיעות, רכב או דירה';

  @override
  String get typeLoyalty => 'כרטיס מועדון';

  @override
  String get typeLoyaltyHint => 'מועדון לקוחות, חוג או ספרייה';

  @override
  String get typePass => 'כרטיס או שובר';

  @override
  String get typePassHint => 'כרטיס עלייה למטוס, כרטיס לאירוע, שובר';

  @override
  String get typeCustom => 'אחר';

  @override
  String get typeCustomHint => 'כל דבר אחר, עם שדות משלך';

  @override
  String get sectionPayment => 'כרטיסי אשראי';

  @override
  String get sectionIdentity => 'תעודות ודרכונים';

  @override
  String get sectionInsurance => 'ביטוחים';

  @override
  String get sectionLoyalty => 'כרטיסי מועדון';

  @override
  String get sectionPass => 'כרטיסים ושוברים';

  @override
  String get sectionCustom => 'אחר';

  @override
  String get fieldCardholder => 'השם על הכרטיס';

  @override
  String get fieldCardNumber => 'מספר הכרטיס';

  @override
  String get fieldCardExpiry => 'תוקף (MM/YY)';

  @override
  String get fieldIssuer => 'בנק או מנפיק';

  @override
  String get fieldBillingAddress => 'כתובת לחיוב';

  @override
  String get fieldDocumentKind => 'סוג המסמך';

  @override
  String get fieldDocumentNumber => 'מספר המסמך';

  @override
  String get fieldFullName => 'שם מלא';

  @override
  String get fieldBirthDate => 'תאריך לידה';

  @override
  String get fieldIssueDate => 'תאריך הנפקה';

  @override
  String get fieldExpiryDate => 'תוקף עד';

  @override
  String get fieldCountry => 'מדינה';

  @override
  String get fieldInsurer => 'חברת הביטוח';

  @override
  String get fieldPolicyNumber => 'מספר הפוליסה';

  @override
  String get fieldInsured => 'מי מבוטח';

  @override
  String get fieldValidFrom => 'בתוקף מ-';

  @override
  String get fieldClaimsPhone => 'טלפון לתביעות';

  @override
  String get fieldShop => 'חנות או מועדון';

  @override
  String get fieldMemberNumber => 'מספר חבר';

  @override
  String get fieldMemberName => 'שם החבר';

  @override
  String get fieldPassKind => 'סוג';

  @override
  String get fieldWhen => 'מתי';

  @override
  String get fieldPlace => 'איפה';

  @override
  String get fieldReference => 'מספר הזמנה';

  @override
  String get fieldSeat => 'מושב';

  @override
  String get kindIdCard => 'תעודת זהות';

  @override
  String get kindPassport => 'דרכון';

  @override
  String get kindDrivingLicence => 'רישיון נהיגה';

  @override
  String get kindResidencePermit => 'רישיון ישיבה';

  @override
  String get kindBoardingPass => 'כרטיס עלייה למטוס';

  @override
  String get kindTicket => 'כרטיס';

  @override
  String get kindVoucher => 'שובר';

  @override
  String get kindOther => 'אחר';

  @override
  String get expired => 'פג תוקף';

  @override
  String expiresInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'פג בעוד $days ימים',
      two: 'פג בעוד יומיים',
      one: 'פג מחר',
      zero: 'פג היום',
    );
    return '$_temp0';
  }

  @override
  String get moveToFolder => 'העברה לתיקייה';

  @override
  String get noFolder => 'בלי תיקייה';

  @override
  String get noFoldersYet =>
      'אין עדיין תיקיות. אפשר ליצור אותן בהגדרות, תיקיות.';

  @override
  String trashQuestion(String name) {
    return 'להעביר את $name לאשפה?';
  }

  @override
  String get trashBody =>
      'הוא יישאר באשפה 30 יום, בכל המכשירים שלך, ואז יימחק לצמיתות.';

  @override
  String get moveToTrash => 'העברה לאשפה';

  @override
  String get movedToTrash => 'הועבר לאשפה';

  @override
  String get gone => 'הפריט הזה נמחק.';

  @override
  String get noDetails => 'אין עדיין פרטים. אפשר להוסיף אותם בעריכה.';

  @override
  String get securityCode => 'קוד אבטחה (CVV)';

  @override
  String get securityCodeNotHere =>
      'לא בטלפון הזה. קודי אבטחה אף פעם לא מסונכרנים; אפשר להוסיף אותו כאן אם רוצים אותו גם בטלפון הזה.';

  @override
  String get securityCodeOnlyHere =>
      'לא חובה. נשמר רק בטלפון הזה: לא מסונכרן, לא מגובה ולא מיוצא.';

  @override
  String get securityCodeSavedHere =>
      'שמור בטלפון הזה. אפשר להקליד קוד חדש כדי להחליף.';

  @override
  String get forgetSecurityCode => 'מחיקת הקוד מהטלפון הזה';

  @override
  String get title => 'שם';

  @override
  String get titleHint => 'לא חובה, למשל \"כרטיס לחו\"ל\"';

  @override
  String addType(String type) {
    return 'הוספת $type';
  }

  @override
  String editType(String type) {
    return 'עריכת $type';
  }

  @override
  String get addField => 'הוספת שדה';

  @override
  String get fieldName => 'שם השדה';

  @override
  String get fieldValue => 'ערך';

  @override
  String get hideValue => 'הסתרת הערך';

  @override
  String get removeField => 'הסרת השדה';

  @override
  String get folder => 'תיקייה';

  @override
  String get pickDate => 'בחירת תאריך';

  @override
  String get cardExpiryHint => 'MM/YY';

  @override
  String get cardExpiryInvalid => 'צריך חודש ושנה, למשל 08/27';

  @override
  String get cardNumberLooksWrong =>
      'המספר לא נראה תקין. כדאי לבדוק מול הכרטיס.';

  @override
  String get clearClipboard => 'ניקוי פרטים שהועתקו';

  @override
  String get never => 'אף פעם';

  @override
  String afterSeconds(int n) {
    return 'אחרי $n שניות';
  }

  @override
  String get folders => 'תיקיות';

  @override
  String get foldersHint => 'קיבוץ כרטיסים ומסמכים, למשל משפחה או עבודה';

  @override
  String foldersCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n תיקיות',
      one: 'תיקייה אחת',
    );
    return '$_temp0';
  }

  @override
  String get foldersEmpty =>
      'אין עדיין תיקיות. תיקייה מקבצת כרטיסים ומסמכים, למשל משפחה או טיולים.';

  @override
  String folderItems(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n פריטים',
      one: 'פריט אחד',
      zero: 'ריקה',
    );
    return '$_temp0';
  }

  @override
  String get newFolder => 'תיקייה חדשה';

  @override
  String get renameFolder => 'שינוי שם התיקייה';

  @override
  String get folderName => 'שם התיקייה';

  @override
  String get folderNameTaken => 'כבר יש תיקייה בשם הזה';

  @override
  String get deleteFolder => 'מחיקת התיקייה';

  @override
  String deleteFolderTitle(String name) {
    return 'למחוק את $name?';
  }

  @override
  String get deleteFolderBody => 'מה שבתוכה יישאר בארנק, מחוץ לתיקיות.';

  @override
  String get trash => 'אשפה';

  @override
  String get trashEmpty => 'האשפה ריקה';

  @override
  String trashCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n פריטים',
      one: 'פריט אחד',
    );
    return '$_temp0';
  }

  @override
  String get trashHint => 'פריטים נשארים כאן 30 יום, ואז נמחקים לצמיתות.';

  @override
  String daysLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'יימחק בעוד $n ימים',
      two: 'יימחק בעוד יומיים',
      one: 'יימחק בעוד יום',
      zero: 'יימחק היום',
    );
    return '$_temp0';
  }

  @override
  String get restore => 'שחזור';

  @override
  String get deleteForever => 'מחיקה לצמיתות';

  @override
  String deleteForeverTitle(String name) {
    return 'למחוק את $name לצמיתות?';
  }

  @override
  String get deleteForeverBody =>
      'הוא יימחק בכל המכשירים שלך, ואיתו קוד האבטחה שבטלפון הזה.';

  @override
  String get scans => 'סריקות';

  @override
  String get addScan => 'הוספת סריקה';

  @override
  String get addAnotherScan => 'הוספת סריקה נוספת';

  @override
  String get scanReading => 'קורא את הסריקה…';

  @override
  String get scanFront => 'חזית';

  @override
  String get scanBack => 'גב';

  @override
  String scanPage(int number) {
    return 'עמוד $number';
  }

  @override
  String get scanTakePhoto => 'צילום';

  @override
  String get scanChoosePhoto => 'בחירת תמונה';

  @override
  String get scanChooseFile => 'בחירת קובץ';

  @override
  String get scanChooseFileHint => 'PDF או תמונה';

  @override
  String get scanNotPicture => 'הקובץ הזה אינו תמונה או PDF.';

  @override
  String get scanTooLarge => 'הקובץ גדול מדי. סריקה יכולה להיות עד 20 MB.';

  @override
  String get scanCouldNotKeep => 'לא ניתן היה לשמור את הסריקה. נסו שוב.';

  @override
  String get scanCouldNotOpen =>
      'לא ניתן היה לפתוח את הסריקה. ייתכן שהיא עדיין בדרך מהטלפון האחר שלך.';

  @override
  String get scanRemove => 'הסרת הסריקה';

  @override
  String get scanSaveCopy => 'שמירת עותק';

  @override
  String get scanSaved => 'נשמר.';

  @override
  String get cropTitle => 'חיתוך';

  @override
  String get cropHint =>
      'הזיזו והגדילו את התמונה כך שהכרטיס או העמוד ימלאו את המסגרת.';

  @override
  String get cropCard => 'כרטיס';

  @override
  String get cropPage => 'עמוד';

  @override
  String get cropWhole => 'הכול';

  @override
  String get rotate => 'סיבוב';

  @override
  String get done => 'סיום';

  @override
  String get foundTitle => 'נמצא בסריקה';

  @override
  String get foundBody =>
      'סמנו מה למלא ובדקו כל ערך: קריאה של תמונה עלולה לטעות באות.';

  @override
  String get foundSkip => 'דילוג';

  @override
  String get foundFill => 'מילוי';

  @override
  String get addCode => 'הוספת ברקוד או קוד QR';

  @override
  String get changeCode => 'שינוי';

  @override
  String get removeCode => 'הסרה';

  @override
  String get scanCode => 'סריקה במצלמה';

  @override
  String get scanCodeHint => 'כוונו את המצלמה אל הברקוד או קוד ה-QR.';

  @override
  String get cameraRefused =>
      'אין הרשאה למצלמה. אפשרו אותה בהגדרות הטלפון כדי לסרוק.';

  @override
  String get typeCode => 'הקלדה';

  @override
  String get codeValue => 'מספר או טקסט';

  @override
  String get codeFormat => 'סוג הקוד';

  @override
  String codeInvalid(String format) {
    return 'זה לא יכול להיות קוד $format. בדקו את המספר או בחרו סוג אחר.';
  }

  @override
  String get codeFromPicture => 'קריאה מתמונה';

  @override
  String get codeFromPictureHint => 'צילום מסך או תמונה של קוד QR';

  @override
  String get codeNotFound => 'לא נמצא קוד QR בתמונה.';

  @override
  String get codeCannotDraw => 'אי אפשר לצייר את הקוד הזה. בדקו את הערך שלו.';

  @override
  String get codeTapToShow => 'הקישו כדי להציג במסך מלא לסורק';

  @override
  String get remindBeforeExpiry => 'תזכורת לפני שפג התוקף';

  @override
  String get remindBeforeExpiryHint => 'כמה ימים לפני, נקבע בהגדרות';

  @override
  String get pickDateTime => 'בחירת יום ושעה';

  @override
  String get importPass => 'ייבוא כרטיס (.pkpass)';

  @override
  String get importPassHint =>
      'כרטיס עלייה למטוס, כרטיס כניסה או כרטיס מועדון בקובץ';

  @override
  String get passNotReadable => 'הקובץ הזה אינו כרטיס שאפשר לקרוא.';

  @override
  String reminderNamed(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'יפוג בעוד $days ימים, ב-$date.',
      one: 'יפוג מחר, $date.',
    );
    return '$_temp0';
  }

  @override
  String reminderHidden(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'משהו בארנק שלך יפוג בעוד $days ימים.',
      one: 'משהו בארנק שלך יפוג מחר.',
    );
    return '$_temp0';
  }

  @override
  String get remindersChannel => 'תזכורות תוקף';

  @override
  String get settingReminders => 'תזכורות תוקף';

  @override
  String get settingRemindersOff => 'כבוי';

  @override
  String reminderDaysSummary(String days) {
    return '$days ימים לפני';
  }

  @override
  String get reminderDaysTitle => 'להזכיר לי';

  @override
  String reminderDaysChoice(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days ימים לפני',
      one: 'יום אחד לפני',
    );
    return '$_temp0';
  }

  @override
  String get settingReminderNames => 'הצגת שמות בתזכורות';

  @override
  String get settingReminderNamesHint =>
      'כבוי: \"משהו בארנק שלך יפוג בעוד 30 ימים\", כך שמסך הנעילה לא מגלה מה יש לך.';

  @override
  String get settingWidget => 'הצגת פרטים במסך הבית';

  @override
  String get settingWidgetHint =>
      'כבוי: הווידג\'ט מציג מנעול. מופעל: השם והברקוד של כרטיס המועדון שבחרת נשמרים בטלפון הזה ללא הצפנה, בשביל מסך הבית.';

  @override
  String get addToCalendar => 'הוספה ליומן';

  @override
  String calendarExpires(String name) {
    return '$name: פג תוקף';
  }

  @override
  String get noCalendarApp => 'אף אפליקציית יומן בטלפון לא קיבלה את האירוע.';

  @override
  String get widgetShow => 'הצגה במסך הבית';

  @override
  String get widgetRemove => 'הסרה ממסך הבית';

  @override
  String get widgetConfirmTitle => 'להציג את הכרטיס במסך הבית?';

  @override
  String get widgetConfirmBody =>
      'השם והברקוד שלו נשמרים בטלפון הזה ללא הצפנה, כדי שמסך הבית יוכל להציג אותם גם כשהארנק נעול. אחר כך הוסיפו את הווידג\'ט \"כרטיס מועדון\" מרשימת הווידג\'טים של מסך הבית.';

  @override
  String get widgetShown => 'הכרטיס מוצג עכשיו בווידג\'ט במסך הבית.';

  @override
  String get familyShare => 'הצגה במעגל משפחתי';

  @override
  String get familyPickTitle => 'הצגה במעגל משפחתי';

  @override
  String get familyPickBody =>
      'כל מי שבמעגל יוכל לראות את פרטי הפריט, כולל המספרים, ב-ZT Wallet וב-ZT Family שלו. הסריקות וקוד האבטחה של כרטיס נשארים אצלך.';

  @override
  String get familyNotShown => 'לא מוצג';

  @override
  String get familyCircleUnnamed => 'מעגל משפחתי';

  @override
  String familyShownIn(String circle) {
    return 'מוצג ב$circle';
  }

  @override
  String get familyShownHint =>
      'האחרים שם רואים את הפרטים, לא את הסריקות או קוד האבטחה';

  @override
  String familyThroughFolder(String folder) {
    return 'דרך התיקייה $folder';
  }

  @override
  String familyFolderNote(String folder, String circle) {
    return 'כל מה שבתיקייה $folder מוצג ב$circle.';
  }

  @override
  String get familyFolderShare => 'הצגת התיקייה במעגל משפחתי';

  @override
  String get familyFolderBody =>
      'כל מי שבמעגל יוכל לראות את פרטי כל פריט בתיקייה, כולל המספרים, עכשיו וגם כשיתווספו עוד. הסריקות וקודי האבטחה נשארים אצלך.';

  @override
  String get familyNoCircles =>
      'קודם צריך להצטרף למעגל משפחתי ב-ZT Family. אחר כך אפשר להציג בו כרטיסים ומסמכים.';

  @override
  String get familySection => 'מהמשפחה';

  @override
  String familyFrom(String name) {
    return 'מאת $name';
  }

  @override
  String get familySomeone => 'מישהו מהמשפחה';

  @override
  String familySharedBy(String name, String circle) {
    return 'שותף על ידי $name ב$circle';
  }

  @override
  String familyReadOnly(String name) {
    return 'רק $name יכול/ה לשנות אותו.';
  }

  @override
  String get familySharedIcon => 'מוצג במעגל משפחתי';

  @override
  String get ok => 'אישור';

  @override
  String get pickTitle => 'הוספה ב-ZT Keyboard';

  @override
  String get pickFillTitle => 'מילוי כרטיס ב-ZT Browser';

  @override
  String get pickHint =>
      'רק הפרט שנוגעים בו עובר למקלדת, ונכתב בשדה שממנו הגעת.';

  @override
  String pickCardHint(String detail) {
    return 'בחירת כרטיס. רק זה עובר למקלדת: $detail.';
  }

  @override
  String get pickFillHint =>
      'בחירת כרטיס. המספר, התוקף והשם שלו עוברים ל-ZT Browser לטופס הזה, וגם קוד האבטחה אם הוא שמור בטלפון הזה.';

  @override
  String get pickNoCards => 'עדיין אין כרטיסי תשלום בארנק.';

  @override
  String get pickNothing => 'עדיין אין כלום בארנק.';

  @override
  String get pickMissing => 'הפרט הזה לא שמור בכרטיס הזה.';

  @override
  String get pickNoDetails => 'אין בפריט הזה מה להוסיף.';

  @override
  String get settingImport => 'ייבוא כרטיסים';

  @override
  String get settingImportHint => 'מ־Proton Pass, ‏Bitwarden או Catima';

  @override
  String get importPasswordTitle => 'הסיסמה של קובץ הייצוא';

  @override
  String get importPasswordBody => 'Catima ביקשה את הסיסמה הזו בזמן הייצוא.';

  @override
  String get importPasswordField => 'סיסמה';

  @override
  String get importWrongPassword =>
      'הסיסמה הזו לא פותחת את הקובץ. אפשר לנסות שוב.';

  @override
  String get importUnknown =>
      'הארנק לא יכול לקרוא את הקובץ הזה. יש להשתמש בייצוא JSON לא מוצפן מ־Proton Pass או מ־Bitwarden, או בייצוא של Catima.';

  @override
  String get importEncrypted =>
      'קובץ הייצוא מוצפן. יש לייצא שוב בלי הצפנה (ב־Proton Pass: ‏JSON בלי סיסמת PGP; ב־Bitwarden: ‏.json בלי הגנת סיסמה), לייבא, ואז למחוק אותו.';

  @override
  String get importNothing => 'אין בקובץ הזה כרטיסי תשלום או כרטיסי מועדון.';

  @override
  String importTitle(String source) {
    return 'לייבא מ־$source?';
  }

  @override
  String importPayment(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n כרטיסי תשלום',
      one: 'כרטיס תשלום אחד',
    );
    return '$_temp0';
  }

  @override
  String importLoyalty(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n כרטיסי מועדון',
      one: 'כרטיס מועדון אחד',
    );
    return '$_temp0';
  }

  @override
  String get importCodesNote =>
      'קודי האבטחה (CVV) נשמרים בטלפון הזה בלבד. הם אף פעם לא מסונכרנים ולא נכללים בגיבוי.';

  @override
  String importLeftOut(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n רשומות אחרות (כניסות, פתקים, זהויות) לא נקראות.',
      one: 'רשומה אחת אחרת (כניסה, פתק או זהות) לא נקראת.',
    );
    return '$_temp0';
  }

  @override
  String get importDeleteFile =>
      'קובץ הייצוא לא מוצפן: כדאי למחוק אותו אחרי שהכרטיסים נכנסו.';

  @override
  String get importAction => 'ייבוא';

  @override
  String get importWorking => 'מייבא…';

  @override
  String importDone(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n כרטיסים יובאו.',
      one: 'כרטיס אחד יובא.',
      zero: 'אין כרטיסים חדשים: כולם כבר היו בארנק.',
    );
    return '$_temp0';
  }

  @override
  String importSkipped(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n כבר היו בארנק.',
      one: 'אחד כבר היה בארנק.',
    );
    return '$_temp0';
  }

  @override
  String get importFailed => 'חלק מהכרטיסים לא נשמרו. אפשר לנסות שוב.';

  @override
  String get balance => 'יתרה';

  @override
  String get tabletPickItem => 'אפשר לבחור כרטיס או מסמך כדי לראות אותו כאן.';
}
