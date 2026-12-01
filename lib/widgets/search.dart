import 'package:flutter/widgets.dart';
import 'package:una/una.dart';
import 'package:una_cowork/app_state.dart';
import 'package:una_cowork/data.dart';
import 'package:una_cowork/navigation.dart';
import 'package:una_cowork/session.dart';
import 'package:una_cowork/widgets/card_detail.dart';
import 'package:una_cowork/widgets/create_board.dart';
import 'package:una_cowork/widgets/pieces.dart';

/// Search: the command palette on a desktop (⌘K), a page of its own on a
/// phone.
void openSearch(BuildContext context) {
  if (UnaTheme.of(context).isPhone) {
    context.pushPage<void>((context) => const SearchScreen());
    return;
  }
  final session = context.cowork;
  final mode = themeModeProvider.of(context);
  final opener = context;
  showUnaCommandDialog<void>(
    context: context,
    placeholder: const Text('Search boards, cards and commands…'),
    groups: [
      UnaCommandGroup(
        heading: 'Boards',
        items: [
          for (final board in session.recent)
            UnaCommandItem(
              label: board.title,
              value: 'board-${board.id}',
              keywords: [board.workspace.name],
              leading: BoardSwatch(board.background, size: 14),
              trailing: board.starred
                  ? const PhosphorIcon(
                      PhosphorIconsFill.star,
                      size: 14,
                      color: Color(0xFFFBBF24),
                    )
                  : null,
              onSelected: () => opener.openBoard(board.id),
            ),
        ],
      ),
      UnaCommandGroup(
        heading: 'Cards',
        items: [
          for (final board in session.boards)
            for (final (list, card) in session.cardsOn(board.id))
              UnaCommandItem(
                label: card.title,
                value: 'card-${card.id}',
                keywords: [board.title, list.title],
                leading: const PhosphorIcon(PhosphorIconsRegular.cardholder),
                trailing: Text(
                  board.title,
                  style: UnaTheme.of(context).textTheme.caption,
                ),
                onSelected: () {
                  opener.openBoard(board.id);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (opener.mounted) openCard(opener, board.id, card.id);
                  });
                },
              ),
        ],
      ),
      UnaCommandGroup(
        heading: 'Go to',
        items: [
          for (final d in Destination.values)
            UnaCommandItem(
              label: d.label,
              value: 'go-${d.name}',
              leading: PhosphorIcon(_destinationIcon(d)),
              onSelected: () => opener.goTo(d),
            ),
        ],
      ),
      UnaCommandGroup(
        heading: 'Actions',
        items: [
          UnaCommandItem(
            label: 'Create board',
            value: 'create',
            leading: const PhosphorIcon(PhosphorIconsRegular.plus),
            onSelected: () => showCreateBoard(opener),
          ),
          UnaCommandItem(
            label: mode.value == UnaThemeMode.dark
                ? 'Switch to light mode'
                : 'Switch to dark mode',
            value: 'theme',
            keywords: const ['dark', 'light', 'theme', 'appearance'],
            leading: const PhosphorIcon(PhosphorIconsRegular.circleHalf),
            onSelected: () => toggleThemeMode(opener),
          ),
        ],
      ),
    ],
  );
}

IconData _destinationIcon(Destination d) => switch (d) {
  Destination.home => PhosphorIconsRegular.squaresFour,
  Destination.templates => PhosphorIconsRegular.layout,
  Destination.inbox => PhosphorIconsRegular.tray,
  Destination.members => PhosphorIconsRegular.users,
  Destination.account => PhosphorIconsRegular.userCircle,
};

/// A phone's search: boards, cards and people as you type.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.cowork;
    return UnaScaffold(
      appBar: const UnaAppBar(title: Text('Search')),
      body: ListenableBuilder(
        listenable: _query,
        builder: (context, _) {
          final q = _query.text.trim().toLowerCase();
          bool hit(String s) => q.isEmpty || s.toLowerCase().contains(q);
          final boards = [
            for (final b in session.recent)
              if (hit(b.title)) b,
          ];
          final cards = q.isEmpty
              ? const <(TeamBoard, TeamList, TaskCard)>[]
              : [
                  for (final b in session.boards)
                    for (final (l, c) in session.cardsOn(b.id))
                      if (hit(c.title)) (b, l, c),
                ];
          final people = [
            for (final p in People.all)
              if (q.isNotEmpty && hit(p.name)) p,
          ];
          return UnaPageContainer(
            scrollable: true,
            child: UnaColumn(
              gap: GapSize.lg,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                UnaSearchField(
                  controller: _query,
                  placeholder: const Text('Boards, cards, people'),
                ),
                if (boards.isNotEmpty)
                  UnaListSection(
                    header: Text(q.isEmpty ? 'Recent boards' : 'Boards'),
                    children: [
                      for (final b in boards.take(q.isEmpty ? 5 : 20))
                        UnaListTile(
                          leading: BoardSwatch(b.background, size: 28),
                          title: Text(b.title),
                          subtitle: Text(b.workspace.name),
                          onTap: () => context.openBoard(b.id),
                        ),
                    ],
                  ),
                if (cards.isNotEmpty)
                  UnaListSection(
                    header: const Text('Cards'),
                    children: [
                      for (final (b, l, c) in cards.take(20))
                        UnaListTile(
                          leading: const UnaIconTile(
                            icon: PhosphorIcon(
                              PhosphorIconsRegular.cardholder,
                            ),
                          ),
                          title: Text(c.title),
                          subtitle: Text('${b.title} · ${l.title}'),
                          onTap: () => openCard(context, b.id, c.id),
                        ),
                    ],
                  ),
                if (people.isNotEmpty)
                  UnaListSection(
                    header: const Text('People'),
                    children: [
                      for (final p in people)
                        UnaListTile(
                          leading: PersonAvatar(p, size: 36),
                          title: Text(p.name),
                          subtitle: Text(p.role),
                        ),
                    ],
                  ),
                if (q.isNotEmpty &&
                    boards.isEmpty &&
                    cards.isEmpty &&
                    people.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: UnaEmpty(
                      icon: const PhosphorIcon(
                        PhosphorIconsRegular.magnifyingGlass,
                      ),
                      title: Text('Nothing matches "${_query.text.trim()}"'),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
