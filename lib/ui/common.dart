import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/wallet_settings.dart';
import '../l10n/l10n.dart';
import '../model/card_number.dart';
import '../model/wallet_item.dart';
import '../platform/device_bridge.dart';
import '../platform/reveal_gate.dart';

void showSnack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 4)),
    );
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  bool destructive = false,
}) async {
  final l = context.l10n;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l.cancel),
        ),
        TextButton(
          style: destructive
              ? TextButton.styleFrom(
                  foregroundColor: Theme.of(ctx).colorScheme.error,
                )
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Copies [text] privately (hidden from the clipboard preview) and clears
/// it after the time picked in Settings.
Future<void> copyDetail(
  BuildContext context,
  WidgetRef ref,
  String text,
) async {
  final copied = context.l10n.copied;
  await ref
      .read(deviceBridgeProvider)
      .copyPrivately(
        text,
        clearAfter: ref.read(walletSettingsProvider).clipboardClearAfter,
      );
  if (context.mounted) showSnack(context, copied);
}

/// Asks for the fingerprint or password (once a minute at most) before a
/// secret is shown or copied.
Future<bool> mayReveal(BuildContext context, WidgetRef ref) =>
    ref.read(revealGateProvider.notifier).allow(context, ref);

IconData typeIcon(ItemType type) => switch (type) {
  ItemType.payment => Icons.credit_card,
  ItemType.identity => Icons.badge_outlined,
  ItemType.insurance => Icons.health_and_safety_outlined,
  ItemType.loyalty => Icons.loyalty_outlined,
  ItemType.pass => Icons.confirmation_number_outlined,
  ItemType.custom => Icons.description_outlined,
};

Color typeColour(ItemType type) => switch (type) {
  ItemType.payment => const Color(0xFFCA8A04),
  ItemType.identity => const Color(0xFF2563EB),
  ItemType.insurance => const Color(0xFF059669),
  ItemType.loyalty => const Color(0xFFDB2777),
  ItemType.pass => const Color(0xFF7C3AED),
  ItemType.custom => const Color(0xFF64748B),
};

/// The colour of a payment card's face, by network.
Color brandColour(CardBrand brand) => switch (brand) {
  CardBrand.visa => const Color(0xFF1A1F71),
  CardBrand.mastercard => const Color(0xFF2B2B2B),
  CardBrand.amex => const Color(0xFF2E77BC),
  CardBrand.isracard => const Color(0xFF0B4F8A),
  CardBrand.diners => const Color(0xFF004A97),
  _ => const Color(0xFF475569),
};

String typeName(AppL10n l, ItemType type) => switch (type) {
  ItemType.payment => l.typePayment,
  ItemType.identity => l.typeIdentity,
  ItemType.insurance => l.typeInsurance,
  ItemType.loyalty => l.typeLoyalty,
  ItemType.pass => l.typePass,
  ItemType.custom => l.typeCustom,
};

String typeHint(AppL10n l, ItemType type) => switch (type) {
  ItemType.payment => l.typePaymentHint,
  ItemType.identity => l.typeIdentityHint,
  ItemType.insurance => l.typeInsuranceHint,
  ItemType.loyalty => l.typeLoyaltyHint,
  ItemType.pass => l.typePassHint,
  ItemType.custom => l.typeCustomHint,
};

/// The section heading over a type's items in the list.
String typeSection(AppL10n l, ItemType type) => switch (type) {
  ItemType.payment => l.sectionPayment,
  ItemType.identity => l.sectionIdentity,
  ItemType.insurance => l.sectionInsurance,
  ItemType.loyalty => l.sectionLoyalty,
  ItemType.pass => l.sectionPass,
  ItemType.custom => l.sectionCustom,
};

String fieldLabel(AppL10n l, WalletField f) => switch (f) {
  WalletField.cardholder => l.fieldCardholder,
  WalletField.cardNumber => l.fieldCardNumber,
  WalletField.cardExpiry => l.fieldCardExpiry,
  WalletField.issuer => l.fieldIssuer,
  WalletField.billingAddress => l.fieldBillingAddress,
  WalletField.documentKind => l.fieldDocumentKind,
  WalletField.documentNumber => l.fieldDocumentNumber,
  WalletField.fullName => l.fieldFullName,
  WalletField.birthDate => l.fieldBirthDate,
  WalletField.issueDate => l.fieldIssueDate,
  WalletField.expiryDate => l.fieldExpiryDate,
  WalletField.country => l.fieldCountry,
  WalletField.insurer => l.fieldInsurer,
  WalletField.policyNumber => l.fieldPolicyNumber,
  WalletField.insured => l.fieldInsured,
  WalletField.validFrom => l.fieldValidFrom,
  WalletField.claimsPhone => l.fieldClaimsPhone,
  WalletField.shop => l.fieldShop,
  WalletField.memberNumber => l.fieldMemberNumber,
  WalletField.memberName => l.fieldMemberName,
  WalletField.passKind => l.fieldPassKind,
  WalletField.when => l.fieldWhen,
  WalletField.place => l.fieldPlace,
  WalletField.reference => l.fieldReference,
  WalletField.seat => l.fieldSeat,
};

String choiceLabel(AppL10n l, String value) => switch (value) {
  'id_card' => l.kindIdCard,
  'passport' => l.kindPassport,
  'driving_licence' => l.kindDrivingLicence,
  'residence_permit' => l.kindResidencePermit,
  'boarding_pass' => l.kindBoardingPass,
  'ticket' => l.kindTicket,
  'voucher' => l.kindVoucher,
  _ => l.kindOther,
};

/// A date as the reader's language writes it: 1 Mar 2027.
/// With the year: a passport's dates are years apart.
String showDate(BuildContext context, DateTime date) => DateFormat.yMMMd(
  Localizations.localeOf(context).toLanguageTag(),
).format(date);

/// A day and time as the reader's language writes them: 1 Mar 2027, 14:05.
String showDateTime(BuildContext context, DateTime t) {
  final m = MaterialLocalizations.of(context);
  final time = m.formatTimeOfDay(
    TimeOfDay.fromDateTime(t),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return '${showDate(context, t)}, $time';
}

/// The value of [f] as shown on the item page (dates and choices in the
/// reader's language).
String showValue(BuildContext context, WalletItem item, WalletField f) {
  final raw = item.field(f);
  if (raw.isEmpty) return '';
  switch (f.input) {
    case FieldInput.date:
      final d = parseDate(raw);
      return d == null ? raw : showDate(context, d);
    case FieldInput.dateTime:
      final t = parseDateTime(raw);
      if (t == null) return raw;
      return raw.contains('T')
          ? showDateTime(context, t)
          : showDate(context, t);
    case FieldInput.choice:
      return choiceLabel(context.l10n, raw);
    case FieldInput.cardNumber:
      return CardNumber.grouped(raw);
    default:
      return raw;
  }
}

/// What the list shows under an item's name.
String itemSubtitle(BuildContext context, WalletItem item) {
  final l = context.l10n;
  switch (item.type) {
    case ItemType.payment:
      final number = item.field(WalletField.cardNumber);
      final brand = CardBrand.of(number).label;
      final masked = CardNumber.masked(number);
      return [
        if (brand.isNotEmpty) brand,
        if (masked.isNotEmpty) masked,
      ].join(' ');
    case ItemType.identity:
      final kind = item.field(WalletField.documentKind);
      return [
        if (kind.isNotEmpty) choiceLabel(l, kind),
        if (item.field(WalletField.fullName).isNotEmpty)
          item.field(WalletField.fullName),
      ].join(' · ');
    case ItemType.insurance:
      return item.field(WalletField.insured);
    case ItemType.loyalty:
      return item.field(WalletField.memberNumber);
    case ItemType.pass:
      return [
        if (item.field(WalletField.when).isNotEmpty)
          showValue(context, item, WalletField.when),
        if (item.field(WalletField.reference).isNotEmpty)
          item.field(WalletField.reference),
      ].join(' · ');
    case ItemType.custom:
      return item.custom.isEmpty ? '' : item.custom.first.label;
  }
}

/// The name of an item, or the type's name when it has none.
String itemName(BuildContext context, WalletItem item) {
  final t = item.displayTitle;
  if (t.isNotEmpty) return t;
  if (item.type == ItemType.identity) {
    final kind = item.field(WalletField.documentKind);
    if (kind.isNotEmpty) return choiceLabel(context.l10n, kind);
  }
  return typeName(context.l10n, item.type);
}

/// The square badge beside an item: its type's icon on its type's colour.
class TypeBadge extends StatelessWidget {
  const TypeBadge(this.type, {super.key, this.size = 40});

  final ItemType type;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: typeColour(type),
      borderRadius: BorderRadius.circular(size / 4),
    ),
    child: Icon(typeIcon(type), color: Colors.white, size: size * 0.55),
  );
}

/// "Expired", or "Expires in 12 days", for items that run out within a
/// month or already have. Nothing for the rest.
class ExpiryBadge extends StatelessWidget {
  const ExpiryBadge({super.key, required this.item, required this.today});

  final WalletItem item;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final status = item.expiryAt(today);
    if (status != ExpiryStatus.soon && status != ExpiryStatus.expired) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    final expired = status == ExpiryStatus.expired;
    final end = item.expiresOn!;
    final days = end
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: expired ? scheme.errorContainer : scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        expired ? l.expired : l.expiresInDays(days),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: expired ? scheme.onErrorContainer : scheme.onTertiaryContainer,
        ),
      ),
    );
  }
}
