import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_solidart/flutter_solidart.dart';
import 'package:una/una.dart';
import 'package:una_cowork/app_state.dart';
import 'package:una_cowork/data.dart';
import 'package:una_cowork/navigation.dart';
import 'package:una_cowork/screens/account_screen.dart';
import 'package:una_cowork/screens/board_screen.dart';
import 'package:una_cowork/screens/home_screen.dart';
import 'package:una_cowork/screens/inbox_screen.dart';
import 'package:una_cowork/screens/members_screen.dart';
import 'package:una_cowork/screens/templates_screen.dart';
import 'package:una_cowork/session.dart';
import 'package:una_cowork/widgets/create_board.dart';
import 'package:una_cowork/widgets/logo.dart';
import 'package:una_cowork/widgets/pieces.dart';
import 'package:una_cowork/widgets/search.dart';

/// Una Cowork's chrome around the screen of the selected [Destination].
///
/// * **Desktop** (from [topBarFrom]) — a top bar with the logo, search
///   (⌘K), Create, the inbox and your account; under it the workspace
///   sidebar — its pages and every board — beside the page. A board opens
///   in the page, beside the sidebar.
/// * **Phone and tablet** — an app bar with the logo, search and Create;
///   a floating bottom bar with Boards, Templates, Inbox, Members and you.
///   A board opens as a page of its own.
class CoworkShell extends StatefulWidget {
  const CoworkShell({super.key});

  /// The width from which the desktop shell is used.
  static const topBarFrom = 1024.0;

  @override
  State<CoworkShell> createState() => _CoworkShellState();
}

class _CoworkShellState extends State<CoworkShell> {
  @override
  void initState() {
    super.initState();
    boardPageBuilder = (id) => BoardScreen(boardId: id, pushed: true);
  }

  var _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precached) return;
    _precached = true;
    // The portraits and the card covers are on every board, and a board
    // opens on its photograph: decode them up front, so a board — the one
    // switched to, or one given a new background — opens with its pictures
    // rather than revealing them.
    void precache(String asset) =>
        unawaited(RevealImage.precache(context, AssetImage(asset)));
    for (final person in People.all) {
      precache(person.photo);
    }
    for (final seed in Seeds.all) {
      for (final list in seed.lists) {
        for (final card in list.cards) {
          if (card.cover != null) precache(card.cover!);
        }
      }
    }
    for (final background in BoardBackground.photos) {
      precache(background.photo!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= CoworkShell.topBarFrom;
        return ShellScope(
          wide: wide,
          child: _Shortcuts(
            child: _DeepLink(child: _Shell(wide: wide)),
          ),
        );
      },
    );
  }
}

/// On the web, `?board=aurora` opens a board and `&view=table` one of its
/// views, so a link can point at a board.
class _DeepLink extends StatefulWidget {
  const _DeepLink({required this.child});

  final Widget child;

  @override
  State<_DeepLink> createState() => _DeepLinkState();
}

class _DeepLinkState extends State<_DeepLink> {
  @override
  void initState() {
    super.initState();
    if (!kIsWeb) return;
    final query = Uri.base.queryParameters;
    final board = query['board'];
    if (board == null) return;
    final view = BoardView.values.where((v) => v.name == query['view']);
    if (view.isNotEmpty) rememberBoardView(board, view.first);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && context.cowork.maybeBoard(board) != null) {
        context.openBoard(board);
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// ⌘K (Ctrl+K elsewhere) opens search from anywhere in the shell.
class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final apple =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS;
    return CallbackShortcuts(
      bindings: {
        SingleActivator(
          LogicalKeyboardKey.keyK,
          meta: apple,
          control: !apple,
        ): () =>
            openSearch(context),
      },
      child: Focus(autofocus: true, child: child),
    );
  }
}

class _Shell extends StatelessWidget {
  const _Shell({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    return SignalBuilder(
      builder: (context, _) {
        final destination = destinationProvider.of(context).value;
        final openBoard = openBoardProvider.of(context).value;
        final session = context.cowork;
        return ListenableBuilder(
          listenable: session,
          builder: (context, _) {
            final theme = Theme.of(context);
            final portrait = (theme.navigationBarTheme.iconSize ?? 24) + 4;
            final screens = _Screens(
              destination: destination,
              openBoard: wide ? openBoard : null,
            );
            // On a desktop the top bar spans the window, as the sidebar
            // under it does, rather than the page's width; the page itself
            // keeps the ambient theme, so its own bars line up with its
            // content. The Theme is there at every width, so crossing the
            // breakpoint keeps the scaffold's state.
            return Theme(
              data: wide ? _fullWidthBarTheme(theme) : theme,
              child: NavigationScaffold(
                layout: wide
                    ? NavigationLayout.auto
                    : NavigationLayout.bottomBar,
                selectedIndex: destination.index,
                onDestinationSelected: (index) =>
                    context.goTo(Destination.values[index]),
                destinations: [
                  const NavigationDestination(
                    icon: PhosphorIcon(PhosphorIconsRegular.squaresFour),
                    selectedIcon: PhosphorIcon(PhosphorIconsFill.squaresFour),
                    label: 'Boards',
                    showInTopBar: false,
                  ),
                  const NavigationDestination(
                    icon: PhosphorIcon(PhosphorIconsRegular.layout),
                    selectedIcon: PhosphorIcon(PhosphorIconsFill.layout),
                    label: 'Templates',
                    showInTopBar: false,
                  ),
                  NavigationDestination(
                    icon: const PhosphorIcon(PhosphorIconsRegular.tray),
                    selectedIcon: const PhosphorIcon(PhosphorIconsFill.tray),
                    label: 'Inbox',
                    badgeCount: session.unread,
                    showInTopBar: false,
                  ),
                  const NavigationDestination(
                    icon: PhosphorIcon(PhosphorIconsRegular.users),
                    selectedIcon: PhosphorIcon(PhosphorIconsFill.users),
                    label: 'Members',
                    showInTopBar: false,
                  ),
                  NavigationDestination(
                    icon: PersonAvatar(People.me, size: portrait),
                    selectedIcon: _RingedPortrait(size: portrait),
                    label: 'You',
                    showInTopBar: false,
                  ),
                ],
                leading: CoworkLogo(
                  onPressed: () => context.goTo(Destination.home),
                ),
                title: const _SearchPill(),
                actions: [
                  Button(
                    size: ButtonSize.sm,
                    leading: const PhosphorIcon(PhosphorIconsBold.plus),
                    onPressed: () => showCreateBoard(context),
                    child: const Text('Create'),
                  ),
                  IndicatorBadge(
                    count: session.unread,
                    semanticLabel: '${session.unread} unread',
                    child: IconButton(
                      icon: PhosphorIcon(
                        destination == Destination.inbox
                            ? PhosphorIconsFill.tray
                            : PhosphorIconsRegular.tray,
                      ),
                      semanticLabel: 'Inbox',
                      onPressed: () => context.goTo(Destination.inbox),
                    ),
                  ),
                  const _AccountMenu(),
                ],
                mobileAppBar: _MobileAppBar(destination: destination),
                body: wide
                    // The sidebar and a board's own bar start below the
                    // top bar rather than under it.
                    ? Theme(
                        data: theme,
                        child: SafeArea(
                          bottom: false,
                          left: false,
                          right: false,
                          child: SidebarScaffold(
                            sidebar: workspaceSidebar(
                              context,
                              destination: destination,
                              openBoard: openBoard,
                            ),
                            body: screens,
                          ),
                        ),
                      )
                    : screens,
              ),
            );
          },
        );
      },
    );
  }
}

final _fullWidthBarThemes = Expando<ThemeData>();

/// [theme] with app bars as wide as the window: the desktop shell's top
/// bar. Kept per theme, since `ThemeData.copyWith` runs the theme factory
/// again.
ThemeData _fullWidthBarTheme(ThemeData theme) =>
    _fullWidthBarThemes[theme] ??= theme.copyWith(
      appBarTheme: theme.appBarTheme.copyWith(maxWidth: double.infinity),
    );

class _RingedPortrait extends StatelessWidget {
  const _RingedPortrait({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: scheme.tint, width: 2),
      ),
      child: PersonAvatar(People.me, size: size - 7),
    );
  }
}

/// "Search boards and cards", with ⌘K, opening the command palette.
class _SearchPill extends StatelessWidget {
  const _SearchPill();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final apple =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS;
    return LayoutBuilder(
      builder: (context, constraints) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Pressable(
          onPressed: () => openSearch(context),
          semanticLabel: 'Search',
          builder: (context, states) => AnimatedFill(
            color: states.contains(WidgetState.hovered)
                ? scheme.secondary
                : scheme.muted,
            borderRadius: theme.radii.full,
            child: SizedBox(
              height: 38,
              child: Row(
                children: [
                  const Gap.md(),
                  PhosphorIcon(
                    PhosphorIconsRegular.magnifyingGlass,
                    size: 17,
                    color: scheme.mutedForeground,
                  ),
                  const Gap.sm(),
                  Expanded(
                    child: Text(
                      'Search boards and cards',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.small.copyWith(
                        color: scheme.mutedForeground,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  if (constraints.maxWidth > 260)
                    Kbd.group([apple ? '⌘' : 'Ctrl', 'K']),
                  const Gap.sm(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Your portrait on the desktop bar: settings, dark mode, Liquid Glass.
class _AccountMenu extends StatelessWidget {
  const _AccountMenu();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = themeModeProvider.of(context).value == ThemeMode.dark;
    final glass = liquidGlassProvider.of(context);
    return DropdownMenu(
      items: [
        MenuItem(
          leading: const PersonAvatar(People.me, size: 28),
          onPressed: () => context.pushPage<void>(
            (context) => const AccountScreen(pushed: true),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(People.me.name),
              Text(People.me.email!, style: theme.textTheme.caption),
            ],
          ),
        ),
        const MenuDivider(),
        MenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.gearSix),
          onPressed: () => context.pushPage<void>(
            (context) => const AccountScreen(pushed: true),
          ),
          child: const Text('Settings'),
        ),
        MenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.users),
          onPressed: () => context.goTo(Destination.members),
          child: const Text('Workspace members'),
        ),
        MenuItem(
          leading: PhosphorIcon(
            dark ? PhosphorIconsRegular.sun : PhosphorIconsRegular.moon,
          ),
          onPressed: () => toggleThemeMode(context),
          child: Text(dark ? 'Light mode' : 'Dark mode'),
        ),
        MenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.drop),
          items: [
            for (final mode in LiquidGlassMode.values)
              MenuItem(
                leading: mode == glass.value
                    ? const PhosphorIcon(PhosphorIconsBold.check)
                    : const SizedBox.square(dimension: 16),
                onPressed: () => glass.value = mode,
                child: Text(switch (mode) {
                  LiquidGlassMode.auto => 'Automatic',
                  LiquidGlassMode.always => 'On',
                  LiquidGlassMode.never => 'Off',
                }),
              ),
          ],
          child: const Text('Liquid Glass'),
        ),
        const MenuDivider(),
        MenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.signOut),
          onPressed: () => showCoworkToast(
            context,
            'This is a demo',
            description: 'There is nowhere to log out to. Stay a while!',
          ),
          child: const Text('Log out'),
        ),
      ],
      builder: (context, controller, child) => Pressable(
        onPressed: controller.toggle,
        semanticLabel: 'Your account',
        builder: (context, states) => FocusRing(
          visible: states.contains(WidgetState.focused),
          borderRadius: theme.radii.full,
          child: const PersonAvatar(People.me, size: 34),
        ),
      ),
    );
  }
}

/// The phone's app bar: the logo, then search and Create.
class _MobileAppBar extends StatelessWidget {
  const _MobileAppBar({required this.destination});

  final Destination destination;

  @override
  Widget build(BuildContext context) {
    return AppBar(
      actionsGap: 0,
      leading: CoworkLogo(onPressed: () => context.goTo(Destination.home)),
      actions: [
        IconButton(
          icon: const PhosphorIcon(PhosphorIconsRegular.magnifyingGlass),
          semanticLabel: 'Search',
          onPressed: () => openSearch(context),
        ),
        IconButton(
          icon: const PhosphorIcon(PhosphorIconsRegular.plusCircle),
          semanticLabel: 'Create board',
          onPressed: () => showCreateBoard(context),
        ),
      ],
    );
  }
}

/// The desktop's sidebar: the workspace, its pages and its boards. A
/// function rather than a widget: `SidebarScaffold` takes a [Sidebar].
Sidebar workspaceSidebar(
  BuildContext context, {
  required Destination destination,
  required String? openBoard,
}) {
  final theme = Theme.of(context);
  final session = context.cowork;
  SidebarMenuButton page(Destination d, IconData icon, {int count = 0}) =>
      SidebarMenuButton(
        leading: PhosphorIcon(icon),
        selected:
            destination == d && (d != Destination.home || openBoard == null),
        tooltip: d.label,
        onPressed: () {
          context.goTo(d);
          if (d == Destination.home) openBoardProvider.of(context).value = null;
        },
        trailing: count == 0 ? null : SidebarMenuBadge(child: Text('$count')),
        child: Text(d.label),
      );
  SidebarMenuButton boardRow(TeamBoard board) => SidebarMenuButton(
    leading: BoardSwatch(board.background, size: 15),
    selected: openBoard == board.id,
    tooltip: board.title,
    onPressed: () => context.openBoard(board.id),
    trailing: board.starred
        ? const PhosphorIcon(
            PhosphorIconsFill.star,
            size: 14,
            color: Color(0xFFFBBF24),
          )
        : null,
    child: Text(board.title, maxLines: 1, overflow: TextOverflow.ellipsis),
  );
  return Sidebar(
    collapsible: SidebarCollapsible.icon,
    rail: true,
    header: Row(
      children: [
        const WorkspaceMark(Workspace.studio, size: 32),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                Workspace.studio.name,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: theme.textTheme.small.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Business · ${People.all.length} members',
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: theme.textTheme.caption,
              ),
            ],
          ),
        ),
      ],
    ),
    footer: SidebarMenuButton(
      leading: const PersonAvatar(People.me, size: 22),
      trailing: const PhosphorIcon(PhosphorIconsRegular.gearSix),
      tooltip: 'Settings',
      onPressed: () => context.pushPage<void>(
        (context) => const AccountScreen(pushed: true),
      ),
      child: Text(People.me.name),
    ),
    children: [
      SidebarGroup(
        children: [
          SidebarMenu(
            children: [
              page(Destination.home, PhosphorIconsRegular.squaresFour),
              page(Destination.templates, PhosphorIconsRegular.layout),
              page(
                Destination.inbox,
                PhosphorIconsRegular.tray,
                count: session.unread,
              ),
              page(Destination.members, PhosphorIconsRegular.users),
            ],
          ),
        ],
      ),
      SidebarGroup(
        label: const Text('Your boards'),
        action: IconButton.ghost(
          size: ButtonSize.sm,
          icon: const PhosphorIcon(PhosphorIconsRegular.plus),
          semanticLabel: 'Create board',
          onPressed: () => showCreateBoard(context),
        ),
        children: [
          SidebarMenu(
            children: [
              for (final board in session.boardsIn(Workspace.studio))
                boardRow(board),
            ],
          ),
        ],
      ),
      SidebarGroup(
        label: const Text('Personal'),
        children: [
          SidebarMenu(
            children: [
              for (final board in session.boardsIn(Workspace.personal))
                boardRow(board),
            ],
          ),
        ],
      ),
    ],
  );
}

/// The screens, one per destination, each kept alive once visited. Home on
/// a desktop shows the open board in its place.
class _Screens extends StatelessWidget {
  const _Screens({required this.destination, required this.openBoard});

  final Destination destination;
  final String? openBoard;

  @override
  Widget build(BuildContext context) {
    return DestinationStack(
      index: destination.index,
      builders: [
        (context) => openBoard == null
            ? const HomeScreen()
            : BoardScreen(key: ValueKey(openBoard), boardId: openBoard!),
        (context) => const TemplatesScreen(),
        (context) => const InboxScreen(),
        (context) => const MembersScreen(),
        (context) => const AccountScreen(),
      ],
    );
  }
}
