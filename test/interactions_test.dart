import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:una/una.dart';
import 'package:una_cowork/data.dart';
import 'package:una_cowork/navigation.dart';
import 'package:una_cowork/session.dart';
import 'package:una_cowork/widgets/card_detail.dart';
import 'package:una_cowork/widgets/card_tile.dart';
import 'package:una_cowork/widgets/create_board.dart';

import 'support.dart';

CoworkSession sessionOf(WidgetTester tester) => appContext(tester).cowork;

void main() {
  setUpAll(setUpFonts);

  group('the session', () {
    test('moves a card before another, and to the end', () {
      final session = CoworkSession();
      session.moveCard(
        'aurora',
        'c-crash',
        toListId: 'aurora-doing',
        beforeId: 'c-launch-post',
      );
      expect(session.list('aurora', 'aurora-doing').cardIds, [
        'c-design-system',
        'c-crash',
        'c-launch-post',
        'c-sync',
      ]);
      session.moveCard('aurora', 'c-crash', toListId: 'aurora-done');
      expect(session.list('aurora', 'aurora-done').cardIds.last, 'c-crash');
      expect(
        session.activity('c-crash').first.text,
        'moved this card from In progress to Done',
      );
    });

    test('copies, archives and restores a card', () {
      final session = CoworkSession();
      final copy = session.copyCard('c-store');
      final list = session.list('aurora', 'aurora-week').cardIds;
      expect(list[list.indexOf('c-store') + 1], copy);
      session.archiveCard(copy);
      expect(session.maybeCard(copy), isNull);
      session.restoreCard('aurora', 'aurora-week', copy);
      expect(session.maybeCard(copy), isNotNull);
    });

    test('a filter keeps the cards that match', () {
      final session = CoworkSession();
      const bugs = CardFilter(labels: {'bug'});
      final kept = [
        for (final (_, card) in session.cardsOn('aurora'))
          if (bugs.matches(card)) card.id,
      ];
      expect(kept, ['c-crash']);
      expect(
        const CardFilter(due: DueFilter.overdue)
            .matches(session.card('c-crash')),
        isTrue,
      );
      expect(
        const CardFilter(query: 'widgets').matches(session.card('c-widgets')),
        isTrue,
      );
    });

    test('ticks checklist items and adds comments', () {
      final session = CoworkSession();
      final before = session.card('c-onboarding').checkDone;
      session.toggleChecklistItem('c-onboarding', 'ck-on', 'ck-on-3');
      expect(session.card('c-onboarding').checkDone, before + 1);
      session.addComment('c-onboarding', 'Looks great');
      expect(session.card('c-onboarding').comments.last.text, 'Looks great');
    });
  });

  testWidgets('a card is added from the foot of a list', (tester) async {
    await pumpApp(tester);
    await openBoard(tester, 'aurora');
    await tester.tap(find.text('Add a card').first);
    await settle(tester);
    await tester.enterText(find.byType(EditableText).last, 'Launch party');
    await tester.tap(find.text('Add card'));
    await settle(tester);
    final session = sessionOf(tester);
    final ids = session.list('aurora', 'aurora-backlog').cardIds;
    expect(session.card(ids.last).title, 'Launch party');
    expect(find.text('Launch party'), findsOneWidget);
  });

  group('a card on a board', () {
    const cardId = 'c-widgets';
    const items = ['Open card', 'Move to', 'Labels', 'Join', 'Copy', 'Archive'];

    Finder lifted() => find.byWidgetPredicate(
      (w) => w is CardTile && w.dragging,
      skipOffstage: false,
    );

    Finder menuButton(WidgetTester tester) => find.bySemanticsLabel(
      'More actions for ${sessionOf(tester).card(cardId).title}',
    );

    /// Holds a finger at [at] past the board's long press, reports whether
    /// the card was lifted and lets go.
    Future<bool> hold(WidgetTester tester, Offset at) async {
      final finger = await tester.startGesture(at);
      for (var i = 0; i < 14; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      final wasLifted = lifted().evaluate().isNotEmpty;
      await finger.up();
      await settle(tester, frames: 20);
      return wasLifted;
    }

    for (final (name, size) in [
      ('desktop', desktopSize),
      ('phone', phoneSize),
    ]) {
      testWidgets('opens its menu from the … button ($name)', (tester) async {
        await pumpApp(tester, size: size);
        await openBoard(tester, 'aurora');
        expect(find.text('Open card'), findsNothing);
        await tester.tap(menuButton(tester));
        await settle(tester);
        for (final item in items) {
          expect(find.text(item), findsOneWidget, reason: item);
        }
        expect(lifted(), findsNothing);

        final list = sessionOf(tester).list('aurora', 'aurora-backlog');
        final before = list.cardIds.length;
        await tester.tap(find.text('Copy'));
        await settle(tester);
        expect(
          sessionOf(tester).list('aurora', 'aurora-backlog').cardIds.length,
          before + 1,
        );
      });
    }

    testWidgets('only lifts when a finger holds it', (tester) async {
      await pumpApp(tester, size: phoneSize);
      await openBoard(tester, 'aurora');
      final title = sessionOf(tester).card(cardId).title;
      expect(await hold(tester, tester.getCenter(find.text(title))), isTrue);
      expect(find.text('Open card'), findsNothing);
    });

    testWidgets('a finger held on the … button opens the menu', (
      tester,
    ) async {
      await pumpApp(tester, size: phoneSize);
      await openBoard(tester, 'aurora');
      final button = menuButton(tester);
      final box = tester.getSize(button);
      expect(box.width, greaterThanOrEqualTo(44));
      expect(box.height, greaterThanOrEqualTo(44));
      expect(await hold(tester, tester.getCenter(button)), isFalse);
      expect(find.text('Open card'), findsOneWidget);
    });

    testWidgets('a right click opens its menu on a desktop', (tester) async {
      await pumpApp(tester);
      await openBoard(tester, 'aurora');
      final title = sessionOf(tester).card(cardId).title;
      await tester.tap(
        find.text(title),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await settle(tester);
      expect(find.text('Open card'), findsOneWidget);
      expect(lifted(), findsNothing);
    });
  });

  testWidgets('a card ticks its checklist and takes a comment', (
    tester,
  ) async {
    await pumpApp(tester);
    final session = sessionOf(tester);
    openCard(appContext(tester), 'aurora', 'c-onboarding');
    await settle(tester, frames: 20);
    final before = session.card('c-onboarding').checkDone;
    await tester.ensureVisible(find.text('Test with five users'));
    await tester.tap(find.text('Test with five users'));
    await settle(tester);
    expect(session.card('c-onboarding').checkDone, before + 1);

    final comment = find.ancestor(
      of: find.text('Write a comment…'),
      matching: find.byType(UnaTextField),
    );
    await tester.ensureVisible(comment);
    await tester.enterText(
      find.descendant(of: comment, matching: find.byType(EditableText)),
      'Shipping it Friday',
    );
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settle(tester);
    expect(
      session.card('c-onboarding').comments.last.text,
      'Shipping it Friday',
    );
  });

  testWidgets('a filter hides the cards that do not match', (tester) async {
    await pumpApp(tester);
    await openBoard(tester, 'aurora');
    expect(
      find.text('Offline mode: queue edits and sync later'),
      findsOneWidget,
    );
    sessionOf(tester).setFilter('aurora', const CardFilter(labels: {'bug'}));
    await settle(tester);
    expect(find.text('Offline mode: queue edits and sync later'), findsNothing);
    expect(
      find.text('Crash on launch when the calendar is empty'),
      findsOneWidget,
    );
  });

  testWidgets("on a phone Create board's sheet is as tall as its form", (
    tester,
  ) async {
    for (final size in [phoneSize, const Size(430, 932)]) {
      await pumpApp(tester, size: size);
      showCreateBoard(appContext(tester));
      await settle(tester, frames: 20);
      // The form's last line stands on the sheet's lower edge, with no
      // empty stretch under it on a tall phone.
      final caption = tester.getRect(find.textContaining('can be seen by'));
      expect(caption.bottom, greaterThan(size.height - 40), reason: '$size');
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('a template becomes a board and opens', (tester) async {
    await pumpApp(tester);
    // From inside the shell, as the templates page opens it.
    showCreateBoard(
      tester.element(find.text('Up next for you')),
      template: BoardTemplate.all.first,
    );
    await settle(tester, frames: 20);
    await tester.tap(find.text('Create').last);
    await settle(tester, frames: 30);
    final session = sessionOf(tester);
    final board = session.boards.last;
    expect(board.title, 'Simple kanban');
    expect([for (final l in board.lists) l.title], ['To do', 'Doing', 'Done']);
    expect(
      openBoardProvider.of(appContext(tester)).value,
      board.id,
    );
  });

  testWidgets('a phone opens a board as a page and goes back', (tester) async {
    await pumpApp(tester, size: phoneSize);
    await openBoard(tester, 'website');
    expect(find.text('Website redesign'), findsWidgets);
    await tester.tap(find.bySemanticsLabel('Back'));
    await settle(tester, frames: 20);
    expect(find.text('Up next for you'), findsOneWidget);
  });

  testWidgets('the inbox marks everything read', (tester) async {
    await pumpApp(tester);
    await goTo(tester, Destination.inbox);
    expect(sessionOf(tester).unread, greaterThan(0));
    await tester.tap(find.text('Mark all read'));
    await settle(tester);
    expect(sessionOf(tester).unread, 0);
  });

  testWidgets('a star on a board tile stars the board', (tester) async {
    await pumpApp(tester);
    final session = sessionOf(tester);
    expect(session.board('mobile').starred, isFalse);
    session.toggleStar('mobile');
    await settle(tester);
    expect(session.starred.map((b) => b.id), contains('mobile'));
  });

  testWidgets('cmd-K opens search on a desktop', (tester) async {
    await pumpApp(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await settle(tester, frames: 20);
    expect(find.text('Search boards, cards and commands…'), findsOneWidget);
  });
}
