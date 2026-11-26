import 'package:disco/disco.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_solidart/flutter_solidart.dart';
import 'package:una/una.dart';

/// The places the shell can show. The order is the shell's destination
/// order, so an index is a value.
enum Destination {
  home('Boards'),
  templates('Templates'),
  inbox('Inbox'),
  members('Members'),
  account('Account');

  const Destination(this.label);

  final String label;
}

/// The destination the shell shows.
final destinationProvider = Provider((_) => Signal(Destination.home));

/// The board the desktop shell shows in place of Home, or null for Home.
///
/// A phone pushes a board as a page of its own instead (see [openBoard]).
final openBoardProvider = Provider((_) => Signal<String?>(null));

/// Which shell the app is in: the desktop's, with a sidebar beside the
/// page, or the phone's, with a bottom bar and pages pushed over it.
class ShellScope extends InheritedWidget {
  const ShellScope({required this.wide, required super.child, super.key});

  final bool wide;

  static bool wideOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>()?.wide ?? false;

  @override
  bool updateShouldNotify(ShellScope oldWidget) => wide != oldWidget.wide;
}

/// Builds a board's page. Set by the shell, so the navigation helpers need
/// not import every screen.
typedef BoardPageBuilder = Widget Function(String boardId);

BoardPageBuilder? boardPageBuilder;

extension CoworkNavigation on BuildContext {
  /// Shows [destination] in the shell.
  void goTo(Destination destination) {
    destinationProvider.of(this).value = destination;
    if (destination != Destination.home) {
      openBoardProvider.of(this).value = null;
    }
  }

  /// Closes the page this context is on, then shows [destination].
  void leaveTo(Destination destination) {
    final navigator = Navigator.of(this);
    final signal = destinationProvider.of(this);
    final board = openBoardProvider.of(this);
    navigator.popUntil((route) => route.isFirst);
    signal.value = destination;
    if (destination != Destination.home) board.value = null;
  }

  /// Pushes a page over the shell's bars.
  Future<T?> pushPage<T>(WidgetBuilder builder) =>
      Navigator.of(this).push(UnaPageRoute<T>(builder: builder));

  /// Opens a board: in the desktop shell beside the sidebar, on a phone as
  /// a page of its own.
  void openBoard(String boardId) {
    if (ShellScope.wideOf(this)) {
      final navigator = Navigator.of(this);
      final destination = destinationProvider.of(this);
      final board = openBoardProvider.of(this);
      navigator.popUntil((route) => route.isFirst);
      destination.value = Destination.home;
      board.value = boardId;
    } else {
      pushPage<void>((context) => boardPageBuilder!(boardId));
    }
  }
}
