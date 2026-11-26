import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:una/una.dart';
import 'package:una_cowork/data.dart';
import 'package:una_cowork/navigation.dart';
import 'package:una_cowork/screens/account_screen.dart';
import 'package:una_cowork/screens/board_screen.dart';
import 'package:una_cowork/widgets/card_detail.dart';
import 'package:una_cowork/widgets/create_board.dart';
import 'package:una_cowork/widgets/search.dart';

import 'support.dart';

/// Every destination, every view of a board, a card and the dialogs build
/// at a phone's, a tablet's and a desktop's size, light and dark, with
/// nothing overflowing: an overflow is reported as an error, which fails
/// the test.
void main() {
  setUpAll(setUpFonts);

  for (final (name, size) in [
    ('phone', phoneSize),
    ('tablet', tabletSize),
    ('desktop', desktopSize),
  ]) {
    for (final brightness in Brightness.values) {
      group('$name, ${brightness.name}', () {
        testWidgets('picks the right form factor', (tester) async {
          await pumpApp(tester, size: size, brightness: brightness);
          expect(
            formFactorOf(tester),
            size == phoneSize ? FormFactor.mobile : FormFactor.desktop,
          );
        });

        for (final destination in Destination.values) {
          testWidgets('${destination.name} builds', (tester) async {
            await pumpApp(tester, size: size, brightness: brightness);
            await goTo(tester, destination);
          });
        }

        for (final view in BoardView.values) {
          testWidgets('a board in the ${view.name} view builds', (
            tester,
          ) async {
            await pumpApp(tester, size: size, brightness: brightness);
            rememberBoardView('aurora', view);
            await openBoard(tester, 'aurora');
            rememberBoardView('aurora', BoardView.board);
          });
        }

        testWidgets('an empty board builds', (tester) async {
          await pumpApp(tester, size: size, brightness: brightness);
          await openBoard(tester, 'brand');
        });

        testWidgets('a card builds', (tester) async {
          await pumpApp(tester, size: size, brightness: brightness);
          await openBoard(tester, 'aurora');
          openCard(appContext(tester), 'aurora', 'c-onboarding');
          await settle(tester, frames: 20);
          expect(find.text('Attachments'), findsOneWidget);
        });

        testWidgets('a card without extras builds', (tester) async {
          await pumpApp(tester, size: size, brightness: brightness);
          openCard(appContext(tester), 'aurora', 'c-offline');
          await settle(tester, frames: 20);
          expect(find.text('Add a more detailed description…'), findsOneWidget);
        });

        testWidgets('create board builds', (tester) async {
          await pumpApp(tester, size: size, brightness: brightness);
          showCreateBoard(appContext(tester));
          await settle(tester, frames: 20);
          expect(find.text('Board title'), findsOneWidget);
        });

        testWidgets('search builds', (tester) async {
          await pumpApp(tester, size: size, brightness: brightness);
          openSearch(appContext(tester));
          await settle(tester, frames: 20);
        });

        testWidgets('settings build', (tester) async {
          await pumpApp(tester, size: size, brightness: brightness);
          await push(tester, (context) => const AccountScreen(pushed: true));
        });
      });
    }
  }

  test('every card on a board is a card of the session', () {
    for (final seed in Seeds.all) {
      for (final list in seed.lists) {
        for (final card in list.cards) {
          for (final id in card.members) {
            expect(People.all.any((p) => p.id == id), isTrue, reason: id);
          }
          for (final id in card.labels) {
            expect(Labels.all.any((l) => l.id == id), isTrue, reason: id);
          }
        }
      }
    }
  });
}
