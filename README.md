# Zero-Trust Wallet

Copies of your payment cards, IDs, passports, insurance, membership cards
and tickets, end-to-end encrypted and available offline. On the phone it is
called **ZT Wallet**; in stores and on release pages, **Zero-Trust Wallet**.
Same account, settings and look as the other Zero-Trust apps, built on
[Zero-Trust-Core](https://github.com/EdoSag/Zero-Trust-Core). Part of the
[Zero-Trust suite](https://zerotrust.bz).

ZT Wallet doesn't pay. Tap-to-pay needs a bank and a card network behind
the app (token requestor registration with Visa and Mastercard), so this is
a safe place for copies, not a payment app.

## What it keeps

| Type | Fields | Synced as |
| --- | --- | --- |
| Payment card | name on card, number, expiry, bank, billing address; security code on this phone only | `card` |
| ID or passport | document, number, full name, dates of birth, issue and expiry, country | `document` |
| Insurance | insurer, policy number, who is covered, valid from, expiry, claims phone | `document` |
| Membership card | shop or club, member number and name, expiry | `pass` |
| Ticket or pass | kind, when, where, booking reference, seat | `pass` |
| Other | your own fields, each hidden or not | `document` |

Every type also has a name, a note, custom fields, a folder and a pin.
Items are kept in `vault_items` as items of app `wallet` (sealed with the
Wallet's own app key); folders are kind `folder`. No database change.

## Scans and barcodes

- **Scans:** a photo (taken with the phone's own camera app, which writes
  into this app's cache, never the gallery), a picked photo, or a PDF. A
  photo is cropped to a card or page frame, turned upright, shrunk to 2000
  pixels and saved again as JPEG with no EXIF (no place, time or phone). It
  is kept with the core's encrypted attachments: each file has its own
  random key, kept only inside the (encrypted) item. Scans of payment
  cards, IDs and policies show a lock until the owner confirms.
- **Text from a scan:** Tesseract runs on the phone (English and Hebrew
  models bundled). Only values that check out are offered, to tick: a card
  number that passes the Luhn check and its expiry month; a passport's or
  ID card's machine-readable zone (ICAO 9303 TD1, TD2 and TD3, every check
  digit verified) for kind, number, name, dates and country; an Israeli ID
  number with a valid check digit.
- **Barcodes and QR codes** on membership cards, tickets and other items:
  scanned with the camera (ZXing, every common format), typed in (checked
  for its format), or read from a picture (QR). The item page draws it
  black on white; a tap shows it full screen at full brightness for the
  till. A barcode's number fills an empty member number.

## Reminders, passes, calendar and the widget

- **Expiry reminders** 90, 30 and 7 days before (Settings: any of 90, 60,
  30, 14, 7 and 1, or off; each item can opt out), at 09:00, set on the
  phone with `flutter_local_notifications` (no push service). By default a
  reminder says "Something in your wallet expires in 30 days"; names show
  only with "Show names in reminders" on. Notification permission is asked
  the first time there is something to remind of. Sign-out cancels them.
- **Passes (`.pkpass`)**: from Add > Import a pass, or "Open with" / "Share
  to" ZT Wallet. Boarding passes, event tickets, coupons and store cards
  become tickets or membership cards with their time, route, seat, booking
  reference, barcode and other fields (translations used). The form opens
  filled in; nothing is saved until Save. No live updates.
- **Add to calendar** (item menu): an all-day "Passport expires" event, or a
  pass at its time and place, handed to the phone's calendar app to save.
- **Membership card widget**: one chosen card's barcode on the home screen.
  The picture and name are written unencrypted to the app's files only
  after the person confirms, and while "Show details on the home screen" is
  on; removed when it is turned off, the card goes, or on sign-out.

## Card details in ZT Keyboard and ZT Browser

- **ZT Keyboard**: on a checkout's card number, expiry, security code or
  name field the keyboard shows "Card number from ZT Wallet" (and so on);
  its "Insert from ZT apps" key can also pick any detail of any item.
- **ZT Browser**: "Fill card" on a checkout form fills the number, expiry,
  name and, when it is kept on this phone, the security code.
- How: the other app opens ZT Wallet with `bz.zerotrust.action.PICK_TEXT`
  (category `bz.zerotrust.category.CARD`, extra
  `bz.zerotrust.extra.CARD_FIELD` = `number`, `expiry`, `expiryMonth`,
  `expiryYear`, `cvv`, `name` or `all`). Core's `zt_keyboard_pick`
  answers only another app signed with the same key, and only from a fresh
  screen. The wallet
  unlocks as usual, asks for the fingerprint or password, and hands back
  only what was tapped (`bz.zerotrust.extra.TEXT`; for `all` also
  `bz.zerotrust.extra.CARD_NUMBER`, `_EXPIRY_MONTH`, `_EXPIRY_YEAR` (four
  digits), `_NAME`, `_CVV`). Nothing goes on the clipboard. No Android
  autofill service.

## Family sharing

- **Show an item or a folder in a ZT Family circle** (item menu, or the
  family button on a folder). The circle is the encrypted family space ZT
  Family creates; the server sees ciphertext only. The dialog says first
  what the circle will see.
- Everyone in the circle sees the item's details, numbers included, read-only
  in their own ZT Wallet ("From your family", under the list) and in ZT
  Family's hub. Revealing a number there still asks for their fingerprint
  or password.
- **Never shared:** scans (they stay in the owner's account), a card's
  security code (it never leaves the phone it was typed on), folders, pins
  and reminder choices.
- The owner's phones keep the copy up to date, 2 seconds after the last
  change. Turning sharing off, moving the item out of a shared folder,
  trashing or deleting it removes the copy. An item's own choice wins over
  its folder's.
- Circle items are `wallet/item/<user id>/<item id>` (kind `wallet.item`)
  with the suite's common family summary (title, pass time, expiry).

## Private by default

- **Masked numbers:** card, document and policy numbers (and custom fields
  marked hidden) show as `•••• 4242` until the owner confirms with the
  fingerprint or the account password. One confirmation covers a minute;
  a shown number hides again after 30 seconds.
- **Security codes (CVV) stay on the phone they were typed on.** They are
  sealed with the Wallet's app key and kept in the phone's keystore-backed
  storage, never in the synced item, a backup, an export or a share. The PCI
  Security Standards Council counts services that keep security codes for
  their users as in scope of PCI DSS (FAQ 1574). The rest of a card is
  encrypted end to end on the phone, which FAQ 1233 says may keep it out of
  scope, since the service never has the key.
- **No screenshots:** screenshots and the recent-apps preview are blocked
  by default (`FLAG_SECURE`, the core's screen guard). Settings > Security >
  Allow screenshots turns that off.
- **Private clipboard:** a copied number is marked sensitive (hidden from
  the clipboard preview) and cleared after 60 seconds (30, 120 or never in
  Settings).
- **Search** looks in names, notes and visible fields, never in hidden
  numbers.
- **Locks** after one minute away, like every Zero-Trust app.

## Organised

Sections by type, folders (Settings, Folders), pins, "Expires in 12 days"
and "Expired" badges in the list (payment cards run to the end of their
month), and a trash that keeps items for 30 days. Deleting a card for good
also forgets its security code on this phone.

## Backup, imports and tablets

- **Backup:** Settings > Backup > "Back up everything" saves one encrypted
  file (`.ztbackup`, the suite's backup from Zero-Trust Core) with every
  card, document, pass, folder and scan. It is sealed with a password of
  your own and restores into the same or a new account. Security codes are
  not in it: they never leave the phone they were typed on.
- **Import cards** (Settings): reads an export from another app on the
  phone, says what it found and asks before saving anything.
  - **Proton Pass:** the unencrypted JSON export (the `.zip`, or the
    `data.json` in it). Only credit cards are read.
  - **Bitwarden:** the unencrypted `.json` export. Only cards (type 3) are
    read. Bitwarden's CSV has no cards.
  - **Catima:** its `.zip` export, with or without a password, or the
    `catima.csv` in it. Loyalty cards with their barcode, expiry, balance,
    note and star; front and back pictures become scans; groups become
    folders (an existing folder with the same name is used).
  - Logins, notes, identities and anything in the other app's trash are
    never read. Card PINs are dropped. Security codes go to this phone only.
    Cards already in the Wallet (same card number, or same shop and member
    number) are skipped, so importing twice adds nothing.
  - Exports are read off the screen's thread, so a big file doesn't freeze
    the app. Delete the export afterwards: it isn't encrypted.
- **Tablets:** from 840 dp wide (tablets, unfolded phones) the list and the
  open item sit side by side; the list is on the right in Hebrew.

## Install

Android: get the latest signed APK from this repository's
[Releases](https://github.com/EdoSag/Zero-Trust-Wallet/releases/latest).
GitHub Releases are the main way the apps are published.

Builds from GitHub check for a newer release themselves (Settings > About,
one anonymous request a day, can be turned off). Every Zero-Trust app is signed
with the same key, and Android only installs an update signed with it.

## Building

Flutter 3.47.9. Put the shared `.env` (Supabase URL and key) in the root,
then `flutter pub get` and `flutter run`. `flutter test` runs the tests;
`flutter test tool/launcher_icon_test.dart` redraws the launcher icons from
the suite's brand mark. Pushing to `main` builds a signed APK release.

## Branches and releases

Work happens on `Dev`: pull requests target `Dev`, never `main`, and get a
test build. A release is one `Dev` → `main` pull request. What a push to
`main` builds and publishes is described under Building above.

## Support and security

- Help centre: [zerotrust.bz/help](https://zerotrust.bz/help/). Questions and
  account deletion: support@zerotrust.bz.
- Security problems: please report them privately to cyber@zerotrust.bz. What
  the encryption does and doesn't protect against is on
  [zerotrust.bz/security](https://zerotrust.bz/security/).
- [Privacy policy](https://zerotrust.bz/privacy/) and
  [terms](https://zerotrust.bz/terms/).

## Support the project

The Zero-Trust apps are free and open source, built by one developer. If they're
useful to you, you can sponsor the work on
[GitHub Sponsors](https://github.com/sponsors/EdoSag), once or every month.
Sponsoring is a thank-you, not a purchase: it doesn't unlock features or change
your account. More on [zerotrust.bz/support](https://zerotrust.bz/support/#sponsor).

## License

Copyright (C) 2026 Edo Sagron (https://zerotrust.bz)

Zero-Trust is open source under the [GNU Affero General Public License v3.0](LICENSE)
(AGPL-3.0-only), the same licence Signal uses.

- You may use, study, change and share the code, including in your own projects.
- If you share a changed version, or run it for other people over a network, you must
  publish your full source code under the same licence.
- This program comes with no warranty; see the licence for details.

Third-party libraries keep their own licences; the app lists them under
Settings > Open-source licences.

### Name and logo

The AGPL covers the code, not the brand. "Zero-Trust", "ZT", the app names and icons are
reserved. If you publish a fork, give it a different name and icon so nobody mistakes it
for an official Zero-Trust app.

### Servers

The official apps use the Zero-Trust servers. A fork must use its own backend (for
example its own Supabase project) and must not connect to the official servers.

### Contributing

Pull requests are welcome. By sending one you agree that your contribution is licensed
under the AGPL-3.0 and that the copyright holder may also license it under other terms,
including commercially. This keeps the project able to offer paid plans and other licences.
