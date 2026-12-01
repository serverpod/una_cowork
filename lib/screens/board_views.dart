import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:una/una.dart';
import 'package:una_cowork/data.dart';
import 'package:una_cowork/session.dart';
import 'package:una_cowork/widgets/card_detail.dart';
import 'package:una_cowork/widgets/pieces.dart';

/// The cards a view shows: the board's, through its filter.
List<(TeamList, TaskCard)> _visibleCards(
  BuildContext context,
  TeamBoard board,
) {
  final session = context.cowork;
  final filter = session.filterOf(board.id);
  return [
    for (final entry in session.cardsOn(board.id))
      if (filter.matches(entry.$2)) entry,
  ];
}

/// A page under the board's bar for the views that are not the board: on
/// the page's own background, a card wide.
class _ViewPage extends StatelessWidget {
  const _ViewPage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        theme.margin,
        theme.isPhone ? 12 : 20,
        theme.margin,
        theme.margin + MediaQuery.paddingOf(context).bottom,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: child,
        ),
      ),
    );
  }
}

// ---- Table -------------------------------------------------------------------

/// Every card on the board as a row: its list, labels, members, due date
/// and checklist, sorted by any column. A phone gets the cards grouped by
/// list instead.
class BoardTable extends StatefulWidget {
  const BoardTable({required this.board, super.key});

  final TeamBoard board;

  @override
  State<BoardTable> createState() => _BoardTableState();
}

typedef _Row = (TeamList, TaskCard);

class _BoardTableState extends State<BoardTable> {
  final _controller = UnaDataTableController<_Row>(rows: const []);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final rows = _visibleCards(context, widget.board);
    if (theme.isPhone) return _PhoneTable(board: widget.board, rows: rows);
    _controller.rows = rows;
    final rowHeight = 60.0;
    return _ViewPage(
      child: UnaCard(
        style: const UnaCardTheme(
          padding: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
        ),
        child: UnaDataTable<_Row>(
          controller: _controller,
          keyOf: (row) => row.$2.id,
          rowHeight: rowHeight,
          height: rowHeight * math.max(rows.length, 3) + 48,
          showPagination: false,
          onRowTap: (row) => openCard(context, widget.board.id, row.$2.id),
          emptyBuilder: (context) => const UnaEmpty(
            icon: PhosphorIcon(PhosphorIconsRegular.funnelSimple),
            title: Text('No cards match the filters'),
          ),
          columns: [
            UnaDataTableColumn(
              id: 'card',
              header: 'Card',
              extent: const FractionalTableSpanExtent(.32),
              compare: (a, b) => a.$2.title.compareTo(b.$2.title),
              cellBuilder: (context, row) => Row(
                children: [
                  if (row.$2.cover != null) ...[
                    ClipRRect(
                      borderRadius: theme.radii.sm,
                      child: UnaRevealImage.asset(
                        row.$2.cover!,
                        width: 40,
                        height: 30,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const Gap.sm(),
                  ],
                  Expanded(
                    child: Text(
                      row.$2.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.small.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            UnaDataTableColumn(
              id: 'list',
              header: 'List',
              extent: const FixedTableSpanExtent(140),
              compare: (a, b) => widget.board.lists
                  .indexOf(a.$1)
                  .compareTo(widget.board.lists.indexOf(b.$1)),
              cellBuilder: (context, row) => UnaBadge.secondary(
                child: Text(row.$1.title),
              ),
            ),
            UnaDataTableColumn(
              id: 'labels',
              header: 'Labels',
              extent: const FixedTableSpanExtent(220),
              cellBuilder: (context, row) => ClipRect(
                child: Wrap(
                  spacing: 4,
                  clipBehavior: Clip.hardEdge,
                  children: [
                    for (final id in row.$2.labels.take(2))
                      LabelPill(Labels.byId(id)),
                  ],
                ),
              ),
            ),
            UnaDataTableColumn(
              id: 'members',
              header: 'Members',
              extent: const FixedTableSpanExtent(120),
              cellBuilder: (context, row) => AvatarStack([
                for (final id in row.$2.members) People.byId(id),
              ], size: 24),
            ),
            UnaDataTableColumn(
              id: 'due',
              header: 'Due',
              extent: const FixedTableSpanExtent(132),
              compare: (a, b) => (a.$2.due ?? DateTime(9999)).compareTo(
                b.$2.due ?? DateTime(9999),
              ),
              cellBuilder: (context, row) {
                final card = row.$2;
                if (card.due == null) {
                  return Text('—', style: theme.textTheme.muted);
                }
                final colors = dueColors(context, dueStatusOf(card));
                return CardBadge(
                  icon: PhosphorIconsRegular.clock,
                  text: shortDate(card.due!),
                  fill: colors?.fill,
                  ink: colors?.ink,
                );
              },
            ),
            UnaDataTableColumn(
              id: 'progress',
              header: 'Checklist',
              extent: const FixedTableSpanExtent(150),
              compare: (a, b) => _share(a.$2).compareTo(_share(b.$2)),
              cellBuilder: (context, row) {
                final card = row.$2;
                if (card.checkTotal == 0) {
                  return Text('—', style: theme.textTheme.muted);
                }
                return Row(
                  children: [
                    Expanded(
                      child: UnaProgressBar(
                        value: _share(card),
                        color: card.checkDone == card.checkTotal
                            ? const Color(0xFF16A34A)
                            : null,
                      ),
                    ),
                    const Gap.sm(),
                    Text(
                      '${card.checkDone}/${card.checkTotal}',
                      style: theme.textTheme.caption,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  static double _share(TaskCard card) =>
      card.checkTotal == 0 ? -1 : card.checkDone / card.checkTotal;
}

class _PhoneTable extends StatelessWidget {
  const _PhoneTable({required this.board, required this.rows});

  final TeamBoard board;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return const Center(
        child: UnaEmpty(
          icon: PhosphorIcon(PhosphorIconsRegular.funnelSimple),
          title: Text('No cards match the filters'),
        ),
      );
    }
    return _ViewPage(
      child: UnaColumn(
        gap: GapSize.lg,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final list in board.lists)
            if (rows.any((r) => r.$1 == list))
              UnaListSection(
                header: Text(list.title),
                children: [
                  for (final (l, card) in rows)
                    if (l == list)
                      UnaListTile(
                        title: Text(card.title),
                        subtitle: card.due == null
                            ? null
                            : Text('Due ${shortDate(card.due!)}'),
                        trailing: AvatarStack(
                          [
                            for (final id in card.members) People.byId(id),
                          ],
                          size: 22,
                          max: 2,
                        ),
                        onTap: () => openCard(context, board.id, card.id),
                      ),
                ],
              ),
        ],
      ),
    );
  }
}

// ---- Calendar --------------------------------------------------------------

/// The cards with due dates on a month: a grid on a desktop, an agenda
/// on a phone.
class BoardCalendar extends StatefulWidget {
  const BoardCalendar({required this.board, super.key});

  final TeamBoard board;

  @override
  State<BoardCalendar> createState() => _BoardCalendarState();
}

class _BoardCalendarState extends State<BoardCalendar> {
  late DateTime _month = DateTime(today.year, today.month);

  void _shift(int months) => setState(
    () => _month = DateTime(_month.year, _month.month + months),
  );

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final cards = [
      for (final (_, card) in _visibleCards(context, widget.board))
        if (card.due != null) card,
    ];
    final header = Row(
      children: [
        Expanded(
          child: Text(
            '${monthName(_month.month)} ${_month.year}',
            style: theme.textTheme.h4.copyWith(color: scheme.foreground),
          ),
        ),
        UnaButton.outline(
          size: UnaButtonSize.sm,
          onPressed: () => setState(
            () => _month = DateTime(today.year, today.month),
          ),
          child: const Text('Today'),
        ),
        const Gap.sm(),
        UnaIconButton.outline(
          size: UnaButtonSize.sm,
          icon: const PhosphorIcon(PhosphorIconsRegular.caretLeft),
          semanticLabel: 'Previous month',
          onPressed: () => _shift(-1),
        ),
        const Gap.xs(),
        UnaIconButton.outline(
          size: UnaButtonSize.sm,
          icon: const PhosphorIcon(PhosphorIconsRegular.caretRight),
          semanticLabel: 'Next month',
          onPressed: () => _shift(1),
        ),
      ],
    );
    if (theme.isPhone) {
      final inMonth =
          cards
              .where(
                (c) =>
                    c.due!.year == _month.year && c.due!.month == _month.month,
              )
              .toList()
            ..sort((a, b) => a.due!.compareTo(b.due!));
      final days = <DateTime, List<TaskCard>>{};
      for (final card in inMonth) {
        (days[card.due!] ??= []).add(card);
      }
      return _ViewPage(
        child: UnaCard(
          child: UnaColumn(
            gap: GapSize.md,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              if (days.isEmpty)
                const UnaEmpty(
                  icon: PhosphorIcon(PhosphorIconsRegular.calendarBlank),
                  title: Text('Nothing due this month'),
                )
              else
                for (final MapEntry(key: day, value: list) in days.entries)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _DayNumber(day: day),
                      const Gap.md(),
                      Expanded(
                        child: Column(
                          children: [
                            for (final card in list)
                              _CalendarChip(
                                boardId: widget.board.id,
                                card: card,
                                large: true,
                              ),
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
    final first = DateTime(_month.year, _month.month);
    final lead = first.weekday - 1;
    final daysIn = DateTime(_month.year, _month.month + 1, 0).day;
    final weeks = ((lead + daysIn) / 7).ceil();
    return _ViewPage(
      child: UnaCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            const Gap.md(),
            Row(
              children: [
                for (var d = 1; d <= 7; d++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8, bottom: 6),
                      child: Text(
                        weekdayShort(d).toUpperCase(),
                        style: theme.textTheme.caption.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: .6,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: scheme.border),
                borderRadius: theme.radii.lg,
              ),
              child: ClipRRect(
                borderRadius: theme.radii.lg,
                child: Column(
                  children: [
                    for (var w = 0; w < weeks; w++)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var d = 0; d < 7; d++)
                            Expanded(
                              child: _DayCell(
                                date: first.add(
                                  Duration(days: w * 7 + d - lead),
                                ),
                                month: _month.month,
                                cards: [
                                  for (final card in cards)
                                    if (sameDay(
                                      card.due,
                                      first.add(
                                        Duration(days: w * 7 + d - lead),
                                      ),
                                    ))
                                      card,
                                ],
                                boardId: widget.board.id,
                                lastRow: w == weeks - 1,
                                lastColumn: d == 6,
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayNumber extends StatelessWidget {
  const _DayNumber({required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final isToday = sameDay(day, today);
    return SizedBox(
      width: 44,
      child: Column(
        children: [
          Text(
            weekdayShort(day.weekday).toUpperCase(),
            style: theme.textTheme.caption.copyWith(
              fontWeight: FontWeight.w700,
              color: isToday ? scheme.tint : null,
            ),
          ),
          Text(
            '${day.day}',
            style: theme.textTheme.h4.copyWith(
              color: isToday ? scheme.tint : scheme.foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.month,
    required this.cards,
    required this.boardId,
    required this.lastRow,
    required this.lastColumn,
  });

  final DateTime date;
  final int month;
  final List<TaskCard> cards;
  final String boardId;
  final bool lastRow;
  final bool lastColumn;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final outside = date.month != month;
    final isToday = sameDay(date, today);
    final side = BorderSide(color: scheme.border);
    return Container(
      height: 118,
      decoration: BoxDecoration(
        color: outside
            ? scheme.muted.withValues(alpha: scheme.muted.a * .6)
            : null,
        border: Border(
          right: lastColumn ? BorderSide.none : side,
          bottom: lastRow ? BorderSide.none : side,
        ),
      ),
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: isToday
                  ? BoxDecoration(color: scheme.primary, shape: BoxShape.circle)
                  : null,
              child: Text(
                '${date.day}',
                style: theme.textTheme.caption.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isToday
                      ? scheme.primaryForeground
                      : outside
                      ? scheme.mutedForeground
                      : scheme.foreground,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          for (final card in cards.take(2))
            _CalendarChip(boardId: boardId, card: card),
          if (cards.length > 2)
            Text(
              '+${cards.length - 2} more',
              style: theme.textTheme.caption.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

class _CalendarChip extends StatelessWidget {
  const _CalendarChip({
    required this.boardId,
    required this.card,
    this.large = false,
  });

  final String boardId;
  final TaskCard card;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final color = card.labels.isEmpty
        ? scheme.tint
        : Labels.byId(card.labels.first).color;
    final done = card.dueDone;
    return Padding(
      padding: EdgeInsets.only(bottom: large ? 6 : 3),
      child: Pressable(
        onPressed: () => openCard(context, boardId, card.id),
        semanticLabel: card.title,
        builder: (context, states) => AnimatedFill(
          color: color.withValues(
            alpha: states.contains(WidgetState.hovered) ? .26 : .15,
          ),
          borderRadius: theme.radii.sm,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 6,
              vertical: large ? 8 : 3,
            ),
            decoration: BoxDecoration(
              border: BorderDirectional(
                start: BorderSide(color: color, width: 3),
              ),
            ),
            child: Row(
              children: [
                if (done) ...[
                  const PhosphorIcon(
                    PhosphorIconsBold.check,
                    size: 11,
                    color: Color(0xFF16A34A),
                  ),
                  const SizedBox(width: 3),
                ],
                Expanded(
                  child: Text(
                    card.title,
                    maxLines: large ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        (large
                                ? theme.textTheme.small
                                : theme.textTheme.caption)
                            .copyWith(
                              color: scheme.foreground,
                              fontWeight: FontWeight.w600,
                              decoration: done
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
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

// ---- Dashboard ---------------------------------------------------------------

/// The board in numbers: totals, cards per list, labels, members and the
/// work done each week.
class BoardDashboard extends StatelessWidget {
  const BoardDashboard({required this.board, super.key});

  final TeamBoard board;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final session = context.cowork;
    final entries = _visibleCards(context, board);
    final cards = [for (final (_, c) in entries) c];
    final overdue = cards
        .where((c) => dueStatusOf(c) == DueStatus.overdue)
        .length;
    final soon = cards.where((c) {
      final d = c.due;
      if (d == null || c.dueDone) return false;
      final days = d.difference(today).inDays;
      return days >= 0 && days <= 7;
    }).length;
    final done = board.lists.isEmpty
        ? 0
        : session.list(board.id, board.lists.last.id).cardIds.length;
    final checkTotal = cards.fold(0, (s, c) => s + c.checkTotal);
    final checkDone = cards.fold(0, (s, c) => s + c.checkDone);

    final stats = [
      _Stat(
        icon: PhosphorIconsRegular.cardsThree,
        label: 'Cards',
        value: '${cards.length}',
        tone: theme.colorScheme.tint,
      ),
      _Stat(
        icon: PhosphorIconsRegular.checkCircle,
        label: 'In ${board.lists.isEmpty ? 'Done' : board.lists.last.title}',
        value: '$done',
        tone: const Color(0xFF16A34A),
      ),
      _Stat(
        icon: PhosphorIconsRegular.warningCircle,
        label: 'Overdue',
        value: '$overdue',
        tone: const Color(0xFFDC2626),
      ),
      _Stat(
        icon: PhosphorIconsRegular.clock,
        label: 'Due this week',
        value: '$soon',
        tone: const Color(0xFFD97706),
      ),
    ];

    final perList = UnaBarChart(
      direction: Axis.horizontal,
      showGrid: false,
      labels: [for (final l in board.lists) l.title],
      series: [
        UnaChartSeries(
          label: 'Cards',
          values: [
            for (final l in board.lists)
              entries.where((e) => e.$1 == l).length.toDouble(),
          ],
        ),
      ],
      semanticLabel: 'Cards per list',
    );

    final labelCounts = [
      for (final label in Labels.all)
        (label, cards.where((c) => c.labels.contains(label.id)).length),
    ].where((e) => e.$2 > 0).toList();
    final byLabel = [
      for (final (label, count) in labelCounts)
        UnaChartSegment(
          label: label.name,
          value: count.toDouble(),
          color: label.color,
        ),
    ];

    final people = [for (final id in board.members) People.byId(id)];
    final perMember = UnaBarChart(
      labels: [for (final p in people) p.firstName],
      series: [
        UnaChartSeries(
          label: 'Open',
          values: [
            for (final p in people)
              cards
                  .where((c) => c.members.contains(p.id) && !c.dueDone)
                  .length
                  .toDouble(),
          ],
        ),
        UnaChartSeries(
          label: 'Done',
          values: [
            for (final p in people)
              cards
                  .where((c) => c.members.contains(p.id) && c.dueDone)
                  .length
                  .toDouble(),
          ],
        ),
      ],
      stacked: true,
      semanticLabel: 'Cards per member',
    );

    // Cards finished over the last eight weeks: a gentle climb toward
    // launch, ending on this board's real count.
    final weekly = [
      3,
      5,
      4,
      7,
      6,
      9,
      8,
      math.max(done, 1),
    ].map((v) => v.toDouble()).toList();
    final velocity = UnaLineChart(
      labels: const ['W1', 'W2', 'W3', 'W4', 'W5', 'W6', 'W7', 'Now'],
      series: [
        UnaChartSeries(label: 'Completed', values: weekly),
        const UnaChartSeries(
          label: 'Added',
          values: [6, 4, 7, 5, 8, 6, 7, 5],
        ),
      ],
      area: true,
      semanticLabel: 'Cards completed and added each week',
    );

    final phone = theme.isPhone;
    Widget chartCard(
      String title,
      String description,
      Widget chart, {
      Widget? footer,
    }) => UnaCard(
      title: Text(title),
      description: Text(description),
      child: UnaColumn(
        gap: GapSize.md,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 220, child: chart),
          ?footer,
        ],
      ),
    );

    final checklistCard = UnaCard(
      title: const Text('Checklists'),
      description: Text('$checkDone of $checkTotal items done'),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 120,
            child: UnaProgressRing(
              value: checkTotal == 0 ? 0 : checkDone / checkTotal,
              semanticLabel: 'Checklist progress',
            ),
          ),
          const Gap.lg(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  checkTotal == 0
                      ? '—'
                      : '${(checkDone / checkTotal * 100).round()}%',
                  style: theme.textTheme.h2.copyWith(
                    color: theme.colorScheme.foreground,
                  ),
                ),
                Text(
                  'of every checklist item on the board is ticked off.',
                  style: theme.textTheme.muted,
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final grid = <Widget>[
      chartCard('Cards per list', 'Where the work is', perList),
      chartCard(
        'By label',
        '${cards.length} cards',
        UnaDonutChart(
          segments: byLabel,
          semanticLabel: 'Cards by label',
          center: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${labelCounts.length}', style: theme.textTheme.h3),
              Text('labels', style: theme.textTheme.caption),
            ],
          ),
        ),
        footer: UnaChartLegend(entries: byLabel),
      ),
      chartCard(
        'By member',
        'Open and done',
        perMember,
        footer: UnaChartLegend(entries: perMember.series),
      ),
      chartCard(
        'Velocity',
        'Cards completed and added per week',
        velocity,
        footer: UnaChartLegend(entries: velocity.series),
      ),
      checklistCard,
    ];

    return _ViewPage(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final columns = phone ? 1 : (width >= 980 ? 3 : 2);
          final statColumns = phone ? 2 : 4;
          final gap = theme.gap(GapSize.lg);
          Widget gridOf(List<Widget> items, int n) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i += n) ...[
                if (i > 0) SizedBox(height: gap),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var j = i; j < i + n; j++) ...[
                        if (j > i) SizedBox(width: gap),
                        Expanded(
                          child: j < items.length
                              ? items[j]
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              gridOf(stats, statColumns),
              SizedBox(height: gap),
              gridOf(grid, columns),
            ],
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.label,
    required this.value,
    required this.tone,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    return UnaCard(
      child: Row(
        children: [
          UnaIconTile(
            icon: PhosphorIcon(icon),
            backgroundColor: tone.withValues(alpha: .14),
            foregroundColor: tone,
          ),
          const Gap.md(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: theme.textTheme.h3.copyWith(
                    color: theme.colorScheme.foreground,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.muted,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
