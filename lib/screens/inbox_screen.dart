import 'package:flutter/widgets.dart';
import 'package:una/una.dart';
import 'package:una_cowork/data.dart';
import 'package:una_cowork/navigation.dart';
import 'package:una_cowork/session.dart';
import 'package:una_cowork/widgets/card_detail.dart';
import 'package:una_cowork/widgets/pieces.dart';

enum _InboxFilter { all, mentions, assigned, due }

/// Notifications: mentions, cards you were added to, due dates, comments
/// and moves. A tap opens the card.
class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  var _filter = _InboxFilter.all;

  bool _keeps(Notice n) => switch (_filter) {
    _InboxFilter.all => true,
    _InboxFilter.mentions =>
      n.kind == NoticeKind.mention || n.kind == NoticeKind.comment,
    _InboxFilter.assigned => n.kind == NoticeKind.assigned,
    _InboxFilter.due => n.kind == NoticeKind.due,
  };

  @override
  Widget build(BuildContext context) {
    final session = context.cowork;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final theme = UnaTheme.of(context);
        final notices = session.notices.where(_keeps).toList();
        final fresh = notices
            .where((n) => DateTime.now().difference(n.at).inHours < 24)
            .toList();
        final earlier = notices.where((n) => !fresh.contains(n)).toList();
        return UnaPageContainer(
          scrollable: true,
          maxWidth: 760,
          child: UnaColumn(
            gap: GapSize.lg,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageTitle(
                'Inbox',
                subtitle: session.unread == 0
                    ? 'You are all caught up.'
                    : '${session.unread} unread',
                actions: [
                  if (session.unread > 0)
                    UnaButton.outline(
                      size: theme.isPhone
                          ? UnaButtonSize.sm
                          : UnaButtonSize.regular,
                      leading: const PhosphorIcon(PhosphorIconsRegular.checks),
                      onPressed: session.markAllRead,
                      child: const Text('Mark all read'),
                    ),
                ],
              ),
              UnaTabBar<_InboxFilter>(
                variant: UnaTabBarVariant.segmented,
                value: _filter,
                onChanged: (f) => setState(() => _filter = f),
                expandTabs: theme.isPhone,
                tabs: const [
                  UnaTab(value: _InboxFilter.all, child: Text('All')),
                  UnaTab(value: _InboxFilter.mentions, child: Text('Mentions')),
                  UnaTab(value: _InboxFilter.assigned, child: Text('Assigned')),
                  UnaTab(value: _InboxFilter.due, child: Text('Due')),
                ],
              ),
              if (notices.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 48),
                  child: UnaEmpty(
                    icon: PhosphorIcon(PhosphorIconsRegular.tray),
                    title: Text('Nothing here'),
                    description: Text('New notifications will show up here.'),
                  ),
                ),
              if (fresh.isNotEmpty)
                UnaListSection(
                  header: const Text('Today'),
                  children: [for (final n in fresh) _NoticeRow(notice: n)],
                ),
              if (earlier.isNotEmpty)
                UnaListSection(
                  header: const Text('Earlier'),
                  children: [for (final n in earlier) _NoticeRow(notice: n)],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({required this.notice});

  final Notice notice;

  static (IconData, Color) _kind(NoticeKind kind) => switch (kind) {
    NoticeKind.mention => (PhosphorIconsFill.at, const Color(0xFF8B5CF6)),
    NoticeKind.assigned => (
      PhosphorIconsFill.userPlus,
      const Color(0xFF0E9F6E),
    ),
    NoticeKind.due => (PhosphorIconsFill.clock, const Color(0xFFD97706)),
    NoticeKind.comment => (
      PhosphorIconsFill.chatCircle,
      const Color(0xFF3B82F6),
    ),
    NoticeKind.moved => (PhosphorIconsFill.arrowRight, const Color(0xFF64748B)),
    NoticeKind.joined => (
      PhosphorIconsFill.handWaving,
      const Color(0xFFEC4899),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final session = context.cowork;
    final board = session.maybeBoard(notice.boardId);
    final card = notice.cardId == null
        ? null
        : session.maybeCard(notice.cardId!);
    final (icon, color) = _kind(notice.kind);
    final self = notice.actorId == 'me';
    return UnaListTile(
      leading: SizedBox(
        width: 42,
        height: 42,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (self)
              UnaIconTile(
                icon: PhosphorIcon(icon),
                backgroundColor: color.withValues(alpha: .14),
                foregroundColor: color,
              )
            else
              PersonAvatar(notice.actor, size: 40),
            if (!self)
              PositionedDirectional(
                end: -4,
                bottom: -4,
                child: Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.card, width: 2),
                  ),
                  child: PhosphorIcon(
                    icon,
                    size: 10,
                    color: const Color(0xFFFFFFFF),
                  ),
                ),
              ),
          ],
        ),
      ),
      // Built inside the tile, so the name copies the tile's title style.
      title: Builder(
        builder: (context) => Text.rich(
          TextSpan(
            children: [
              if (!self)
                TextSpan(
                  text: '${notice.actor.name} ',
                  style: DefaultTextStyle.of(
                    context,
                  ).style.copyWith(fontWeight: FontWeight.w700),
                ),
              TextSpan(
                text: self && card != null
                    ? '"${card.title}" ${notice.text}'
                    : notice.text,
              ),
            ],
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      subtitle: Row(
        children: [
          if (board != null) ...[
            BoardSwatch(board.background, size: 12),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                board.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Text(' · '),
          ],
          Text(ago(notice.at)),
        ],
      ),
      trailing: notice.unread
          ? Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: scheme.tint,
                shape: BoxShape.circle,
              ),
            )
          : null,
      onTap: () {
        session.markRead(notice.id);
        if (board == null) return;
        context.openBoard(board.id);
        if (card != null) {
          // The board opens first, then the card over it.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) openCard(context, board.id, card.id);
          });
        }
      },
    );
  }
}
