import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_solidart/flutter_solidart.dart';
import 'package:una/una.dart';
import 'package:una_cowork/app_state.dart';
import 'package:una_cowork/data.dart';
import 'package:una_cowork/navigation.dart';
import 'package:una_cowork/session.dart';
import 'package:una_cowork/widgets/card_detail.dart';
import 'package:una_cowork/widgets/pieces.dart';

/// You: your profile, the cards assigned to you, and the app's settings —
/// light or dark, Liquid Glass, text size, card covers, notifications.
///
/// A phone's last tab; a desktop opens it from the account menu.
class AccountScreen extends StatelessWidget {
  const AccountScreen({this.pushed = false, super.key});

  /// Pushed over the shell, with its own app bar and back button.
  final bool pushed;

  @override
  Widget build(BuildContext context) {
    final body = PageContainer(
      scrollable: true,
      maxWidth: 760,
      child: const UnaColumn(
        gap: GapSize.lg,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Profile(),
          _MyCards(),
          _Appearance(),
          _Notifications(),
          _Shortcuts(),
          _About(),
        ],
      ),
    );
    if (!pushed) return body;
    return Scaffold(
      appBar: const AppBar(title: Text('Settings')),
      body: body,
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final session = context.cowork;
    final mine = session.cardsFor('me');
    final open = mine.where((e) => !e.$3.dueDone).length;
    return Card(
      child: Row(
        children: [
          const PersonAvatar(People.me, size: 64, showOnline: true),
          const Gap.lg(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  People.me.name,
                  style: theme.textTheme.h4.copyWith(color: scheme.foreground),
                ),
                Text(
                  '${People.me.role} · ${People.me.handle}',
                  style: theme.textTheme.muted,
                ),
                const Gap.sm(),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Badge.secondary(child: Text('$open open cards')),
                    Badge.secondary(
                      child: Text('${session.starred.length} starred boards'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MyCards extends StatelessWidget {
  const _MyCards();

  @override
  Widget build(BuildContext context) {
    final session = context.cowork;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final mine = session.cardsFor('me').where((e) => !e.$3.dueDone).toList()
          ..sort(
            (a, b) => (a.$3.due ?? DateTime(9999)).compareTo(
              b.$3.due ?? DateTime(9999),
            ),
          );
        return ListSection(
          header: const Text('Assigned to you'),
          children: [
            for (final (board, list, card) in mine.take(5))
              ListTile(
                leading: BoardSwatch(board.background, size: 28),
                title: Text(card.title),
                subtitle: Text('${board.title} · ${list.title}'),
                trailing: card.due == null
                    ? null
                    : Builder(
                        builder: (context) {
                          final colors = dueColors(context, dueStatusOf(card));
                          return CardBadge(
                            icon: PhosphorIconsRegular.clock,
                            text: shortDate(card.due!),
                            fill: colors?.fill,
                            ink: colors?.ink,
                          );
                        },
                      ),
                onTap: () => openCard(context, board.id, card.id),
              ),
          ],
        );
      },
    );
  }
}

class _Appearance extends StatelessWidget {
  const _Appearance();

  @override
  Widget build(BuildContext context) {
    return SignalBuilder(
      builder: (context, _) {
        final mode = themeModeProvider.of(context);
        final glass = liquidGlassProvider.of(context);
        final scale = textScaleProvider.of(context);
        final covers = showCoversProvider.of(context);
        final theme = Theme.of(context);
        return ListSection(
          header: const Text('Appearance'),
          children: [
            ListTile(
              title: const Text('Theme'),
              trailing: SegmentedControl<ThemeMode>(
                size: ControlSize.sm,
                value: mode.value,
                onChanged: (m) => mode.value = m,
                segments: const [
                  Segment(
                    value: ThemeMode.light,
                    icon: PhosphorIcon(PhosphorIconsRegular.sun),
                    semanticLabel: 'Light',
                  ),
                  Segment(
                    value: ThemeMode.dark,
                    icon: PhosphorIcon(PhosphorIconsRegular.moon),
                    semanticLabel: 'Dark',
                  ),
                ],
              ),
            ),
            ListTile(
              title: const Text('Liquid Glass'),
              subtitle: Text(
                theme.isPhone
                    ? 'On Apple devices'
                    : 'Automatic on Apple devices',
              ),
              trailing: SegmentedControl<LiquidGlassMode>(
                size: ControlSize.sm,
                value: glass.value,
                onChanged: (m) => glass.value = m,
                segments: const [
                  Segment(value: LiquidGlassMode.auto, label: Text('Auto')),
                  Segment(value: LiquidGlassMode.always, label: Text('On')),
                  Segment(value: LiquidGlassMode.never, label: Text('Off')),
                ],
              ),
            ),
            SwitchListTile(
              value: covers.value,
              onChanged: (v) => covers.value = v,
              title: const Text('Card covers'),
              subtitle: const Text('Show photos on the cards of a board'),
            ),
            ListTile(
              title: const Text('Text size'),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    const PhosphorIcon(PhosphorIconsRegular.textAa, size: 14),
                    Expanded(
                      child: Slider(
                        min: .85,
                        max: 1.3,
                        divisions: 9,
                        value: scale.value,
                        onChanged: (v) => scale.value = v,
                        semanticLabel: 'Text size',
                      ),
                    ),
                    const PhosphorIcon(PhosphorIconsRegular.textAa, size: 20),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Notifications extends StatefulWidget {
  const _Notifications();

  @override
  State<_Notifications> createState() => _NotificationsState();
}

class _NotificationsState extends State<_Notifications> {
  var _mentions = true;
  var _due = true;
  var _digest = false;

  @override
  Widget build(BuildContext context) {
    return ListSection(
      header: const Text('Notifications'),
      children: [
        SwitchListTile(
          value: _mentions,
          onChanged: (v) => setState(() => _mentions = v),
          title: const Text('Mentions and comments'),
        ),
        SwitchListTile(
          value: _due,
          onChanged: (v) => setState(() => _due = v),
          title: const Text('Due date reminders'),
          subtitle: const Text('A day before, at 9:00'),
        ),
        SwitchListTile(
          value: _digest,
          onChanged: (v) => setState(() => _digest = v),
          title: const Text('Weekly digest by email'),
        ),
      ],
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (theme.isPhone) return const SizedBox.shrink();
    final apple =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS;
    final mod = apple ? '⌘' : 'Ctrl';
    return ListSection(
      header: const Text('Keyboard shortcuts'),
      children: [
        ListTile(
          title: const Text('Search and commands'),
          trailing: Kbd.group([mod, 'K']),
        ),
        ListTile(
          title: const Text('Toggle the sidebar'),
          trailing: Kbd.group([mod, 'B']),
        ),
      ],
    );
  }
}

class _About extends StatelessWidget {
  const _About();

  @override
  Widget build(BuildContext context) {
    return ListSection(
      children: [
        ListTile(
          leading: const IconTile(
            icon: PhosphorIcon(PhosphorIconsRegular.info),
          ),
          title: const Text('About Una Cowork'),
          subtitle: const Text(
            'A demo of the Una kit Flutter package. Everyone in it is made up.',
          ),
          onTap: () => showCoworkToast(
            context,
            'Una Cowork 1.0',
            description: 'Built with Una kit, a Flutter UI package.',
          ),
        ),
        ListTile(
          leading: const IconTile(
            icon: PhosphorIcon(PhosphorIconsRegular.signOut),
          ),
          title: const Text('Log out'),
          onTap: () => showCoworkToast(
            context,
            'This is a demo',
            description: 'There is nowhere to log out to.',
          ),
        ),
        if (ShellScope.wideOf(context))
          ListTile(
            leading: const IconTile(
              icon: PhosphorIcon(PhosphorIconsRegular.squaresFour),
            ),
            title: const Text('Back to boards'),
            onTap: () => context.leaveTo(Destination.home),
          ),
      ],
    );
  }
}
