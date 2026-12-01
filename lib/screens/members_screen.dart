import 'package:flutter/widgets.dart';
import 'package:una/una.dart';
import 'package:una_cowork/data.dart';
import 'package:una_cowork/session.dart';
import 'package:una_cowork/widgets/pieces.dart';

enum _Role { admin, member, observer }

extension on _Role {
  String get label => switch (this) {
    _Role.admin => 'Admin',
    _Role.member => 'Member',
    _Role.observer => 'Observer',
  };
}

/// The workspace: who is in it and what they do, and its settings.
class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  final _roles = <String, _Role>{
    for (final p in People.all)
      p.id: switch (p.id) {
        'me' || 'jonas' => _Role.admin,
        'zara' => _Role.observer,
        _ => _Role.member,
      },
  };
  var _tab = 0;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    const workspace = Workspace.studio;
    final header = Row(
      children: [
        const WorkspaceMark(workspace, size: 56),
        const Gap.md(),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      workspace.name,
                      style: theme.textTheme.h3.copyWith(
                        color: scheme.foreground,
                      ),
                    ),
                  ),
                  const Gap.sm(),
                  const UnaBadge(child: Text('Business')),
                ],
              ),
              Text(
                workspace.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.muted,
              ),
            ],
          ),
        ),
        if (!theme.isPhone)
          UnaButton(
            leading: const PhosphorIcon(PhosphorIconsRegular.userPlus),
            onPressed: () => _invite(context),
            child: const Text('Invite members'),
          ),
      ],
    );
    return UnaPageContainer(
      scrollable: true,
      maxWidth: 900,
      child: UnaColumn(
        gap: GapSize.lg,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          if (theme.isPhone)
            UnaButton(
              leading: const PhosphorIcon(PhosphorIconsRegular.userPlus),
              onPressed: () => _invite(context),
              child: const Text('Invite members'),
            ),
          UnaTabBar<int>(
            value: _tab,
            onChanged: (t) => setState(() => _tab = t),
            tabs: [
              UnaTab(
                value: 0,
                child: Text('Members (${People.all.length - 1})'),
              ),
              const UnaTab(value: 1, child: Text('Guests (1)')),
              const UnaTab(value: 2, child: Text('Settings')),
            ],
          ),
          ContentSwitch(
            value: _tab,
            child: KeyedSubtree(
              key: ValueKey(_tab),
              child: switch (_tab) {
                0 => _members(context, guests: false),
                1 => _members(context, guests: true),
                _ => const _WorkspaceSettings(),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _members(BuildContext context, {required bool guests}) {
    final theme = UnaTheme.of(context);
    final session = context.cowork;
    return ListenableBuilder(
      listenable: _search,
      builder: (context, _) {
        final q = _search.text.trim().toLowerCase();
        final people = [
          for (final p in People.all)
            if ((p.id == 'zara') == guests &&
                (q.isEmpty || p.name.toLowerCase().contains(q)))
              p,
        ];
        return UnaColumn(
          gap: GapSize.md,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            UnaSearchField(
              controller: _search,
              placeholder: const Text('Filter by name'),
            ),
            UnaListSection(
              children: [
                for (final p in people)
                  UnaListTile(
                    leading: PersonAvatar(p, size: 40, showOnline: true),
                    title: Text(p.id == 'me' ? '${p.name} (you)' : p.name),
                    subtitle: Text(
                      theme.isPhone
                          ? p.role
                          : '${p.role} · ${p.email} · '
                                '${session.boards.where((b) => b.members.contains(p.id)).length} boards',
                    ),
                    trailing: SizedBox(
                      width: theme.isPhone ? 112 : 132,
                      child: UnaSelect<_Role>(
                        size: ControlSize.sm,
                        value: _roles[p.id],
                        enabled: p.id != 'me',
                        onChanged: (r) {
                          setState(() => _roles[p.id] = r!);
                          showCoworkToast(
                            context,
                            '${p.firstName} is now ${r!.label.toLowerCase() == 'admin' ? 'an admin' : 'a ${r.label.toLowerCase()}'}',
                          );
                        },
                        options: [
                          for (final r in _Role.values)
                            UnaSelectOption(value: r, child: Text(r.label)),
                        ],
                        selectedOptionBuilder: (context, r) => Text(r.label),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  void _invite(BuildContext context) {
    final emails = TextEditingController();
    showUnaDialog<void>(
      context: context,
      builder: (context) => UnaDialog(
        title: const Text('Invite to Fernhill Studio'),
        description: const Text(
          'They get an email with a link to join the workspace.',
        ),
        style: const UnaDialogTheme(constraints: BoxConstraints(maxWidth: 460)),
        actions: [
          UnaButton.outline(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          UnaButton(
            onPressed: () {
              Navigator.of(context).pop();
              showCoworkToast(
                context,
                'Invitations sent',
                variant: UnaToastVariant.success,
              );
            },
            child: const Text('Send invites'),
          ),
        ],
        child: UnaTextarea(
          controller: emails,
          autofocus: true,
          placeholder: const Text('Email addresses, separated by commas'),
        ),
      ),
    ).whenComplete(emails.dispose);
  }
}

class _WorkspaceSettings extends StatefulWidget {
  const _WorkspaceSettings();

  @override
  State<_WorkspaceSettings> createState() => _WorkspaceSettingsState();
}

class _WorkspaceSettingsState extends State<_WorkspaceSettings> {
  var _visibility = 'private';
  var _boardCreation = true;
  var _guests = true;
  var _slack = false;

  @override
  Widget build(BuildContext context) {
    return UnaColumn(
      gap: GapSize.lg,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UnaListSection(
          header: const Text('Workspace'),
          children: [
            UnaListTile(
              title: const Text('Visibility'),
              subtitle: const Text('Who can find this workspace'),
              trailing: SizedBox(
                width: 130,
                child: UnaSelect<String>(
                  size: ControlSize.sm,
                  value: _visibility,
                  onChanged: (v) => setState(() => _visibility = v!),
                  options: const [
                    UnaSelectOption(value: 'private', child: Text('Private')),
                    UnaSelectOption(value: 'public', child: Text('Public')),
                  ],
                  selectedOptionBuilder: (context, v) =>
                      Text(v == 'private' ? 'Private' : 'Public'),
                ),
              ),
            ),
            UnaSwitchListTile(
              value: _boardCreation,
              onChanged: (v) => setState(() => _boardCreation = v),
              title: const Text('Members can create boards'),
            ),
            UnaSwitchListTile(
              value: _guests,
              onChanged: (v) => setState(() => _guests = v),
              title: const Text('Allow guests'),
              subtitle: const Text(
                'People outside the workspace, on one board',
              ),
            ),
          ],
        ),
        UnaListSection(
          header: const Text('Power-ups'),
          children: [
            UnaSwitchListTile(
              value: _slack,
              onChanged: (v) => setState(() => _slack = v),
              title: const Text('Post to a chat channel'),
              subtitle: const Text('Moves and due dates, as they happen'),
            ),
            UnaListTile(
              leading: const UnaIconTile(
                icon: PhosphorIcon(PhosphorIconsRegular.calendarBlank),
              ),
              title: const Text('Calendar sync'),
              subtitle: const Text('Due dates in your calendar'),
              trailing: const PhosphorIcon(PhosphorIconsRegular.caretRight),
              onTap: () => showCoworkToast(context, 'Calendar sync is on'),
            ),
          ],
        ),
      ],
    );
  }
}
