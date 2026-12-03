# Working notes for `una_cowork`

**Una Cowork** is a fictional team-boards app built entirely from
[`una`](https://github.com/serverpod/una) widgets: one of the example apps
that show the package in a real product. It deploys to
<https://cowork.unakit.dev/> on every push to `main`.

`una`'s own `CLAUDE.md` is the reference for the package — theme
architecture, motion, glass, overlays, Flutter gotchas, test habits. Una
Social, Una Banking, Una Dating and Una Scaffolding are sibling apps set up
the same way.

## Depending on una

- `pubspec.yaml` takes `una` from git (`main`); `pubspec.lock` pins the
  commit. Move it with `flutter pub upgrade una` and commit the lock.
- A **gitignored** `pubspec_overrides.yaml` points it at a local checkout.
  With it in place the lock records a path: never commit that lock.
- Only the public barrel (`package:una/una.dart`); no Material.

## The app

- `main.dart` builds the themes once per (brightness, Liquid Glass) pair:
  the default style on `UnaColorScheme.fromSeed(brandSeed, neutral:
  brandNeutral)`, text in Manrope through a static `GoogleFonts` tear-off.
  On the web it disables the browser's own context menu (cards and lists
  have their own).
- `data.dart` is all the seed content (people, labels, boards, templates,
  notices); dates are counted from `today`, so the board always reads as
  this week. `session.dart` holds what changes: boards (`TeamBoard`, beside
  una's `UnaBoard`), lists (`TeamList`), cards
  (immutable `TaskCard`s replaced on every change), filters, activity and
  notifications. `context.cowork` reaches it.
- `navigation.dart`: the `Destination` enum, `openBoardProvider` (the
  board the desktop shows in place of Home), `ShellScope` (desktop or
  phone shell) and `openBoard`, which opens a board beside the sidebar on
  a desktop and as a page on a phone.
- `shell.dart`: from 1024 wide, a top bar (logo, search pill, Create,
  inbox, account) over a `UnaSidebarScaffold` whose sidebar lists the pages
  and every board; narrower, the phone's app bar and floating bottom bar.
  The scaffold lays its bars over the body; on a desktop a top-only
  `SafeArea` starts the sidebar and a board (its photograph and its bar)
  below the top bar instead. ⌘K / Ctrl+K opens search everywhere.
  `?board=` deep-links.
- `screens/board_screen.dart`: the board over its photograph, a frosted
  bar (name, star, visibility, views, filters, members, share, menu) and
  `BoardColumns`, una's `UnaBoard` themed for a photo through an `Expando`
  cache (never `UnaThemeData.copyWith` in a build). A move is reported with
  indices into the *filtered* lists; `_onMove` turns it into "before this
  card" in the full list. On a phone a strip of list chips calls
  `UnaBoardController.showColumn`, and tracks the scroll to mark the list in
  view. Under 920 wide the bar's views become icons.
- `screens/board_views.dart`: table (`UnaDataTable`; a grouped list on a
  phone), calendar (a month grid; an agenda on a phone) and dashboard
  (charts).
- `widgets/card_detail.dart`: a card, as a solid dialog on a desktop and a
  sheet on a phone (not glass: it is a page of reading over a busy board).

## Rules the screens follow

- Copy theme text styles, never a bare `TextStyle(fontWeight:)`, for a
  span too: Manrope is loaded one family per weight, and only a copied
  theme style draws the face for its weight. Inside a `UnaListTile` slot,
  copy `DefaultTextStyle.of(context).style` from a `Builder`.
- A `UnaButton` centres its label: in `UnaButton(expands: true)` the label takes
  the rest of the row, and its `Text` needs `textAlign: TextAlign.start`
  to sit at the start.
- Nothing is a dead end: a control with nowhere to go answers with a toast.
- **A sheet is as tall as what it holds**: no `detents` unless it has a
  reason to stand at a size of its own. Create board's had
  `UnaSheetDetent.fraction(.92)` and left an empty stretch under the form
  on a tall phone (`interactions_test.dart`). A card's sheet keeps its
  94 %: it is a page of reading, tall whatever the card holds.
- **A finger held on a board card lifts it, and does nothing else.** The
  card's quick menu is its "…" button (laid over the card, outside its
  `UnaCard`, whose `semanticLabel` would swallow it) and, with a mouse, a
  right click. `UnaContextMenuRegion` opens on a tap on Android and iOS by
  default (on its `tapDown`, 100 ms into a held finger), except inside a
  board item that a finger can lift; the card's region is mouse-only
  (`supportedDevices`, `tapEnabled: false`) so that holds when the board
  cannot lift it too.
- **The keyboard is una's job; a screen only has to scroll** (una's
  keyboard guide). A phone's board is a page with no scaffold, so
  `BoardScreen` puts its bar and lists in a `KeyboardAvoider` over the
  photograph, which stays put. What a popover holds scrolls (the filter
  panel): over the keyboard a popover is only as tall as what is left. A
  field's label is its `InputDecorator`'s (Create board's title), not a
  `Text` above it. Nothing reads `MediaQuery.viewInsets`.
- **Photographs are `UnaRevealImage`s**: covers, attachments and the board's
  photograph (`BoardBackdrop` puts it in a `Stack` over its swatch, which
  shows while it loads). The shell precaches the portraits, every card
  cover and every background photo when it first builds, so a board that
  is switched to or given a new background opens with its picture.

## Tests

- `test/support.dart`: the window sizes, `pumpApp`, `settle` and the
  test-font setup the other files share.
- `test/screens_test.dart` builds every destination, every board view, a
  card, Create board, search and settings at a phone's, a tablet's and a
  desktop's size, light and dark; an overflow fails it. Tests set text in
  the test font, which is wider than the real one.
- `test/interactions_test.dart` covers the session's moves, copies,
  archive, filters and checklists, and in the app: adding a card, ticking
  a checklist and commenting, filtering, a template becoming a board, a
  phone's board page, the inbox, starring a board and ⌘K; and for a card on a board, that
  only a held finger lifts it and that its menu opens from the "…" button
  (also under a held finger) and from a right click.
- `test/keyboard_test.dart` gives a phone (390 × 844) a keyboard and
  types in every text field of every screen that has one: "Add a card",
  the filters' popover, the rename, add-list, share and invite dialogs, a
  card's sheet (title, description, checklist item, comment), Create
  board, the members' filter and the search page. Each field has to end
  above the keys with nothing overflowing (`expectFieldsClearTheKeyboard`,
  from una's keyboard guide). A new screen with a text field gets a test
  there.
- `test/app_icons_test.dart` paints the logo mark;
  `UPDATE_APP_ICONS=1` writes the web icons from it.
- A test that opens something "from the shell" uses a context *below*
  `ShellScope` (`appContext` is above it, so it reads as a phone).
- `pumpAndSettle` never returns here; pump fixed frames with `settle`.

## Screenshots

`docs/desktop.png` is headless Chrome on a local build
(`flutter build web`, then `python3 -m http.server PORT --directory
build/web`):

```bash
"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless \
  --hide-scrollbars --window-size=1200,750 --virtual-time-budget=60000 \
  --screenshot=docs/desktop.png "http://localhost:PORT/?board=aurora"
```

Headless Chrome will not go narrower than about 500, so `docs/phone.jpg`
comes from a 375 × 812 browser window.
