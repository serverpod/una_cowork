import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_solidart/flutter_solidart.dart';
import 'package:una/una.dart';
import 'package:una_cowork/app_state.dart';
import 'package:una_cowork/data.dart';
import 'package:una_cowork/session.dart';
import 'package:una_cowork/widgets/card_detail.dart';
import 'package:una_cowork/widgets/pieces.dart';

/// A card as a board's list shows it: its cover, its labels, its title and
/// the badges under it — the due date, the checklist, comments,
/// attachments — with its members at the end.
///
/// A click or a tap opens the card; its "…" button in the top corner, or a
/// right click, opens its quick menu. A finger held on the card only lifts
/// it: the board owns the long press.
class CardTile extends StatelessWidget {
  const CardTile({
    required this.boardId,
    required this.card,
    this.dragging = false,
    super.key,
  });

  final String boardId;
  final TaskCard card;

  /// Whether this is the copy that follows the pointer.
  final bool dragging;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius =
        theme.boardTheme.itemBorderRadius ?? BorderRadius.circular(12);
    final covers = showCoversProvider.of(context);
    final menu = _CardMenuButton.metricsOf(theme);
    return SignalBuilder(
      builder: (context, _) {
        final showCover = covers.value && card.cover != null;
        final tile = Card(
          onTap: dragging ? null : () => openCard(context, boardId, card.id),
          semanticLabel: card.title,
          style: const CardTheme(padding: EdgeInsets.zero),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showCover)
                ClipRRect(
                  borderRadius: BorderRadius.only(
                    topLeft: radius.topLeft,
                    topRight: radius.topRight,
                  ),
                  child: AspectRatio(
                    aspectRatio: 2.1,
                    child: RevealImage.asset(
                      card.cover!,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ConstrainedBox(
                // Room for the "…" button on a card that is one short line.
                constraints: BoxConstraints(minHeight: menu.minBodyHeight),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: CardTileBody(card: card, headerEndInset: menu.inset),
                ),
              ),
            ],
          ),
        );
        // The button lies over the card rather than in it: inside, the
        // card's semantic label would swallow it, and its press would be
        // the card's. Below the cover, beside the labels or the title.
        final stacked = Stack(
          children: [
            tile,
            Positioned.fill(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showCover)
                    const AspectRatio(aspectRatio: 2.1, child: SizedBox()),
                  Padding(
                    padding: EdgeInsetsDirectional.only(
                      top: menu.offset,
                      end: menu.offset,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.topEnd,
                      heightFactor: 1,
                      child: _CardMenuButton(
                        boardId: boardId,
                        card: card,
                        dragging: dragging,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
        if (dragging) return stacked;
        // A right click still opens the menu where the pointer is. Only a
        // mouse: a finger's press and hold belongs to the board, and the
        // region would open the menu on touch the moment a finger came
        // down, while the board was lifting the card.
        return ContextMenuRegion(
          supportedDevices: const {PointerDeviceKind.mouse},
          longPressEnabled: false,
          tapEnabled: false,
          items: cardMenuItems(context, boardId, card.id),
          child: stacked,
        );
      },
    );
  }
}

/// A card's "…" button: quiet until hovered, and the way to the card's
/// quick menu on a phone, where holding the card lifts it.
class _CardMenuButton extends StatelessWidget {
  const _CardMenuButton({
    required this.boardId,
    required this.card,
    required this.dragging,
  });

  final String boardId;
  final TaskCard card;
  final bool dragging;

  /// Where the button sits: a small one 4 in from the corner on a desktop,
  /// a full touch target in the corner itself on a phone.
  static ({double offset, double inset, double minBodyHeight}) metricsOf(
    ThemeData theme,
  ) {
    final phone = theme.isPhone;
    final style = theme.style;
    final offset = phone ? 0.0 : 4.0;
    final extent = phone ? style.iconButtonSize : style.iconButtonSizeSm;
    final icon = phone ? style.iconButtonIconSize : style.iconButtonIconSizeSm;
    // The labels and the title stop 4 short of the glyph; the body is
    // padded 12 at the end already.
    final inset = math.max(0.0, offset + extent / 2 + icon / 2 + 4 - 12);
    return (offset: offset, inset: inset, minBodyHeight: offset + extent);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget button(VoidCallback onPressed, {VoidCallback? onLongPress}) =>
        IconButton.ghost(
          size: theme.isPhone ? ButtonSize.regular : ButtonSize.sm,
          style: ButtonTheme(foregroundColor: scheme.mutedForeground),
          icon: const PhosphorIcon(PhosphorIconsRegular.dotsThree),
          semanticLabel: 'More actions for ${card.title}',
          onPressed: onPressed,
          onLongPress: onLongPress,
        );
    // The lifted copy is a picture of the card: the same button, inert.
    if (dragging) return button(() {});
    return DropdownMenu(
      items: cardMenuItems(context, boardId, card.id),
      builder: (context, controller, _) => button(
        controller.toggle,
        // A finger held on the button opens the menu too, rather than
        // lifting the card from under it.
        onLongPress: controller.open,
      ),
    );
  }
}

/// A card's labels, title and badges, without its surface: the board's
/// tile and the table's preview share it.
class CardTileBody extends StatelessWidget {
  const CardTileBody({required this.card, this.headerEndInset = 0, super.key});

  final TaskCard card;

  /// How far the labels and the title stop short of the end, to leave the
  /// corner to a button laid over it.
  final double headerEndInset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final badges = cardBadges(context, card);
    final members = [for (final id in card.members) People.byId(id)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(end: headerEndInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (card.labels.isNotEmpty) ...[
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final id in card.labels) LabelPill(Labels.byId(id)),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              Text(
                card.title,
                style: theme.textTheme.small.copyWith(
                  color: scheme.foreground,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        if (badges.isNotEmpty || members.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: badges,
                ),
              ),
              if (members.isNotEmpty) ...[
                const SizedBox(width: 6),
                AvatarStack(members, size: 22, max: 3),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// The badges under a card's title.
List<Widget> cardBadges(BuildContext context, TaskCard card) {
  final status = dueStatusOf(card);
  final due = dueColors(context, status);
  return [
    if (card.due != null)
      CardBadge(
        icon: card.dueDone
            ? PhosphorIconsBold.checkSquare
            : PhosphorIconsRegular.clock,
        text: shortDate(card.due!),
        fill: due?.fill,
        ink: due?.ink,
        semanticLabel: switch (status) {
          DueStatus.done => 'Done, was due ${shortDate(card.due!)}',
          DueStatus.overdue => 'Overdue since ${shortDate(card.due!)}',
          _ => 'Due ${shortDate(card.due!)}',
        },
      ),
    if (card.description.isNotEmpty)
      const CardBadge(
        icon: PhosphorIconsRegular.textAlignLeft,
        semanticLabel: 'Has a description',
      ),
    if (card.watching)
      const CardBadge(
        icon: PhosphorIconsRegular.eye,
        semanticLabel: 'You are watching this card',
      ),
    if (card.comments.isNotEmpty)
      CardBadge(
        icon: PhosphorIconsRegular.chatCircle,
        text: '${card.comments.length}',
        semanticLabel: '${card.comments.length} comments',
      ),
    if (card.attachments.isNotEmpty)
      CardBadge(
        icon: PhosphorIconsRegular.paperclip,
        text: '${card.attachments.length}',
        semanticLabel: '${card.attachments.length} attachments',
      ),
    if (card.checkTotal > 0) _ChecklistBadge(card: card),
  ];
}

class _ChecklistBadge extends StatelessWidget {
  const _ChecklistBadge({required this.card});

  final TaskCard card;

  @override
  Widget build(BuildContext context) {
    final complete = card.checkDone == card.checkTotal;
    final colors = complete ? dueColors(context, DueStatus.done) : null;
    return CardBadge(
      icon: PhosphorIconsRegular.checkSquareOffset,
      text: '${card.checkDone}/${card.checkTotal}',
      fill: colors?.fill,
      ink: colors?.ink,
      semanticLabel: '${card.checkDone} of ${card.checkTotal} items done',
    );
  }
}

/// The quick menu of a card: open it, move it, label it, copy or archive
/// it. A right click on a card shows it, and so does a card's "…" button.
List<Widget> cardMenuItems(
  BuildContext context,
  String boardId,
  String cardId,
) {
  final session = context.cowork;
  final location = session.locate(cardId);
  if (location == null) return const [];
  final (board, current) = location;
  final card = session.card(cardId);
  return [
    MenuItem(
      leading: const PhosphorIcon(PhosphorIconsRegular.arrowSquareOut),
      onPressed: () => openCard(context, boardId, cardId),
      child: const Text('Open card'),
    ),
    MenuItem(
      leading: const PhosphorIcon(PhosphorIconsRegular.arrowRight),
      items: [
        for (final list in board.lists)
          MenuItem(
            enabled: list.id != current.id,
            onPressed: () {
              session.moveCard(boardId, cardId, toListId: list.id);
              showCoworkToast(context, 'Moved to ${list.title}');
            },
            child: Text(list.title),
          ),
      ],
      child: const Text('Move to'),
    ),
    MenuItem(
      leading: const PhosphorIcon(PhosphorIconsRegular.tag),
      items: [
        for (final label in Labels.all)
          MenuCheckboxItem(
            checked: card.labels.contains(label.id),
            onChanged: (_) => session.toggleLabel(cardId, label.id),
            closeOnTap: false,
            trailing: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: label.color,
                shape: BoxShape.circle,
              ),
            ),
            child: Text(label.name),
          ),
      ],
      child: const Text('Labels'),
    ),
    MenuItem(
      leading: PhosphorIcon(
        card.members.contains('me')
            ? PhosphorIconsRegular.userMinus
            : PhosphorIconsRegular.userPlus,
      ),
      onPressed: () => session.toggleMember(cardId, 'me'),
      child: Text(card.members.contains('me') ? 'Leave' : 'Join'),
    ),
    MenuItem(
      leading: const PhosphorIcon(PhosphorIconsRegular.copy),
      onPressed: () {
        session.copyCard(cardId);
        showCoworkToast(context, 'Card copied');
      },
      child: const Text('Copy'),
    ),
    const MenuDivider(),
    MenuItem(
      leading: const PhosphorIcon(PhosphorIconsRegular.archive),
      destructive: true,
      onPressed: () => archiveWithUndo(context, boardId, current.id, cardId),
      child: const Text('Archive'),
    ),
  ];
}

/// Archives a card and offers to bring it back.
void archiveWithUndo(
  BuildContext context,
  String boardId,
  String listId,
  String cardId,
) {
  final session = context.cowork;
  final title = session.card(cardId).title;
  session.archiveCard(cardId);
  showCoworkToast(
    context,
    'Card archived',
    description: title,
    actionLabel: 'Undo',
    onAction: () => session.restoreCard(boardId, listId, cardId),
  );
}
