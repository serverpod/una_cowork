# Una Cowork

Fictional team boards — workspaces, boards of lists and cards dragged
between them, card details with checklists and comments, and table,
calendar and dashboard views — built entirely from the widgets of
[una](https://github.com/serverpod/una), a Flutter UI package.

**Try it:** <https://cowork.unakit.dev/>

<p>
  <img src="docs/desktop.png" alt="Una Cowork on a desktop: a board of lists over a mountain lake, beside the workspace sidebar" width="72%">
  <img src="docs/phone.jpg" alt="Una Cowork on a phone: one list of a board at a time, with chips to jump between lists" width="24%">
</p>

It is one of the example apps that show what una looks like in a real
product. Everything adapts: a desktop gets a top bar with search (⌘K), a
collapsible workspace sidebar listing every board, and the board beside
it; a phone gets a floating bottom bar, one list at a time that swipes
sideways, and cards that open in a sheet. On an iPhone, iPad or Mac the
bars and menus are Liquid Glass; Settings (in the menu under your
portrait on a desktop, the **You** tab on a phone) turns it off to show
what every other platform gets, and switches to dark mode.

## What is in it

- **Boards** — up next for you, starred and recent boards, and every board
  of each workspace as a tile over its photograph.
- **A board** — lists of cards on una's `UnaBoard`: drag a card within a list
  or to another (a long press on a phone), add cards and lists, rename,
  sort, move and archive lists, filter by keyword, member, label and due
  date, and change the background or visibility.
- **A card** — labels, members, a due date with its status, a description,
  attachments, checklists with progress, comments and activity, a cover,
  and move, copy, watch and archive (with undo).
- **Views** — the board as a sortable table, a month calendar (an agenda
  on a phone) and a dashboard of charts.
- **Templates**, an **inbox** of mentions and due dates, the workspace's
  **members** with their roles, **search** and **settings**.

Opening `?board=aurora` (and `&view=table`, `calendar` or `dashboard`)
goes straight to a board.

## The look

The package's default style (Fluid) on its own colours:
`UnaColorScheme.fromSeed` with an emerald (`#0E9F6E`) and neutral greys, set
in Manrope. The logo is drawn in code (`lib/widgets/logo.dart`) and the
web icons are rendered from it
(`UPDATE_APP_ICONS=1 flutter test test/app_icons_test.dart`).

The photographs are from Unsplash; see
[assets/images/README.md](assets/images/README.md) for the credits. Every
person, company and board in the app is fictional.

## Running it

```bash
flutter pub get
flutter run -d chrome
```

una comes from git on purpose. `pubspec.yaml` follows its `main` branch,
since this app is a test bed for changes to una that are not released yet,
and `pubspec.lock` pins the commit. To work against a local checkout of una,
add a `pubspec_overrides.yaml` (it is gitignored):

```yaml
dependency_overrides:
  una:
    path: ../una
```

The tests build every destination, every view of a board, a card and the
dialogs at a phone's, a tablet's and a desktop's size, light and dark, and
exercise the main interactions. `flutter analyze`, `flutter test` and
`dart format --output=none --set-exit-if-changed lib test` are what CI
runs.

## Licence

MIT; see [LICENSE](LICENSE). The photographs are under the Unsplash
License; see [assets/images/README.md](assets/images/README.md).
