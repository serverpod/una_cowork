import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:una/una.dart';
import 'package:una_cowork/navigation.dart';
import 'package:una_cowork/screens/board_screen.dart';
import 'package:una_cowork/session.dart';
import 'package:una_cowork/widgets/card_detail.dart';
import 'package:una_cowork/widgets/create_board.dart';
import 'package:una_cowork/widgets/search.dart';

import 'support.dart';

/// A phone with its keyboard up: 390 x 844, as una's keyboard guide asks.
const keyboardPhone = Size(390, 844);

/// Types in every text field on the screen with the keyboard up, and
/// expects each one to end above it and the screen not to overflow.
///
/// Copied from una's keyboard guide
/// (`skills/una-overview/guides/keyboard.md`).
Future<void> expectFieldsClearTheKeyboard(
  WidgetTester tester, {
  double keyboard = 336,
}) async {
  final view = tester.view;
  final ratio = view.devicePixelRatio;
  final keyboardTop = view.physicalSize.height / ratio - keyboard;
  addTearDown(view.resetViewInsets);

  final fields = find.byType(EditableText);
  final count = fields.evaluate().length;
  expect(count, greaterThan(0), reason: 'no text field on this screen');
  for (var i = 0; i < count; i++) {
    final field = fields.at(i);
    await tester.ensureVisible(field);
    await tester.pump();
    await tester.showKeyboard(field);
    view.viewInsets = FakeViewPadding(bottom: keyboard * ratio);
    for (var frame = 0; frame < 12; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(
      tester.takeException(),
      isNull,
      reason: 'the screen overflowed with field $i focused',
    );
    expect(
      tester.getRect(field).bottom,
      lessThanOrEqualTo(keyboardTop),
      reason: 'field $i is behind the keyboard',
    );
    view.resetViewInsets();
    await tester.pump();
  }
}

/// Every screen, sheet, dialog and popover with a text field, on a phone
/// with the keyboard up: each field ends above the keys and nothing
/// overflows.
void main() {
  setUpAll(setUpFonts);

  Future<void> pumpPhone(WidgetTester tester) =>
      pumpApp(tester, size: keyboardPhone);

  Future<void> pumpBoard(WidgetTester tester) async {
    await pumpPhone(tester);
    await openBoard(tester, 'aurora');
  }

  /// A context on the page showing, under the theme and the session.
  BuildContext pageContext(WidgetTester tester) =>
      tester.element(find.byType(BoardScreen).last);

  testWidgets('a list\'s "Add a card" field clears the keyboard', (
    tester,
  ) async {
    await pumpBoard(tester);
    await tester.tap(find.text('Add a card').first);
    await settle(tester);
    await expectFieldsClearTheKeyboard(tester);
  });

  testWidgets('the filters\' popover clears the keyboard', (tester) async {
    await pumpBoard(tester);
    await tester.tap(find.bySemanticsLabel('Filters'));
    await settle(tester, frames: 20);
    expect(find.text('Filter cards'), findsOneWidget);
    await expectFieldsClearTheKeyboard(tester);
  });

  testWidgets('Rename board clears the keyboard', (tester) async {
    await pumpBoard(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Rename ')));
    await settle(tester, frames: 20);
    expect(find.byType(UnaDialog), findsOneWidget);
    await expectFieldsClearTheKeyboard(tester);
  });

  testWidgets('Rename list clears the keyboard', (tester) async {
    await pumpBoard(tester);
    await tester.tap(
      find.bySemanticsLabel(RegExp(r'^(?!Board ).* menu$')).first,
    );
    await settle(tester, frames: 20);
    await tester.tap(find.text('Rename list'));
    await settle(tester, frames: 20);
    expect(find.byType(UnaDialog), findsOneWidget);
    await expectFieldsClearTheKeyboard(tester);
  });

  testWidgets('Add a list clears the keyboard', (tester) async {
    await pumpBoard(tester);
    showAddListDialog(pageContext(tester), 'aurora');
    await settle(tester, frames: 20);
    expect(find.byType(UnaDialog), findsOneWidget);
    await expectFieldsClearTheKeyboard(tester);
  });

  testWidgets('Share board clears the keyboard', (tester) async {
    await pumpBoard(tester);
    final context = pageContext(tester);
    showShareDialog(context, context.cowork.board('aurora'));
    await settle(tester, frames: 20);
    expect(find.byType(UnaDialog), findsOneWidget);
    await expectFieldsClearTheKeyboard(tester);
  });

  testWidgets('a card\'s sheet clears the keyboard', (tester) async {
    await pumpPhone(tester);
    openCard(appContext(tester), 'aurora', 'c-onboarding');
    await settle(tester, frames: 20);
    expect(find.byType(UnaSheet), findsOneWidget);
    // The title and the comment, then the description and a checklist
    // item being written.
    expect(find.byType(EditableText), findsNWidgets(2));
    await expectFieldsClearTheKeyboard(tester);

    await tester.ensureVisible(find.text('Edit'));
    await tester.tap(find.text('Edit'));
    await settle(tester);
    await tester.ensureVisible(find.text('Add an item'));
    await tester.tap(find.text('Add an item'));
    await settle(tester);
    expect(find.byType(EditableText), findsNWidgets(4));
    await expectFieldsClearTheKeyboard(tester);
  });

  testWidgets('Create board\'s sheet clears the keyboard', (tester) async {
    await pumpPhone(tester);
    showCreateBoard(appContext(tester));
    await settle(tester, frames: 20);
    expect(find.byType(UnaSheet), findsOneWidget);
    await expectFieldsClearTheKeyboard(tester);
  });

  testWidgets('the members\' filter clears the keyboard', (tester) async {
    await pumpPhone(tester);
    await goTo(tester, Destination.members);
    await expectFieldsClearTheKeyboard(tester);
  });

  testWidgets('Invite members clears the keyboard', (tester) async {
    await pumpPhone(tester);
    await goTo(tester, Destination.members);
    await tester.tap(find.text('Invite members'));
    await settle(tester, frames: 20);
    expect(find.byType(UnaDialog), findsOneWidget);
    await expectFieldsClearTheKeyboard(tester);
  });

  testWidgets('the search page clears the keyboard', (tester) async {
    await pumpPhone(tester);
    openSearch(appContext(tester));
    await settle(tester, frames: 20);
    expect(find.byType(SearchScreen), findsOneWidget);
    await expectFieldsClearTheKeyboard(tester);
  });
}
