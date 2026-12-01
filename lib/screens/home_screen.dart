import 'package:flutter/widgets.dart';
import 'package:una/una.dart';
import 'package:una_cowork/data.dart';
import 'package:una_cowork/navigation.dart';
import 'package:una_cowork/session.dart';
import 'package:una_cowork/widgets/card_detail.dart';
import 'package:una_cowork/widgets/create_board.dart';
import 'package:una_cowork/widgets/pieces.dart';

/// Home: a greeting, your cards due soon, starred and recent boards, and
/// every board of each workspace.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.cowork;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final theme = UnaTheme.of(context);
        final phone = theme.isPhone;
        return UnaPageContainer(
          scrollable: true,
          maxWidth: 1180,
          child: UnaColumn(
            gap: GapSize.xl,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Greeting(),
              const _UpNext(),
              if (session.starred.isNotEmpty)
                _BoardSection(
                  title: 'Starred boards',
                  icon: PhosphorIconsRegular.star,
                  boards: session.starred,
                  carousel: phone,
                ),
              _BoardSection(
                title: 'Recently viewed',
                icon: PhosphorIconsRegular.clockCounterClockwise,
                boards: session.recent.take(phone ? 5 : 4).toList(),
                carousel: phone,
              ),
              for (final workspace in Workspace.all)
                _WorkspaceSection(workspace: workspace),
            ],
          ),
        );
      },
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final session = context.cowork;
    final hour = DateTime.now().hour;
    final part = hour < 12
        ? 'morning'
        : hour < 18
        ? 'afternoon'
        : 'evening';
    final mine = session.cardsFor('me');
    final due = mine.where((e) {
      final d = e.$3.due;
      if (d == null || e.$3.dueDone) return false;
      return d.difference(today).inDays <= 7;
    }).length;
    return PageTitle(
      'Good $part, ${People.me.firstName}',
      subtitle: due == 0
          ? 'Nothing of yours is due this week.'
          : '$due of your cards are due this week, across '
                '${mine.map((e) => e.$1.id).toSet().length} boards.',
      actions: [
        if (!theme.isPhone)
          UnaButton(
            leading: const PhosphorIcon(PhosphorIconsRegular.plus),
            onPressed: () => showCreateBoard(context),
            child: const Text('Create board'),
          ),
      ],
    );
  }
}

/// Your open cards with the soonest due dates, as a row of small cards.
class _UpNext extends StatelessWidget {
  const _UpNext();

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final session = context.cowork;
    final mine =
        session
            .cardsFor('me')
            .where((e) => e.$3.due != null && !e.$3.dueDone)
            .toList()
          ..sort((a, b) => a.$3.due!.compareTo(b.$3.due!));
    if (mine.isEmpty) return const SizedBox.shrink();
    final items = mine.take(4).toList();
    Widget tile((TeamBoard, TeamList, TaskCard) e) {
      final (board, list, card) = e;
      final colors = dueColors(context, dueStatusOf(card));
      return UnaCard(
        onTap: () => openCard(context, board.id, card.id),
        semanticLabel: card.title,
        child: Row(
          children: [
            BoardSwatch(board.background, size: 34),
            const Gap.md(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    card.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.small.copyWith(
                      color: scheme.foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${board.title} · ${list.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.caption,
                  ),
                ],
              ),
            ),
            const Gap.sm(),
            CardBadge(
              icon: PhosphorIconsRegular.clock,
              text: shortDate(card.due!),
              fill: colors?.fill ?? scheme.muted,
              ink: colors?.ink,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading(
          'Up next for you',
          icon: PhosphorIconsRegular.lightning,
        ),
        const Gap.md(),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 760 ? 2 : 1;
            final gap = theme.gap(GapSize.md);
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final e in items)
                  SizedBox(
                    width:
                        (constraints.maxWidth - gap * (columns - 1)) / columns,
                    child: tile(e),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// A heading and a grid of board tiles — or, on a phone, a row of tiles
/// that scrolls sideways.
class _BoardSection extends StatelessWidget {
  const _BoardSection({
    required this.title,
    required this.icon,
    required this.boards,
    this.carousel = false,
  });

  final String title;
  final IconData icon;
  final List<TeamBoard> boards;
  final bool carousel;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final gap = theme.gap(GapSize.md);
    final tiles = [
      for (final board in boards)
        BoardTile(board, onPressed: () => context.openBoard(board.id)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(title, icon: icon),
        const Gap.md(),
        if (carousel)
          SizedBox(
            height: 132,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: tiles.length,
              separatorBuilder: (context, i) => SizedBox(width: gap),
              itemBuilder: (context, i) =>
                  SizedBox(width: 234, child: tiles[i]),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final columns = width >= 1000
                  ? 4
                  : width >= 640
                  ? 3
                  : 2;
              final tileWidth = (width - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final tile in tiles)
                    SizedBox(width: tileWidth, child: tile),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _NewBoardTile extends StatelessWidget {
  const _NewBoardTile({this.workspace});

  final Workspace? workspace;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    return Pressable(
      onPressed: () => showCreateBoard(context, workspace: workspace),
      semanticLabel: 'Create new board',
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        borderRadius: theme.radii.xl,
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: AnimatedFill(
            color: states.contains(WidgetState.hovered)
                ? scheme.secondary
                : scheme.muted,
            borderRadius: theme.radii.xl,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                PhosphorIcon(
                  PhosphorIconsRegular.plus,
                  color: scheme.mutedForeground,
                ),
                const Gap.xs(),
                Text(
                  'Create new board',
                  style: theme.textTheme.small.copyWith(
                    color: scheme.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkspaceSection extends StatelessWidget {
  const _WorkspaceSection({required this.workspace});

  final Workspace workspace;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final session = context.cowork;
    final boards = session.boardsIn(workspace);
    final header = Row(
      children: [
        WorkspaceMark(workspace, size: 36),
        const Gap.md(),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  workspace.name,
                  style: theme.textTheme.large.copyWith(
                    color: theme.colorScheme.foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${boards.length} boards · ${workspace.description}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.caption,
              ),
            ],
          ),
        ),
        if (!theme.isPhone && workspace == Workspace.studio) ...[
          UnaButton.outline(
            size: UnaButtonSize.sm,
            leading: const PhosphorIcon(PhosphorIconsRegular.users),
            onPressed: () => context.goTo(Destination.members),
            child: Text('Members (${People.all.length})'),
          ),
        ],
      ],
    );
    if (theme.isPhone) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const Gap.md(),
          UnaListSection(
            children: [
              for (final board in boards)
                UnaListTile(
                  leading: BoardSwatch(board.background, size: 30),
                  title: Text(board.title),
                  subtitle: Text(
                    '${board.lists.length} lists · ${board.cardCount} cards',
                  ),
                  trailing: board.starred
                      ? const PhosphorIcon(
                          PhosphorIconsFill.star,
                          color: Color(0xFFFBBF24),
                          size: 18,
                        )
                      : null,
                  onTap: () => context.openBoard(board.id),
                ),
              UnaListTile(
                leading: const UnaIconTile(
                  icon: PhosphorIcon(PhosphorIconsRegular.plus),
                ),
                title: const Text('Create new board'),
                onTap: () => showCreateBoard(context, workspace: workspace),
              ),
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const Gap.md(),
        _GridOnly(
          boards: boards,
          workspace: workspace,
        ),
      ],
    );
  }
}

/// The workspace's boards as tiles, with a tile to create one at the end.
class _GridOnly extends StatelessWidget {
  const _GridOnly({required this.boards, required this.workspace});

  final List<TeamBoard> boards;
  final Workspace workspace;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final gap = theme.gap(GapSize.md);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1000
            ? 4
            : width >= 640
            ? 3
            : 2;
        final tileWidth = (width - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final board in boards)
              SizedBox(
                width: tileWidth,
                child: BoardTile(
                  board,
                  onPressed: () => context.openBoard(board.id),
                ),
              ),
            SizedBox(
              width: tileWidth,
              child: _NewBoardTile(workspace: workspace),
            ),
          ],
        );
      },
    );
  }
}
