import 'package:flutter/widgets.dart';
import 'package:una/una.dart';
import 'package:una_cowork/data.dart';
import 'package:una_cowork/navigation.dart';
import 'package:una_cowork/session.dart';
import 'package:una_cowork/widgets/pieces.dart';

/// Opens "Create board": a dialog on a desktop, a sheet on a phone. A
/// [template] starts the board with its lists and background.
Future<void> showCreateBoard(
  BuildContext context, {
  Workspace? workspace,
  BoardTemplate? template,
}) {
  final form = _CreateBoard(
    workspace: workspace ?? Workspace.studio,
    template: template,
    opener: context,
  );
  final title = Text(
    template == null ? 'Create board' : 'Create from template',
  );
  if (UnaTheme.of(context).isPhone) {
    return showUnaSheet<void>(
      context: context,
      builder: (context) => UnaSheet(
        title: title,
        detents: const [UnaSheetDetent.fraction(.92)],
        child: form,
      ),
    );
  }
  return showUnaDialog<void>(
    context: context,
    builder: (context) => UnaDialog(
      title: title,
      style: const UnaDialogTheme(constraints: BoxConstraints(maxWidth: 480)),
      child: form,
    ),
  );
}

class _CreateBoard extends StatefulWidget {
  const _CreateBoard({
    required this.workspace,
    required this.template,
    required this.opener,
  });

  final Workspace workspace;
  final BoardTemplate? template;

  /// Where the new board is opened from once the dialog has gone.
  final BuildContext opener;

  @override
  State<_CreateBoard> createState() => _CreateBoardState();
}

class _CreateBoardState extends State<_CreateBoard> {
  late final _title = TextEditingController(text: widget.template?.title);
  late BoardBackground _background =
      widget.template?.background ?? BoardBackground.lake;
  late Workspace _workspace = widget.workspace;
  var _visibility = BoardVisibility.workspace;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _create() {
    final session = context.cowork;
    final id = session.createBoard(
      title: _title.text,
      background: _background,
      workspace: _workspace,
      visibility: _visibility,
      lists: widget.template?.lists ?? const ['To do', 'Doing', 'Done'],
    );
    final opener = widget.opener;
    Navigator.of(context).pop();
    if (opener.mounted) {
      opener.openBoard(id);
      showCoworkToast(
        opener,
        'Board created',
        description: session.board(id).title,
        variant: UnaToastVariant.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final labelStyle = theme.textTheme.small.copyWith(
      fontWeight: FontWeight.w600,
    );
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: labelStyle),
    );
    Widget swatch(BoardBackground bg) {
      final selected = bg == _background;
      return Pressable(
        onPressed: () => setState(() => _background = bg),
        semanticLabel: 'Background',
        builder: (context, states) => FocusRing(
          visible: selected || states.contains(WidgetState.focused),
          borderRadius: theme.radii.md,
          child: ClipRRect(
            borderRadius: theme.radii.md,
            child: SizedBox(
              width: 64,
              height: 42,
              child: BoardBackdrop(
                bg,
                child: selected
                    ? const Center(
                        child: PhosphorIcon(
                          PhosphorIconsBold.check,
                          color: Color(0xFFFFFFFF),
                          size: 18,
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ),
      );
    }

    return UnaColumn(
      gap: GapSize.md,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The board as it will look.
        ClipRRect(
          borderRadius: theme.radii.xl,
          child: SizedBox(
            height: 132,
            child: BoardBackdrop(
              _background,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final h in const [64.0, 92.0, 48.0]) ...[
                      Container(
                        width: 72,
                        height: h,
                        decoration: BoxDecoration(
                          color: const Color(0xD9FFFFFF),
                          borderRadius: theme.radii.md,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            label('Background'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final bg in BoardBackground.photos.take(5)) swatch(bg),
                for (final bg in BoardBackground.gradients.take(5)) swatch(bg),
              ],
            ),
          ],
        ),
        // The label is the field's own: brought into view with it over
        // the keyboard, and read as its name.
        InputDecorator(
          label: const Text('Board title'),
          decoration: UnaDecoration(
            labelStyle: labelStyle,
            labelPadding: const EdgeInsets.only(bottom: 6),
          ),
          child: UnaTextField(
            controller: _title,
            autofocus: !theme.isPhone,
            placeholder: const Text('e.g. Q1 roadmap'),
            onSubmitted: (_) => _create(),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  label('Workspace'),
                  UnaSelect<Workspace>(
                    value: _workspace,
                    onChanged: (w) => setState(() => _workspace = w!),
                    options: [
                      for (final w in Workspace.all)
                        UnaSelectOption(value: w, child: Text(w.name)),
                    ],
                    selectedOptionBuilder: (context, w) => Text(w.name),
                  ),
                ],
              ),
            ),
            const Gap.md(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  label('Visibility'),
                  UnaSelect<BoardVisibility>(
                    value: _visibility,
                    onChanged: (v) => setState(() => _visibility = v!),
                    options: [
                      for (final v in BoardVisibility.values)
                        UnaSelectOption(value: v, child: Text(v.label)),
                    ],
                    selectedOptionBuilder: (context, v) => Text(v.label),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (widget.template != null)
          Text(
            'Starts with ${widget.template!.lists.length} lists: '
            '${widget.template!.lists.join(', ')}.',
            style: theme.textTheme.muted,
          ),
        const Gap.xs(),
        ListenableBuilder(
          listenable: _title,
          builder: (context, _) => UnaButton(
            onPressed: _title.text.trim().isEmpty ? null : _create,
            child: const Text('Create'),
          ),
        ),
        Text(
          'Boards in ${_workspace.name} can be seen by '
          '${_visibility == BoardVisibility.private ? 'their members only' : 'everyone in the workspace'}.',
          textAlign: TextAlign.center,
          style: theme.textTheme.caption.copyWith(
            color: scheme.mutedForeground,
          ),
        ),
      ],
    );
  }
}
