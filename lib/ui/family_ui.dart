import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../model/family_share.dart';

/// A circle's name, or a plain one when it has none yet.
String circleLabel(AppL10n l, FamilyCircle c) =>
    c.name.isEmpty ? l.familyCircleUnnamed : c.name;

/// The circle a stored id names, by name, even before the circles load.
String circleNameOf(AppL10n l, List<FamilyCircle> circles, String id) {
  for (final c in circles) {
    if (c.id == id) return circleLabel(l, c);
  }
  return l.familyCircleUnnamed;
}

/// Asks which circle to show something in, saying first what the circle
/// will see. Gives a circle id, '' for "Not shown", or null when cancelled.
/// With no circles, says how to join one.
Future<String?> pickFamilyCircle(
  BuildContext context, {
  required List<FamilyCircle> circles,
  required String? current,
  required String title,
  required String body,
  String? note,
}) {
  final l = context.l10n;
  if (circles.isEmpty) {
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(l.familyNoCircles, key: const Key('family-none')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.ok)),
        ],
      ),
    );
  }
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      scrollable: true,
      contentPadding: const EdgeInsets.fromLTRB(0, 16, 0, 0),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(body, key: const Key('family-warning')),
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: Text(
                note,
                key: const Key('family-folder-note'),
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ),
          const SizedBox(height: 8),
          _choice(
            ctx,
            key: 'family-off',
            label: l.familyNotShown,
            on: current == null,
            value: '',
          ),
          for (final c in circles)
            _choice(
              ctx,
              key: 'family-${c.id}',
              label: circleLabel(l, c),
              on: current == c.id,
              value: c.id,
            ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
      ],
    ),
  );
}

Widget _choice(
  BuildContext context, {
  required String key,
  required String label,
  required bool on,
  required String value,
}) => ListTile(
  key: Key(key),
  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
  leading: Icon(on ? Icons.radio_button_checked : Icons.radio_button_unchecked),
  title: Text(label),
  onTap: () => Navigator.pop(context, value),
);
