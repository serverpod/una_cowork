import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:una/una.dart';
import 'package:una_cowork/data.dart';
import 'package:una_cowork/screens/board_views.dart';
import 'package:una_cowork/session.dart';
import 'package:una_cowork/widgets/card_tile.dart';
import 'package:una_cowork/widgets/pieces.dart';

/// The ways a board can be looked at.
enum BoardView {
  board('Board', PhosphorIconsRegular.kanban),
  table('Table', PhosphorIconsRegular.table),
  calendar('Calendar', PhosphorIconsRegular.calendarBlank),
  dashboard('Dashboard', PhosphorIconsRegular.chartBar);

  const BoardView(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// The view each board was last shown in, so coming back keeps it.
final _views = <String, BoardView>{};

/// Opens [boardId] in [view] the next time it is shown. For tests and deep
/// links.
void rememberBoardView(String boardId, BoardView view) =>
    _views[boardId] = view;

/// A board: its background photograph, a bar with its name, views and
/// filters, and the board itself — or its table, calendar or dashboard.
///
/// On a desktop it fills the shell's page beside the sidebar; on a phone
/// it is a page of its own ([pushed]), with a back button and a strip of
/// its lists above the board.
class BoardScreen extends StatefulWidget {
  const BoardScreen({required this.boardId, this.pushed = false, super.key});

  final String boardId;
  final bool pushed;

  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  late BoardView _view = _views[widget.boardId] ?? BoardView.board;

  @override
  void initState() {
    super.initState();
    context.cowork.viewed(widget.boardId);
  }

  @override
  void didUpdateWidget(BoardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.boardId != widget.boardId) {
      _view = _views[widget.boardId] ?? BoardView.board;
      context.cowork.viewed(widget.boardId);
    }
  }

  void _setView(BoardView view) {
    _views[widget.boardId] = view;
    setState(() => _view = view);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.cowork;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final board = session.maybeBoard(widget.boardId);
        if (board == null) return const SizedBox.shrink();
        final theme = UnaTheme.of(context);
        final phone = theme.isPhone;
        final body = switch (_view) {
          BoardView.board => BoardColumns(board: board),
          BoardView.table => BoardTable(board: board),
          BoardView.calendar => BoardCalendar(board: board),
          BoardView.dashboard => BoardDashboard(board: board),
        };
        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _BoardBar(
              board: board,
              view: _view,
              onView: _setView,
              pushed: widget.pushed,
            ),
            Expanded(
              child: ContentSwitch(
                value: _view,
                child: KeyedSubtree(key: ValueKey(_view), child: body),
              ),
            ),
          ],
        );
        final dark = theme.brightness == Brightness.dark;
        return ColoredBox(
          color: theme.colorScheme.background,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // The views other than the board itself sit on the page, under
              // a band of the photograph behind the bar.
              if (_view == BoardView.board)
                BoardBackdrop(board.background)
              else
                Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    height: phone ? 200 : 220,
                    width: double.infinity,
                    child: ShaderMask(
                      shaderCallback: (rect) => const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF000000), Color(0x00000000)],
                      ).createShader(rect),
                      blendMode: BlendMode.dstIn,
                      child: BoardBackdrop(board.background),
                    ),
                  ),
                ),
              // A shade at the top, so the bar's white text reads on a pale
              // sky, and a lighter one over the whole board in the dark.
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0x59000000),
                        Color(dark ? 0x33000000 : 0x00000000),
                      ],
                      stops: const [0, .35],
                    ),
                  ),
                ),
              ),
              // A phone's board is a page with no scaffold: the photograph
              // stays where it is under the keyboard, and the bar and the
              // lists end where the keys begin, so "Add a card" stands on
              // them. Beside a desktop's sidebar the scaffold has made the
              // room already, and this changes nothing.
              KeyboardAvoider(child: content),
            ],
          ),
        );
      },
    );
  }
}

const _white = Color(0xFFFFFFFF);

/// A button on the board's bar: white on a wash of white, over the photo.
UnaButtonTheme _barButtonStyle({bool filled = true}) => UnaButtonTheme(
  backgroundColor: filled ? const Color(0x2EFFFFFF) : const Color(0x00000000),
  hoverBackgroundColor: const Color(0x47FFFFFF),
  pressedBackgroundColor: const Color(0x5CFFFFFF),
  foregroundColor: _white,
  hoverForegroundColor: _white,
  // Round, as everything floating over the photograph is.
  decoration: const UnaDecoration(
    border: UnaBorder(borderRadius: BorderRadius.all(Radius.circular(999))),
  ),
);

/// The bar at the top of a board, on frosted dark glass over the photo:
/// back (on a phone), the name and the star, the views, the filters, the
/// members and the board's menu.
class _BoardBar extends StatelessWidget {
  const _BoardBar({
    required this.board,
    required this.view,
    required this.onView,
    required this.pushed,
  });

  final TeamBoard board;
  final BoardView view;
  final ValueChanged<BoardView> onView;
  final bool pushed;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final phone = theme.isPhone;
    final session = context.cowork;
    final top = pushed ? MediaQuery.paddingOf(context).top : 0.0;
    final title = Text(
      board.title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: (phone ? theme.textTheme.large : theme.textTheme.h4).copyWith(
        color: _white,
        fontWeight: FontWeight.w800,
      ),
    );
    final members = [for (final id in board.members) People.byId(id)];
    Widget row(double width) {
      // Narrower, the views give up their labels and the members their
      // portraits, so the board's name keeps its room.
      final compact = width < 920;
      final views = phone
          ? null
          : _ViewSwitch(view: view, onView: onView, compact: compact);
      return Row(
        children: [
          if (pushed) ...[
            UnaIconButton(
              style: _barButtonStyle(filled: false),
              icon: const PhosphorIcon(PhosphorIconsRegular.caretLeft),
              semanticLabel: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            const Gap.xs(),
          ],
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Semantics(
                    header: true,
                    child: _RenameBoard(board: board, child: title),
                  ),
                ),
                const Gap.xs(),
                StarButton(
                  starred: board.starred,
                  light: true,
                  onPressed: () => session.toggleStar(board.id),
                ),
                if (!phone) ...[
                  const Gap.xs(),
                  _VisibilityMenu(board: board),
                  const Gap.md(),
                  ?views,
                ],
              ],
            ),
          ),
          const Gap.sm(),
          FilterButton(board: board),
          if (!phone && !compact) ...[
            const Gap.sm(),
            AvatarStack(
              members,
              size: 28,
              max: 4,
              ring: const Color(0x55FFFFFF),
            ),
            const Gap.sm(),
            UnaButton(
              size: UnaButtonSize.sm,
              leading: const PhosphorIcon(PhosphorIconsRegular.userPlus),
              onPressed: () => showShareDialog(context, board),
              child: const Text('Share'),
            ),
          ],
          const Gap.xs(),
          _BoardMenu(board: board, view: view, onView: onView),
        ],
      );
    }

    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          color: const Color(0x38000000),
          padding: EdgeInsets.fromLTRB(
            phone ? 8 : theme.margin,
            top + (phone ? 6 : 10),
            phone ? 8 : theme.margin,
            phone ? 6 : 10,
          ),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: _white),
            child: IconTheme.merge(
              data: const IconThemeData(color: _white),
              child: LayoutBuilder(
                builder: (context, constraints) => row(constraints.maxWidth),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The board's title; a click renames it.
class _RenameBoard extends StatelessWidget {
  const _RenameBoard({required this.board, required this.child});

  final TeamBoard board;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    return Pressable(
      onPressed: () => _rename(context),
      semanticLabel: 'Rename ${board.title}',
      builder: (context, states) => AnimatedFill(
        color: states.contains(WidgetState.hovered)
            ? const Color(0x33FFFFFF)
            : const Color(0x00FFFFFF),
        borderRadius: theme.radii.md,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: child,
        ),
      ),
    );
  }

  Future<void> _rename(BuildContext context) async {
    final session = context.cowork;
    final controller = TextEditingController(text: board.title);
    final name = await showUnaDialog<String>(
      context: context,
      builder: (context) => UnaDialog(
        title: const Text('Rename board'),
        style: const UnaDialogTheme(constraints: BoxConstraints(maxWidth: 400)),
        actions: [
          UnaButton.outline(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          UnaButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
        child: UnaTextField(
          controller: controller,
          autofocus: true,
          onSubmitted: (text) => Navigator.of(context).pop(text),
        ),
      ),
    );
    controller.dispose();
    if (name != null) session.renameBoard(board.id, name);
  }
}

class _ViewSwitch extends StatelessWidget {
  const _ViewSwitch({
    required this.view,
    required this.onView,
    this.compact = false,
  });

  final BoardView view;
  final ValueChanged<BoardView> onView;

  /// Icons only, each with its name as a tooltip.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final v in BoardView.values) ...[
          if (compact)
            UnaTooltip(
              builder: (context) => Text(v.label),
              child: UnaIconButton(
                size: UnaButtonSize.sm,
                style: _selected(theme, v == view),
                icon: PhosphorIcon(v.icon),
                semanticLabel: v.label,
                onPressed: () => onView(v),
              ),
            )
          else
            UnaButton(
              size: UnaButtonSize.sm,
              style: _selected(theme, v == view),
              leading: PhosphorIcon(v.icon),
              onPressed: () => onView(v),
              child: Text(v.label),
            ),
          const SizedBox(width: 2),
        ],
      ],
    );
  }
}

UnaButtonTheme _selected(UnaThemeData theme, bool selected) => selected
    ? UnaButtonTheme(
        backgroundColor: theme.colorScheme.card,
        hoverBackgroundColor: theme.colorScheme.card,
        foregroundColor: theme.colorScheme.foreground,
        hoverForegroundColor: theme.colorScheme.foreground,
        decoration: const UnaDecoration(
          border: UnaBorder(
            borderRadius: BorderRadius.all(Radius.circular(999)),
          ),
        ),
      )
    : _barButtonStyle(filled: false);

class _VisibilityMenu extends StatelessWidget {
  const _VisibilityMenu({required this.board});

  final TeamBoard board;

  static IconData icon(BoardVisibility v) => switch (v) {
    BoardVisibility.private => PhosphorIconsRegular.lockSimple,
    BoardVisibility.workspace => PhosphorIconsRegular.usersThree,
    BoardVisibility.public => PhosphorIconsRegular.globeHemisphereWest,
  };

  @override
  Widget build(BuildContext context) {
    final session = context.cowork;
    return UnaDropdownMenu(
      items: [
        for (final v in BoardVisibility.values)
          UnaMenuItem(
            leading: PhosphorIcon(icon(v)),
            trailing: v == board.visibility
                ? const PhosphorIcon(PhosphorIconsBold.check)
                : null,
            onPressed: () => session.setVisibility(board.id, v),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(v.label),
                Text(
                  v.description,
                  style: UnaTheme.of(context).textTheme.caption,
                ),
              ],
            ),
          ),
      ],
      builder: (context, controller, _) => UnaIconButton(
        size: UnaButtonSize.sm,
        style: _barButtonStyle(filled: false),
        icon: PhosphorIcon(icon(board.visibility)),
        semanticLabel: 'Visibility: ${board.visibility.label}',
        onPressed: controller.toggle,
      ),
    );
  }
}

/// The board's "…" menu: the views on a phone, the background, about the
/// board, copying its link.
class _BoardMenu extends StatelessWidget {
  const _BoardMenu({
    required this.board,
    required this.view,
    required this.onView,
  });

  final TeamBoard board;
  final BoardView view;
  final ValueChanged<BoardView> onView;

  @override
  Widget build(BuildContext context) {
    final session = context.cowork;
    final phone = UnaTheme.of(context).isPhone;
    return UnaDropdownMenu(
      items: [
        if (phone) ...[
          const UnaMenuLabel(child: Text('View')),
          for (final v in BoardView.values)
            UnaMenuItem(
              leading: PhosphorIcon(v.icon),
              trailing: v == view
                  ? const PhosphorIcon(PhosphorIconsBold.check)
                  : null,
              onPressed: () => onView(v),
              child: Text(v.label),
            ),
          const UnaMenuDivider(),
        ],
        UnaMenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.info),
          onPressed: () => _about(context),
          child: const Text('About this board'),
        ),
        UnaMenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.plus),
          onPressed: () => showAddListDialog(context, board.id),
          child: const Text('Add a list'),
        ),
        UnaMenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.image),
          items: [
            for (final bg in [
              ...BoardBackground.photos,
              ...BoardBackground.gradients,
            ])
              UnaMenuItem(
                leading: BoardSwatch(bg, size: 18),
                trailing: bg == board.background
                    ? const PhosphorIcon(PhosphorIconsBold.check)
                    : null,
                onPressed: () => session.setBackground(board.id, bg),
                child: Text(_backgroundName(bg)),
              ),
          ],
          child: const Text('Change background'),
        ),
        UnaMenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.userPlus),
          onPressed: () => showShareDialog(context, board),
          child: const Text('Share'),
        ),
        UnaMenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.link),
          onPressed: () => showCoworkToast(
            context,
            'Link copied',
            description: 'cowork.una.app/b/${board.id}',
            variant: UnaToastVariant.success,
          ),
          child: const Text('Copy link'),
        ),
      ],
      builder: (context, controller, _) => UnaIconButton(
        size: phone ? UnaButtonSize.regular : UnaButtonSize.sm,
        style: _barButtonStyle(),
        icon: const PhosphorIcon(PhosphorIconsBold.dotsThree),
        semanticLabel: 'Board menu',
        onPressed: controller.toggle,
      ),
    );
  }

  static String _backgroundName(BoardBackground bg) {
    final photo = bg.photo;
    if (photo != null) {
      final name = photo.split('/').last.replaceAll('bg_', '').split('.').first;
      return '${name[0].toUpperCase()}${name.substring(1)}';
    }
    const names = ['Emerald', 'Sunset', 'Midnight', 'Lagoon', 'Orchid', 'Moss'];
    return names[BoardBackground.gradients.indexOf(bg)];
  }

  void _about(BuildContext context) {
    final theme = UnaTheme.of(context);
    final members = [for (final id in board.members) People.byId(id)];
    showUnaDialog<void>(
      context: context,
      builder: (context) => UnaDialog(
        title: Text(board.title),
        description: Text(
          '${board.workspace.name} · ${board.visibility.label}',
        ),
        style: const UnaDialogTheme(constraints: BoxConstraints(maxWidth: 460)),
        child: UnaColumn(
          gap: GapSize.md,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              board.description.isEmpty
                  ? 'No description yet.'
                  : board.description,
              style: theme.textTheme.small.copyWith(
                fontWeight: FontWeight.w400,
                height: 1.5,
              ),
            ),
            Text(
              'Board admins',
              style: theme.textTheme.small.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            for (final p in members.take(3))
              Row(
                children: [
                  PersonAvatar(p, size: 32),
                  const Gap.sm(),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: theme.textTheme.small),
                        Text(p.role, style: theme.textTheme.caption),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// "Filters", with a count when some are on: a popover of keyword,
/// members, labels and due dates.
class FilterButton extends StatefulWidget {
  const FilterButton({required this.board, super.key});

  final TeamBoard board;

  @override
  State<FilterButton> createState() => _FilterButtonState();
}

class _FilterButtonState extends State<FilterButton> {
  final _popover = UnaPopoverController();

  @override
  void dispose() {
    _popover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.cowork;
    final filter = session.filterOf(widget.board.id);
    final phone = UnaTheme.of(context).isPhone;
    return UnaPopover(
      controller: _popover,
      builder: (context) => FilterPanel(board: widget.board),
      child: phone
          ? UnaIndicatorBadge(
              count: filter.count,
              semanticLabel: '${filter.count} filters',
              child: UnaIconButton(
                style: _barButtonStyle(),
                icon: const PhosphorIcon(PhosphorIconsRegular.funnelSimple),
                semanticLabel: 'Filters',
                onPressed: _popover.toggle,
              ),
            )
          : UnaButton(
              size: UnaButtonSize.sm,
              style: _barButtonStyle(),
              leading: const PhosphorIcon(PhosphorIconsRegular.funnelSimple),
              onPressed: _popover.toggle,
              child: Text(
                filter.isEmpty ? 'Filters' : 'Filters · ${filter.count}',
              ),
            ),
    );
  }
}

/// What the filter popover holds.
class FilterPanel extends StatefulWidget {
  const FilterPanel({required this.board, super.key});

  final TeamBoard board;

  @override
  State<FilterPanel> createState() => _FilterPanelState();
}

class _FilterPanelState extends State<FilterPanel> {
  late final _query = TextEditingController(
    text: context.cowork.filterOf(widget.board.id).query,
  );

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final session = context.cowork;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final filter = session.filterOf(widget.board.id);
        void set(CardFilter f) => session.setFilter(widget.board.id, f);
        Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 6),
          child: Text(
            text,
            style: theme.textTheme.caption.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        );
        // It scrolls: over a phone's keyboard the popover is shorter than
        // its filters.
        return SizedBox(
          width: 300,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Filter cards',
                        style: theme.textTheme.small.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (!filter.isEmpty)
                      UnaButton.ghost(
                        size: UnaButtonSize.sm,
                        onPressed: () {
                          _query.clear();
                          set(const CardFilter());
                        },
                        child: const Text('Clear all'),
                      ),
                  ],
                ),
                const Gap.sm(),
                UnaTextField(
                  controller: _query,
                  placeholder: const Text('Search card titles'),
                  onChanged: (q) => set(filter.copyWith(query: q)),
                ),
                heading('Members'),
                for (final id in widget.board.members.take(6))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: UnaCheckbox(
                      value: filter.members.contains(id),
                      onChanged: (on) => set(
                        filter.copyWith(
                          members: on
                              ? {...filter.members, id}
                              : ({...filter.members}..remove(id)),
                        ),
                      ),
                      label: Row(
                        children: [
                          PersonAvatar(People.byId(id), size: 22),
                          const Gap.sm(),
                          Flexible(
                            child: Text(
                              id == 'me'
                                  ? 'Cards assigned to me'
                                  : People.byId(id).name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                heading('Labels'),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final label in Labels.all)
                      UnaToggle(
                        variant: UnaToggleVariant.outline,
                        value: filter.labels.contains(label.id),
                        onChanged: (on) => set(
                          filter.copyWith(
                            labels: on
                                ? {...filter.labels, label.id}
                                : ({...filter.labels}..remove(label.id)),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: label.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(label.name),
                          ],
                        ),
                      ),
                  ],
                ),
                heading('Due date'),
                for (final due in DueFilter.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: UnaCheckbox(
                      value: filter.due == due,
                      onChanged: (on) =>
                          set(filter.copyWith(due: () => on ? due : null)),
                      label: Text(due.label),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The board itself: a column per list, cards dragged between them.
///
/// On a phone one list fills the width, with the next one peeking in, and
/// a strip of chips above jumps between them.
class BoardColumns extends StatefulWidget {
  const BoardColumns({required this.board, super.key});

  final TeamBoard board;

  @override
  State<BoardColumns> createState() => _BoardColumnsState();
}

/// The board theme over a photograph, derived once per ambient theme.
final _overPhoto = Expando<UnaThemeData>('overPhoto');

UnaThemeData _boardThemeOf(UnaThemeData theme) => _overPhoto[theme] ??= () {
  final scheme = theme.colorScheme;
  final dark = theme.brightness == Brightness.dark;
  final column = dark
      ? scheme.background.withValues(alpha: .84)
      : const Color(0xFFF3F4F3).withValues(alpha: .9);
  return theme.copyWith(
    boardTheme: UnaBoardTheme(
      columnColor: column,
      columnBorderColor: const Color(0x33FFFFFF),
      targetColumnColor: Color.alphaBlend(
        scheme.tint.withValues(alpha: .1),
        column,
      ),
      itemColor: scheme.card,
    ),
  );
}();

class _BoardColumnsState extends State<BoardColumns> {
  final _controller = UnaBoardController<String>();
  final _scroll = ScrollController();
  var _current = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_track);
  }

  @override
  void dispose() {
    _scroll.removeListener(_track);
    _scroll.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// Which list a phone's board shows: the one whose start is nearest the
  /// left edge.
  void _track() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    final lists = widget.board.lists.length;
    if (lists < 2 || position.maxScrollExtent <= 0) return;
    final step = position.maxScrollExtent / (lists - 1);
    final index = (position.pixels / step).round().clamp(0, lists - 1);
    if (index != _current) setState(() => _current = index);
  }

  void _onMove(UnaBoardMove<String> move, List<List<String>> shown) {
    final session = context.cowork;
    final board = widget.board;
    final target = [
      ...shown[board.lists.indexWhere((l) => l.id == move.toColumn)],
    ]..remove(move.item);
    String? before;
    if (move.toIndex < target.length) {
      before = target[move.toIndex];
    } else if (target.isNotEmpty) {
      // After the last card shown: before whatever follows it in the list,
      // which a filter may be hiding.
      final full = session.list(board.id, move.toColumn as String).cardIds;
      final after = full.indexOf(target.last) + 1;
      if (after < full.length && full[after] != move.item) {
        before = full[after];
      }
    }
    session.moveCard(
      board.id,
      move.item,
      toListId: move.toColumn as String,
      beforeId: before,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final phone = theme.isPhone;
    final session = context.cowork;
    final board = widget.board;
    final filter = session.filterOf(board.id);
    final shown = [
      for (final list in board.lists)
        [
          for (final id in list.cardIds)
            if (filter.matches(session.card(id))) id,
        ],
    ];
    final boardTheme = _boardThemeOf(theme);
    final margin = phone ? 12.0 : theme.margin;
    final columns = UnaTheme(
      data: boardTheme,
      child: UnaBoard<String>(
        controller: _controller,
        scrollController: _scroll,
        padding: EdgeInsets.fromLTRB(margin, phone ? 8 : 14, margin, margin),
        columns: [
          for (final (i, list) in board.lists.indexed)
            UnaBoardColumn<String>(
              id: list.id,
              label: list.title,
              items: shown[i],
              trailing: _ListMenu(board: board, list: list),
              footer: _AddCard(boardId: board.id, listId: list.id),
              empty: filter.isEmpty
                  ? null
                  : Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No cards match the filters',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.caption,
                      ),
                    ),
            ),
        ],
        itemId: (id) => id,
        itemSemanticLabel: (id) => session.card(id).title,
        itemBuilder: (context, id, details) => CardTile(
          boardId: board.id,
          card: session.card(id),
          dragging: details.dragging,
        ),
        onMove: (move) => _onMove(move, shown),
      ),
    );
    if (!phone) return columns;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ListStrip(
          board: board,
          current: _current.clamp(0, math.max(0, board.lists.length - 1)),
          counts: [for (final s in shown) s.length],
          onSelected: (i) {
            setState(() => _current = i);
            _controller.showColumn(board.lists[i].id);
          },
        ),
        Expanded(child: columns),
      ],
    );
  }
}

/// A phone's row of the board's lists, the one in view marked.
class _ListStrip extends StatelessWidget {
  const _ListStrip({
    required this.board,
    required this.current,
    required this.counts,
    required this.onSelected,
  });

  final TeamBoard board;
  final int current;
  final List<int> counts;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        itemCount: board.lists.length + 1,
        separatorBuilder: (context, i) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          if (i == board.lists.length) {
            return UnaIconButton(
              size: UnaButtonSize.sm,
              style: _barButtonStyle(),
              icon: const PhosphorIcon(PhosphorIconsRegular.plus),
              semanticLabel: 'Add a list',
              onPressed: () => showAddListDialog(context, board.id),
            );
          }
          final selected = i == current;
          return UnaButton(
            size: UnaButtonSize.sm,
            style: selected
                ? UnaButtonTheme(
                    backgroundColor: theme.colorScheme.card,
                    hoverBackgroundColor: theme.colorScheme.card,
                    foregroundColor: theme.colorScheme.foreground,
                    hoverForegroundColor: theme.colorScheme.foreground,
                  )
                : _barButtonStyle(),
            onPressed: () => onSelected(i),
            child: Text('${board.lists[i].title}  ${counts[i]}'),
          );
        },
      ),
    );
  }
}

/// A list's "…" menu: add a card, move the list, sort it, archive it.
class _ListMenu extends StatelessWidget {
  const _ListMenu({required this.board, required this.list});

  final TeamBoard board;
  final TeamList list;

  @override
  Widget build(BuildContext context) {
    final session = context.cowork;
    final index = board.lists.indexOf(list);
    return UnaDropdownMenu(
      items: [
        UnaMenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.pencilSimple),
          onPressed: () => _rename(context),
          child: const Text('Rename list'),
        ),
        UnaMenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.sortAscending),
          onPressed: () => session.sortListByDue(board.id, list.id),
          child: const Text('Sort by due date'),
        ),
        UnaMenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.arrowLeft),
          enabled: index > 0,
          onPressed: () => session.moveList(board.id, list.id, -1),
          child: const Text('Move left'),
        ),
        UnaMenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.arrowRight),
          enabled: index < board.lists.length - 1,
          onPressed: () => session.moveList(board.id, list.id, 1),
          child: const Text('Move right'),
        ),
        const UnaMenuDivider(),
        UnaMenuItem(
          leading: const PhosphorIcon(PhosphorIconsRegular.archive),
          destructive: true,
          onPressed: () {
            session.archiveList(board.id, list.id);
            showCoworkToast(context, '"${list.title}" archived');
          },
          child: const Text('Archive list'),
        ),
      ],
      builder: (context, controller, _) => UnaIconButton.ghost(
        size: UnaButtonSize.sm,
        icon: const PhosphorIcon(PhosphorIconsBold.dotsThree),
        semanticLabel: '${list.title} menu',
        onPressed: controller.toggle,
      ),
    );
  }

  Future<void> _rename(BuildContext context) async {
    final session = context.cowork;
    final controller = TextEditingController(text: list.title);
    final name = await showUnaDialog<String>(
      context: context,
      builder: (context) => UnaDialog(
        title: const Text('Rename list'),
        style: const UnaDialogTheme(constraints: BoxConstraints(maxWidth: 400)),
        actions: [
          UnaButton.outline(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          UnaButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
        child: UnaTextField(
          controller: controller,
          autofocus: true,
          onSubmitted: (text) => Navigator.of(context).pop(text),
        ),
      ),
    );
    controller.dispose();
    if (name != null) session.renameList(board.id, list.id, name);
  }
}

/// "Add a card" under a list, which becomes a field to write it in.
class _AddCard extends StatefulWidget {
  const _AddCard({required this.boardId, required this.listId});

  final String boardId;
  final String listId;

  @override
  State<_AddCard> createState() => _AddCardState();
}

class _AddCardState extends State<_AddCard> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  var _open = false;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add() {
    if (_text.text.trim().isEmpty) return;
    context.cowork.addCard(widget.boardId, widget.listId, _text.text);
    _text.clear();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    if (!_open) {
      return UnaButton.ghost(
        expands: true,
        size: UnaButtonSize.sm,
        style: UnaButtonTheme(
          mainAxisAlignment: MainAxisAlignment.start,
          foregroundColor: scheme.mutedForeground,
        ),
        leading: const PhosphorIcon(PhosphorIconsRegular.plus),
        onPressed: () {
          setState(() => _open = true);
          _focus.requestFocus();
        },
        child: const Text('Add a card', textAlign: TextAlign.start),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UnaTextField(
          controller: _text,
          focusNode: _focus,
          autofocus: true,
          placeholder: const Text('Enter a title for this card…'),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _add(),
        ),
        const Gap.sm(),
        Row(
          children: [
            UnaButton(
              size: UnaButtonSize.sm,
              onPressed: _add,
              child: const Text('Add card'),
            ),
            const Gap.xs(),
            UnaIconButton.ghost(
              size: UnaButtonSize.sm,
              icon: const PhosphorIcon(PhosphorIconsRegular.x),
              semanticLabel: 'Cancel',
              onPressed: () => setState(() => _open = false),
            ),
          ],
        ),
      ],
    );
  }
}

/// Asks for a list's name and adds it at the end of the board.
Future<void> showAddListDialog(BuildContext context, String boardId) async {
  final session = context.cowork;
  final controller = TextEditingController();
  final name = await showUnaDialog<String>(
    context: context,
    builder: (context) => UnaDialog(
      title: const Text('Add a list'),
      style: const UnaDialogTheme(constraints: BoxConstraints(maxWidth: 400)),
      actions: [
        UnaButton.outline(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        UnaButton(
          onPressed: () => Navigator.of(context).pop(controller.text),
          child: const Text('Add list'),
        ),
      ],
      child: UnaTextField(
        controller: controller,
        autofocus: true,
        placeholder: const Text('Enter list title…'),
        onSubmitted: (text) => Navigator.of(context).pop(text),
      ),
    ),
  );
  controller.dispose();
  if (name != null && name.trim().isNotEmpty) {
    session.addList(boardId, name);
  }
}

/// Invites people to a board.
Future<void> showShareDialog(BuildContext context, TeamBoard board) {
  return showUnaDialog<void>(
    context: context,
    builder: (context) => _ShareDialog(board: board),
  );
}

class _ShareDialog extends StatefulWidget {
  const _ShareDialog({required this.board});

  final TeamBoard board;

  @override
  State<_ShareDialog> createState() => _ShareDialogState();
}

class _ShareDialogState extends State<_ShareDialog> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final board = widget.board;
    return UnaDialog(
      title: const Text('Share board'),
      description: Text(board.title),
      style: const UnaDialogTheme(constraints: BoxConstraints(maxWidth: 500)),
      child: UnaColumn(
        gap: GapSize.md,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: UnaTextField(
                  controller: _email,
                  placeholder: const Text('Email address or name'),
                ),
              ),
              const Gap.sm(),
              UnaButton(
                onPressed: () {
                  final who = _email.text.trim();
                  if (who.isEmpty) return;
                  Navigator.of(context).pop();
                  showCoworkToast(
                    context,
                    'Invitation sent',
                    description: who,
                    variant: UnaToastVariant.success,
                  );
                },
                child: const Text('Share'),
              ),
            ],
          ),
          Pressable(
            onPressed: () => showCoworkToast(
              context,
              'Link copied',
              description: 'cowork.una.app/invite/${board.id}',
            ),
            semanticLabel: 'Copy the invite link',
            builder: (context, states) => AnimatedFill(
              color: states.contains(WidgetState.hovered)
                  ? theme.colorScheme.muted
                  : const Color(0x00000000),
              borderRadius: theme.radii.lg,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    UnaIconTile(
                      icon: const PhosphorIcon(PhosphorIconsRegular.link),
                    ),
                    const Gap.md(),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Share this board with a link',
                            style: theme.textTheme.small,
                          ),
                          Text('Copy link', style: theme.textTheme.caption),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Text(
            'Board members',
            style: theme.textTheme.small.copyWith(fontWeight: FontWeight.w700),
          ),
          for (final (i, id) in board.members.indexed)
            Row(
              children: [
                PersonAvatar(People.byId(id), size: 32, showOnline: true),
                const Gap.sm(),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        id == 'me'
                            ? '${People.byId(id).name} (you)'
                            : People.byId(id).name,
                        style: theme.textTheme.small,
                      ),
                      Text(
                        People.byId(id).handle,
                        style: theme.textTheme.caption,
                      ),
                    ],
                  ),
                ),
                UnaBadge.secondary(child: Text(i == 0 ? 'Admin' : 'Member')),
              ],
            ),
        ],
      ),
    );
  }
}
