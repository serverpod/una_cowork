import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:una/una.dart';
import 'package:una_cowork/data.dart';
import 'package:una_cowork/session.dart';
import 'package:una_cowork/widgets/card_tile.dart';
import 'package:una_cowork/widgets/pieces.dart';

/// Opens a card: a dialog on a desktop, a sheet that covers most of the
/// screen on a phone.
Future<void> openCard(BuildContext context, String boardId, String cardId) {
  final theme = UnaTheme.of(context);
  final detail = CardDetail(boardId: boardId, cardId: cardId);
  if (theme.isPhone) {
    return showUnaSheet<void>(
      context: context,
      builder: (context) => UnaSheet(
        detents: const [UnaSheetDetent.fraction(.94)],
        style: UnaSheetTheme(
          backgroundColor: theme.colorScheme.card,
          liquidGlass: LiquidGlassMode.never,
        ),
        child: detail,
      ),
    );
  }
  return showUnaDialog<void>(
    context: context,
    builder: (context) => UnaDialog(
      semanticLabel: 'Card',
      // A card is a page of reading and editing: on a solid surface, not
      // on glass over a busy board.
      style: UnaDialogTheme(
        constraints: const BoxConstraints(maxWidth: 860),
        padding: EdgeInsets.zero,
        backgroundColor: theme.colorScheme.card,
        liquidGlass: LiquidGlassMode.never,
      ),
      child: detail,
    ),
  );
}

/// A card, everything about it and everything to do with it.
class CardDetail extends StatefulWidget {
  const CardDetail({required this.boardId, required this.cardId, super.key});

  final String boardId;
  final String cardId;

  @override
  State<CardDetail> createState() => _CardDetailState();
}

class _CardDetailState extends State<CardDetail> {
  late final _title = TextEditingController(
    text: context.cowork.card(widget.cardId).title,
  );
  final _comment = TextEditingController();
  var _editingDescription = false;
  late final _description = TextEditingController(
    text: context.cowork.card(widget.cardId).description,
  );

  @override
  void dispose() {
    _title.dispose();
    _comment.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.cowork;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final card = session.maybeCard(widget.cardId);
        final location = session.locate(widget.cardId);
        if (card == null || location == null) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: UnaEmpty(
              icon: PhosphorIcon(PhosphorIconsRegular.archive),
              title: Text('This card is archived'),
            ),
          );
        }
        return _layout(context, card, location.$1, location.$2);
      },
    );
  }

  Widget _layout(
    BuildContext context,
    TaskCard card,
    TeamBoard board,
    TeamList list,
  ) {
    final theme = UnaTheme.of(context);
    final phone = theme.isPhone;
    final pad = phone ? 0.0 : 28.0;
    final main = UnaColumn(
      gap: GapSize.xl,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Meta(card: card, board: board),
        _Description(
          card: card,
          editing: _editingDescription,
          controller: _description,
          onEdit: () => setState(() => _editingDescription = true),
          onDone: (save) {
            if (save) {
              context.cowork.updateCard(
                card.copyWith(description: _description.text.trim()),
              );
            } else {
              _description.text = card.description;
            }
            setState(() => _editingDescription = false);
          },
        ),
        if (card.attachments.isNotEmpty) _Attachments(card: card),
        for (final checklist in card.checklists)
          _ChecklistSection(card: card, checklist: checklist),
        _Activity(card: card, comment: _comment),
      ],
    );
    final header = _Header(
      card: card,
      board: board,
      list: list,
      title: _title,
    );
    final actions = _SideActions(
      card: card,
      board: board,
      list: list,
      compact: phone,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (card.cover != null) _Cover(card: card, phone: phone),
        Padding(
          padding: EdgeInsets.fromLTRB(
            pad,
            card.cover == null ? (phone ? 4 : 28) : 20,
            phone ? pad : 56,
            0,
          ),
          child: header,
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(pad, 20, pad, pad + 8),
          child: phone
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [actions, const Gap.lg(), main],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: main),
                    const SizedBox(width: 28),
                    SizedBox(width: 188, child: actions),
                  ],
                ),
        ),
      ],
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.card, required this.phone});

  final TaskCard card;
  final bool phone;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final radius = phone ? BorderRadius.zero : theme.radii.xl;
    return Padding(
      padding: phone ? EdgeInsets.zero : const EdgeInsets.all(8),
      child: ClipRRect(
        borderRadius: phone ? theme.radii.lg : radius,
        child: SizedBox(
          height: phone ? 150 : 180,
          child: UnaRevealImage.asset(
            card.cover!,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.card,
    required this.board,
    required this.list,
    required this.title,
  });

  final TaskCard card;
  final TeamBoard board;
  final TeamList list;
  final TextEditingController title;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final session = context.cowork;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: PhosphorIcon(
            PhosphorIconsRegular.cardholder,
            size: 22,
            color: scheme.mutedForeground,
          ),
        ),
        const Gap.sm(),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              UnaTextField(
                controller: title,
                maxLines: null,
                style: theme.textTheme.h4.copyWith(color: scheme.foreground),
                decoration: const UnaDecoration(
                  color: Color(0x00000000),
                  border: UnaBorder.none,
                ),
                textInputAction: TextInputAction.done,
                onChanged: (text) {
                  if (text.trim().isEmpty) return;
                  session.updateCard(card.copyWith(title: text.trim()));
                },
              ),
              const SizedBox(height: 4),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: [
                  Text('in list', style: theme.textTheme.muted),
                  UnaSelect<String>(
                    size: ControlSize.sm,
                    value: list.id,
                    onChanged: (id) {
                      if (id == null || id == list.id) return;
                      session.moveCard(board.id, card.id, toListId: id);
                    },
                    options: [
                      for (final l in board.lists)
                        UnaSelectOption(value: l.id, child: Text(l.title)),
                    ],
                    selectedOptionBuilder: (context, id) => Text(
                      board.lists.firstWhere((l) => l.id == id).title,
                    ),
                  ),
                  Text('on ${board.title}', style: theme.textTheme.muted),
                  if (card.watching)
                    const UnaBadge.secondary(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PhosphorIcon(PhosphorIconsRegular.eye, size: 12),
                          SizedBox(width: 4),
                          Text('Watching'),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A small heading over a field of the card: "Members", "Labels".
class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: theme.textTheme.caption.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.card, required this.board});

  final TaskCard card;
  final TeamBoard board;

  @override
  Widget build(BuildContext context) {
    final session = context.cowork;
    final theme = UnaTheme.of(context);
    final status = dueStatusOf(card);
    final statusColors = dueColors(context, status);
    return Wrap(
      spacing: 24,
      runSpacing: 16,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _FieldLabel('Members'),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final id in card.members) ...[
                  UnaTooltip(
                    builder: (context) => Text(People.byId(id).name),
                    child: PersonAvatar(People.byId(id), size: 32),
                  ),
                  const SizedBox(width: 4),
                ],
                MembersMenu(card: card, board: board, round: true),
              ],
            ),
          ],
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _FieldLabel('Labels'),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final id in card.labels) LabelPill(Labels.byId(id)),
                LabelsMenu(card: card, round: true),
              ],
            ),
          ],
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _FieldLabel('Due date'),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (card.due != null) ...[
                  UnaCheckbox(
                    value: card.dueDone,
                    onChanged: (_) => session.toggleDueDone(card.id),
                  ),
                  const SizedBox(width: 8),
                ],
                UnaDatePicker(
                  value: card.due,
                  onChanged: (date) => session.setDue(card.id, date),
                  placeholder: const Text('Add a date'),
                  formatDate: longDate,
                  width: 180,
                ),
                if (statusColors != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: statusColors.fill,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      switch (status) {
                        DueStatus.done => 'Complete',
                        DueStatus.overdue => 'Overdue',
                        _ => 'Due soon',
                      },
                      style: theme.textTheme.caption.copyWith(
                        color: statusColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ],
    );
  }
}

/// A menu of the board's members, each checked when on the card.
class MembersMenu extends StatelessWidget {
  const MembersMenu({
    required this.card,
    required this.board,
    this.round = false,
    super.key,
  });

  final TaskCard card;
  final TeamBoard board;

  /// A round "+" rather than a labelled button.
  final bool round;

  @override
  Widget build(BuildContext context) {
    final session = context.cowork;
    final people = {...board.members, ...card.members};
    return UnaDropdownMenu(
      items: [
        const UnaMenuLabel(child: Text('Board members')),
        for (final id in people)
          UnaMenuCheckboxItem(
            value: card.members.contains(id),
            onChanged: (_) => session.toggleMember(card.id, id),
            closeOnTap: false,
            leading: PersonAvatar(People.byId(id), size: 22),
            child: Text(People.byId(id).name),
          ),
      ],
      builder: (context, controller, _) => round
          ? UnaIconButton.secondary(
              icon: const PhosphorIcon(PhosphorIconsRegular.plus),
              semanticLabel: 'Members',
              onPressed: controller.toggle,
            )
          : _SideButton(
              icon: PhosphorIconsRegular.user,
              label: 'Members',
              onPressed: controller.toggle,
            ),
    );
  }
}

/// A menu of every label, each checked when on the card.
class LabelsMenu extends StatelessWidget {
  const LabelsMenu({required this.card, this.round = false, super.key});

  final TaskCard card;
  final bool round;

  @override
  Widget build(BuildContext context) {
    final session = context.cowork;
    return UnaDropdownMenu(
      items: [
        const UnaMenuLabel(child: Text('Labels')),
        for (final label in Labels.all)
          UnaMenuCheckboxItem(
            value: card.labels.contains(label.id),
            onChanged: (_) => session.toggleLabel(card.id, label.id),
            closeOnTap: false,
            trailing: Container(
              width: 28,
              height: 10,
              decoration: BoxDecoration(
                color: label.color,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            child: Text(label.name),
          ),
      ],
      builder: (context, controller, _) => round
          ? UnaIconButton.secondary(
              size: UnaButtonSize.sm,
              icon: const PhosphorIcon(PhosphorIconsRegular.plus),
              semanticLabel: 'Labels',
              onPressed: controller.toggle,
            )
          : _SideButton(
              icon: PhosphorIconsRegular.tag,
              label: 'Labels',
              onPressed: controller.toggle,
            ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.icon,
    required this.title,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      children: [
        PhosphorIcon(icon, size: 20, color: scheme.mutedForeground),
        const Gap.sm(),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: theme.textTheme.p.copyWith(
                color: scheme.foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _Description extends StatelessWidget {
  const _Description({
    required this.card,
    required this.editing,
    required this.controller,
    required this.onEdit,
    required this.onDone,
  });

  final TaskCard card;
  final bool editing;
  final TextEditingController controller;
  final VoidCallback onEdit;
  final ValueChanged<bool> onDone;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle(
          icon: PhosphorIconsRegular.textAlignLeft,
          title: 'Description',
          trailing: editing || card.description.isEmpty
              ? null
              : UnaButton.secondary(
                  size: UnaButtonSize.sm,
                  onPressed: onEdit,
                  child: const Text('Edit'),
                ),
        ),
        const Gap.sm(),
        if (editing) ...[
          UnaTextarea(
            controller: controller,
            autofocus: true,
            placeholder: const Text('Add a more detailed description…'),
          ),
          const Gap.sm(),
          Row(
            children: [
              UnaButton(
                size: UnaButtonSize.sm,
                onPressed: () => onDone(true),
                child: const Text('Save'),
              ),
              const Gap.sm(),
              UnaButton.ghost(
                size: UnaButtonSize.sm,
                onPressed: () => onDone(false),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ] else if (card.description.isEmpty)
          Pressable(
            onPressed: onEdit,
            semanticLabel: 'Add a description',
            builder: (context, states) => AnimatedFill(
              color: states.contains(WidgetState.hovered)
                  ? scheme.secondary
                  : scheme.muted,
              borderRadius: theme.radii.lg,
              child: Container(
                height: 64,
                alignment: AlignmentDirectional.topStart,
                padding: const EdgeInsets.all(12),
                child: Text(
                  'Add a more detailed description…',
                  style: theme.textTheme.muted,
                ),
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 28),
            child: Text(
              card.description,
              style: theme.textTheme.small.copyWith(
                color: scheme.foreground,
                height: 1.55,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
      ],
    );
  }
}

class _Attachments extends StatelessWidget {
  const _Attachments({required this.card});

  final TaskCard card;

  static (IconData, Color) _kind(AttachmentKind kind) => switch (kind) {
    AttachmentKind.image => (PhosphorIconsFill.image, const Color(0xFF8B5CF6)),
    AttachmentKind.pdf => (PhosphorIconsFill.filePdf, const Color(0xFFEF4444)),
    AttachmentKind.doc => (PhosphorIconsFill.fileText, const Color(0xFF3B82F6)),
    AttachmentKind.sheet => (PhosphorIconsFill.table, const Color(0xFF16A34A)),
    AttachmentKind.link => (PhosphorIconsFill.link, const Color(0xFF64748B)),
    AttachmentKind.figma => (
      PhosphorIconsFill.figmaLogo,
      const Color(0xFFF24E1E),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle(
          icon: PhosphorIconsRegular.paperclip,
          title: 'Attachments',
        ),
        const Gap.sm(),
        for (final a in card.attachments)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Pressable(
              onPressed: () => showCoworkToast(
                context,
                a.name,
                description: 'Previews are not part of this demo.',
              ),
              semanticLabel: a.name,
              builder: (context, states) => AnimatedFill(
                color: states.contains(WidgetState.hovered)
                    ? scheme.muted
                    : const Color(0x00000000),
                borderRadius: theme.radii.lg,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: theme.radii.md,
                        child: SizedBox(
                          width: 64,
                          height: 44,
                          child: a.image != null
                              ? UnaRevealImage.asset(
                                  a.image!,
                                  fit: BoxFit.cover,
                                )
                              : ColoredBox(
                                  color: _kind(a.kind).$2.withValues(
                                    alpha: .14,
                                  ),
                                  child: Center(
                                    child: PhosphorIcon(
                                      _kind(a.kind).$1,
                                      color: _kind(a.kind).$2,
                                      size: 22,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      const Gap.md(),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              a.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.small.copyWith(
                                color: scheme.foreground,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (a.size != null)
                              Text(a.size!, style: theme.textTheme.caption),
                          ],
                        ),
                      ),
                      PhosphorIcon(
                        PhosphorIconsRegular.downloadSimple,
                        size: 16,
                        color: scheme.mutedForeground,
                      ),
                      const Gap.sm(),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ChecklistSection extends StatefulWidget {
  const _ChecklistSection({required this.card, required this.checklist});

  final TaskCard card;
  final Checklist checklist;

  @override
  State<_ChecklistSection> createState() => _ChecklistSectionState();
}

class _ChecklistSectionState extends State<_ChecklistSection> {
  final _item = TextEditingController();
  var _adding = false;

  @override
  void dispose() {
    _item.dispose();
    super.dispose();
  }

  void _add() {
    context.cowork.addChecklistItem(
      widget.card.id,
      widget.checklist.id,
      _item.text,
    );
    _item.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final list = widget.checklist;
    final session = context.cowork;
    final total = list.items.length;
    final share = total == 0 ? 0.0 : list.done / total;
    final complete = total > 0 && list.done == total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle(
          icon: PhosphorIconsRegular.checkSquareOffset,
          title: list.title,
          trailing: UnaButton.secondary(
            size: UnaButtonSize.sm,
            onPressed: () => session.removeChecklist(widget.card.id, list.id),
            child: const Text('Delete'),
          ),
        ),
        const Gap.sm(),
        Row(
          children: [
            SizedBox(
              width: 36,
              child: Text(
                '${(share * 100).round()}%',
                style: theme.textTheme.caption.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: UnaProgressBar(
                value: share,
                color: complete ? const Color(0xFF16A34A) : null,
                semanticLabel: '${list.title} progress',
              ),
            ),
          ],
        ),
        const Gap.sm(),
        for (final item in list.items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: UnaCheckbox(
              value: item.done,
              onChanged: (_) => session.toggleChecklistItem(
                widget.card.id,
                list.id,
                item.id,
              ),
              label: Text(
                item.text,
                style: theme.textTheme.small.copyWith(
                  color: item.done ? scheme.mutedForeground : scheme.foreground,
                  fontWeight: FontWeight.w400,
                  decoration: item.done ? TextDecoration.lineThrough : null,
                  decorationColor: scheme.mutedForeground,
                ),
              ),
            ),
          ),
        const Gap.sm(),
        if (_adding) ...[
          UnaTextField(
            controller: _item,
            autofocus: true,
            placeholder: const Text('Add an item'),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _add(),
          ),
          const Gap.sm(),
          Row(
            children: [
              UnaButton(
                size: UnaButtonSize.sm,
                onPressed: _add,
                child: const Text('Add'),
              ),
              const Gap.sm(),
              UnaButton.ghost(
                size: UnaButtonSize.sm,
                onPressed: () => setState(() => _adding = false),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ] else
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: UnaButton.secondary(
              size: UnaButtonSize.sm,
              onPressed: () => setState(() => _adding = true),
              child: const Text('Add an item'),
            ),
          ),
      ],
    );
  }
}

class _Activity extends StatelessWidget {
  const _Activity({required this.card, required this.comment});

  final TaskCard card;
  final TextEditingController comment;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final session = context.cowork;
    final entries = <(DateTime, Widget)>[
      for (final c in card.comments) (c.at, _CommentEntry(comment: c)),
      for (final a in session.activity(card.id))
        (
          a.at,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PersonAvatar(a.actor, size: 28),
              const Gap.sm(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: a.actor.name,
                          style: theme.textTheme.small.copyWith(
                            color: scheme.foreground,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextSpan(text: ' ${a.text}  '),
                        TextSpan(
                          text: ago(a.at),
                          style: TextStyle(color: scheme.mutedForeground),
                        ),
                      ],
                    ),
                    style: theme.textTheme.small.copyWith(
                      color: scheme.foreground,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    void send() {
      session.addComment(card.id, comment.text);
      comment.clear();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle(
          icon: PhosphorIconsRegular.listBullets,
          title: 'Activity',
        ),
        const Gap.md(),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PersonAvatar(People.me, size: 28),
            const Gap.sm(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UnaTextField(
                    controller: comment,
                    placeholder: const Text('Write a comment…'),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => send(),
                  ),
                  const Gap.sm(),
                  ListenableBuilder(
                    listenable: comment,
                    builder: (context, _) => UnaButton(
                      size: UnaButtonSize.sm,
                      onPressed: comment.text.trim().isEmpty ? null : send,
                      child: const Text('Save'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Gap.md(),
        for (final (_, entry) in entries)
          Padding(padding: const EdgeInsets.only(bottom: 14), child: entry),
      ],
    );
  }
}

class _CommentEntry extends StatelessWidget {
  const _CommentEntry({required this.comment});

  final Comment comment;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PersonAvatar(comment.author, size: 28),
        const Gap.sm(),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: comment.author.name,
                      style: theme.textTheme.small.copyWith(
                        color: scheme.foreground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextSpan(
                      text: '  ${ago(comment.at)}',
                      style: theme.textTheme.small.copyWith(
                        color: scheme.mutedForeground,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
                style: theme.textTheme.small.copyWith(color: scheme.foreground),
              ),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: scheme.card,
                  borderRadius: theme.radii.lg,
                  border: Border.all(color: scheme.border),
                ),
                child: Text(
                  comment.text,
                  style: theme.textTheme.small.copyWith(
                    color: scheme.foreground,
                    fontWeight: FontWeight.w400,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A button in the card's side column.
class _SideButton extends StatelessWidget {
  const _SideButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = UnaTheme.of(context).colorScheme;
    return UnaButton.secondary(
      expands: true,
      size: UnaButtonSize.sm,
      onPressed: onPressed,
      style: UnaButtonTheme(
        mainAxisAlignment: MainAxisAlignment.start,
        foregroundColor: destructive ? scheme.destructive : null,
        hoverForegroundColor: destructive ? scheme.destructive : null,
      ),
      leading: PhosphorIcon(icon),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.start,
      ),
    );
  }
}

class _SideActions extends StatelessWidget {
  const _SideActions({
    required this.card,
    required this.board,
    required this.list,
    required this.compact,
  });

  final TaskCard card;
  final TeamBoard board;
  final TeamList list;

  /// A phone's: one wrapped row of buttons above the card.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final session = context.cowork;
    final joined = card.members.contains('me');
    final add = <Widget>[
      _SideButton(
        icon: joined
            ? PhosphorIconsRegular.userMinus
            : PhosphorIconsRegular.userPlus,
        label: joined ? 'Leave' : 'Join',
        onPressed: () => session.toggleMember(card.id, 'me'),
      ),
      MembersMenu(card: card, board: board),
      LabelsMenu(card: card),
      _SideButton(
        icon: PhosphorIconsRegular.checkSquareOffset,
        label: 'Checklist',
        onPressed: () => session.addChecklist(
          card.id,
          card.checklists.isEmpty
              ? 'Checklist'
              : 'Checklist ${card.checklists.length + 1}',
        ),
      ),
      _SideButton(
        icon: PhosphorIconsRegular.paperclip,
        label: 'Attachment',
        onPressed: () {
          session.updateCard(
            card.copyWith(
              attachments: [
                ...card.attachments,
                Attachment(
                  'Notes ${card.attachments.length + 1}.pdf',
                  AttachmentKind.pdf,
                  size: '96 KB',
                ),
              ],
            ),
          );
          showCoworkToast(context, 'Attachment added');
        },
      ),
      _CoverMenu(card: card),
    ];
    final actions = <Widget>[
      _SideButton(
        icon: PhosphorIconsRegular.arrowRight,
        label: 'Move',
        onPressed: () => showMoveDialog(context, card.id),
      ),
      _SideButton(
        icon: PhosphorIconsRegular.copy,
        label: 'Copy',
        onPressed: () {
          session.copyCard(card.id);
          showCoworkToast(context, 'Card copied', description: card.title);
        },
      ),
      _SideButton(
        icon: card.watching ? PhosphorIconsFill.eye : PhosphorIconsRegular.eye,
        label: card.watching ? 'Watching' : 'Watch',
        onPressed: () =>
            session.updateCard(card.copyWith(watching: !card.watching)),
      ),
      _SideButton(
        icon: PhosphorIconsRegular.archive,
        label: 'Archive',
        destructive: true,
        onPressed: () {
          Navigator.of(context).maybePop();
          archiveWithUndo(context, board.id, list.id, card.id);
        },
      ),
    ];
    if (compact) {
      return Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final b in [...add, ...actions]) IntrinsicWidth(child: b),
        ],
      );
    }
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: theme.textTheme.caption.copyWith(fontWeight: FontWeight.w700),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading('Add to card'),
        for (final b in add)
          Padding(padding: const EdgeInsets.only(bottom: 6), child: b),
        const Gap.md(),
        heading('Actions'),
        for (final b in actions)
          Padding(padding: const EdgeInsets.only(bottom: 6), child: b),
      ],
    );
  }
}

class _CoverMenu extends StatefulWidget {
  const _CoverMenu({required this.card});

  final TaskCard card;

  @override
  State<_CoverMenu> createState() => _CoverMenuState();
}

class _CoverMenuState extends State<_CoverMenu> {
  final _popover = UnaPopoverController();

  @override
  void dispose() {
    _popover.dispose();
    super.dispose();
  }

  static const _covers = [
    'assets/images/cover_wireframes.webp',
    'assets/images/cover_sticky.webp',
    'assets/images/cover_desk.webp',
    'assets/images/cover_meeting.webp',
    'assets/images/cover_flow.webp',
    'assets/images/cover_cafe.webp',
    'assets/images/cover_jars.webp',
  ];

  @override
  Widget build(BuildContext context) {
    final session = context.cowork;
    final theme = UnaTheme.of(context);
    final card = widget.card;
    return UnaPopover(
      controller: _popover,
      builder: (context) => SizedBox(
        width: 264,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Cover',
              style: theme.textTheme.small.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const Gap.sm(),
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 3,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1.4,
              children: [
                for (final cover in _covers)
                  Pressable(
                    onPressed: () =>
                        session.updateCard(card.copyWith(cover: () => cover)),
                    semanticLabel: 'Use this cover',
                    builder: (context, states) => FocusRing(
                      visible:
                          states.contains(WidgetState.focused) ||
                          card.cover == cover,
                      borderRadius: theme.radii.md,
                      child: ClipRRect(
                        borderRadius: theme.radii.md,
                        child: UnaRevealImage.asset(cover, fit: BoxFit.cover),
                      ),
                    ),
                  ),
              ],
            ),
            if (card.cover != null) ...[
              const Gap.sm(),
              UnaButton.secondary(
                size: UnaButtonSize.sm,
                onPressed: () =>
                    session.updateCard(card.copyWith(cover: () => null)),
                child: const Text('Remove cover'),
              ),
            ],
          ],
        ),
      ),
      child: _SideButton(
        icon: PhosphorIconsRegular.image,
        label: 'Cover',
        onPressed: _popover.toggle,
      ),
    );
  }
}

/// Asks where to move a card — which board, which list, which place — and
/// moves it there.
Future<void> showMoveDialog(BuildContext context, String cardId) {
  return showUnaDialog<void>(
    context: context,
    builder: (context) => _MoveDialog(cardId: cardId),
  );
}

class _MoveDialog extends StatefulWidget {
  const _MoveDialog({required this.cardId});

  final String cardId;

  @override
  State<_MoveDialog> createState() => _MoveDialogState();
}

class _MoveDialogState extends State<_MoveDialog> {
  late String _board;
  late String _list;
  late int _position;

  @override
  void initState() {
    super.initState();
    final (board, list) = context.cowork.locate(widget.cardId)!;
    _board = board.id;
    _list = list.id;
    _position = list.cardIds.indexOf(widget.cardId);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.cowork;
    final board = session.board(_board);
    final list = board.lists.firstWhere(
      (l) => l.id == _list,
      orElse: () => board.lists.first,
    );
    final count = list.cardIds.where((id) => id != widget.cardId).length + 1;
    return UnaDialog(
      title: const Text('Move card'),
      description: const Text('Choose where the card goes.'),
      style: const UnaDialogTheme(constraints: BoxConstraints(maxWidth: 420)),
      actions: [
        UnaButton.outline(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        UnaButton(
          onPressed: () {
            session.moveCardToBoard(
              widget.cardId,
              boardId: _board,
              listId: list.id,
              index: _position,
            );
            Navigator.of(context).pop();
            showCoworkToast(
              context,
              'Card moved',
              description: '${board.title} · ${list.title}',
            );
          },
          child: const Text('Move'),
        ),
      ],
      child: UnaColumn(
        gap: GapSize.md,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _labelled(
            'Board',
            UnaSelect<String>(
              value: _board,
              onChanged: (id) => setState(() {
                _board = id!;
                _list = session.board(id).lists.first.id;
                _position = 0;
              }),
              options: [
                for (final b in session.boards)
                  UnaSelectOption(value: b.id, child: Text(b.title)),
              ],
              selectedOptionBuilder: (context, id) =>
                  Text(session.board(id).title),
            ),
          ),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _labelled(
                  'List',
                  UnaSelect<String>(
                    value: list.id,
                    onChanged: (id) => setState(() {
                      _list = id!;
                      _position = 0;
                    }),
                    options: [
                      for (final l in board.lists)
                        UnaSelectOption(value: l.id, child: Text(l.title)),
                    ],
                    selectedOptionBuilder: (context, id) =>
                        Text(board.lists.firstWhere((l) => l.id == id).title),
                  ),
                ),
              ),
              const Gap.md(),
              Expanded(
                flex: 2,
                child: _labelled(
                  'Position',
                  UnaSelect<int>(
                    value: _position.clamp(0, count - 1),
                    onChanged: (p) => setState(() => _position = p!),
                    options: [
                      for (var i = 0; i < count; i++)
                        UnaSelectOption(value: i, child: Text('${i + 1}')),
                    ],
                    selectedOptionBuilder: (context, p) => Text('${p + 1}'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _labelled(String label, Widget child) {
    final theme = UnaTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: theme.textTheme.small.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
