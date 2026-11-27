import 'package:flutter/widgets.dart';
import 'package:una/una.dart';
import 'package:una_cowork/data.dart';
import 'package:una_cowork/session.dart';

/// Shorthands for the theme's scales, used across the screens.
extension CoworkMetrics on ThemeData {
  double gap(GapSize size) => layoutTheme.gap(size);

  bool get isPhone => formFactor == FormFactor.mobile;

  /// The page margin on this form factor.
  double get margin =>
      (layoutTheme.pagePadding ?? const EdgeInsets.all(16)).horizontal / 2;
}

/// A person's portrait, with an optional green dot when they are online.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar(
    this.person, {
    this.size = 32,
    this.showOnline = false,
    this.ring,
    super.key,
  });

  final Person person;
  final double size;
  final bool showOnline;

  /// A ring in this colour around the portrait, where portraits overlap.
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget avatar = Avatar(
      person.photo,
      size: Size.square(size),
      fallback: Text(person.initials),
    );
    if (ring != null) {
      avatar = Container(
        padding: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(shape: BoxShape.circle, color: ring),
        child: avatar,
      );
    }
    if (!showOnline || !person.online) return ExcludeSemantics(child: avatar);
    final dot = (size * .28).clamp(8.0, 14.0);
    return ExcludeSemantics(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          PositionedDirectional(
            end: -1,
            bottom: -1,
            child: Container(
              width: dot,
              height: dot,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF22C55E),
                border: Border.all(color: scheme.card, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row of portraits that overlap, with "+3" past [max].
class AvatarStack extends StatelessWidget {
  const AvatarStack(
    this.people, {
    this.size = 24,
    this.max = 4,
    this.ring,
    super.key,
  });

  final List<Person> people;
  final double size;
  final int max;
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final shown = people.take(max).toList();
    final more = people.length - shown.length;
    final step = size * .68;
    final count = shown.length + (more > 0 ? 1 : 0);
    if (count == 0) return const SizedBox.shrink();
    return Semantics(
      label: people.map((p) => p.name).join(', '),
      child: ExcludeSemantics(
        child: SizedBox(
          width: step * (count - 1) + size + 3,
          height: size + 3,
          child: Stack(
            children: [
              for (final (i, person) in shown.indexed)
                PositionedDirectional(
                  start: i * step,
                  child: PersonAvatar(
                    person,
                    size: size,
                    ring: ring ?? scheme.card,
                  ),
                ),
              if (more > 0)
                PositionedDirectional(
                  start: shown.length * step,
                  child: Container(
                    width: size + 3,
                    height: size + 3,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scheme.muted,
                      border: Border.all(
                        color: ring ?? scheme.card,
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      '+$more',
                      style: theme.textTheme.caption.copyWith(
                        fontSize: size * .38,
                        fontWeight: FontWeight.w700,
                        color: scheme.mutedForeground,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A label as a card shows it: a short pill of its colour, with its name
/// when [showName].
class LabelPill extends StatelessWidget {
  const LabelPill(this.label, {this.showName = true, super.key});

  final CardLabel label;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final fill = dark
        ? Color.lerp(label.color, const Color(0xFF000000), .35)!
        : Color.lerp(label.color, const Color(0xFFFFFFFF), .78)!;
    final ink = dark
        ? Color.lerp(label.color, const Color(0xFFFFFFFF), .7)!
        : Color.lerp(label.color, const Color(0xFF000000), .45)!;
    if (!showName) {
      return Semantics(
        label: label.name,
        child: Container(
          width: 36,
          height: 8,
          decoration: BoxDecoration(
            color: label.color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 2, 8, 2),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: label.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label.name,
            style: theme.textTheme.caption.copyWith(
              color: ink,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// The colours a due date takes: done green, overdue red, soon amber.
({Color fill, Color ink})? dueColors(BuildContext context, DueStatus? status) {
  final theme = Theme.of(context);
  final dark = theme.brightness == Brightness.dark;
  Color tone(Color c) => dark
      ? Color.lerp(c, const Color(0xFF000000), .45)!
      : Color.lerp(c, const Color(0xFFFFFFFF), .82)!;
  Color ink(Color c) => dark
      ? Color.lerp(c, const Color(0xFFFFFFFF), .65)!
      : Color.lerp(c, const Color(0xFF000000), .4)!;
  const green = Color(0xFF16A34A);
  const red = Color(0xFFDC2626);
  const amber = Color(0xFFD97706);
  return switch (status) {
    DueStatus.done => (fill: tone(green), ink: ink(green)),
    DueStatus.overdue => (fill: tone(red), ink: ink(red)),
    DueStatus.soon => (fill: tone(amber), ink: ink(amber)),
    _ => null,
  };
}

/// A small badge on a card: an icon and a count or a date.
class CardBadge extends StatelessWidget {
  const CardBadge({
    required this.icon,
    this.text,
    this.fill,
    this.ink,
    this.semanticLabel,
    super.key,
  });

  final IconData icon;
  final String? text;
  final Color? fill;
  final Color? ink;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = ink ?? theme.colorScheme.mutedForeground;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PhosphorIcon(icon, size: 14, color: color),
        if (text != null) ...[
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text!,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.caption.copyWith(
                color: color,
                fontWeight: fill == null ? FontWeight.w500 : FontWeight.w700,
                height: 1.2,
              ),
            ),
          ),
        ],
      ],
    );
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        excluding: semanticLabel != null,
        child: fill == null
            ? content
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: content,
              ),
      ),
    );
  }
}

/// A board's background: its photograph, or its gradient.
class BoardBackdrop extends StatelessWidget {
  const BoardBackdrop(this.background, {this.child, super.key});

  final BoardBackground background;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final photo = background.photo;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background.swatch,
        gradient: photo == null
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: background.colors,
              )
            : null,
      ),
      child: photo == null
          ? child
          // The photograph between the swatch and the content, as a
          // decoration image would be; the swatch shows while it loads.
          : Stack(
              fit: StackFit.passthrough,
              children: [
                Positioned.fill(
                  child: RevealImage.asset(
                    photo,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    placeholder: const SizedBox.expand(),
                  ),
                ),
                child ?? const SizedBox.shrink(),
              ],
            ),
    );
  }
}

/// A board as a tile: its background, a shade for the title, the title and
/// a star.
class BoardTile extends StatelessWidget {
  const BoardTile(this.board, {required this.onPressed, super.key});

  final TeamBoard board;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = context.cowork;
    const white = Color(0xFFFFFFFF);
    final radius = theme.radii.xl;
    return Pressable(
      onPressed: onPressed,
      semanticLabel: board.title,
      builder: (context, states) {
        final hovered = states.contains(WidgetState.hovered);
        return FocusRing(
          visible: states.contains(WidgetState.focused),
          borderRadius: radius,
          child: ClipRRect(
            borderRadius: radius,
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: BoardBackdrop(
                board.background,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedFill(
                      color: const Color(0xFF000000).withValues(
                        alpha: hovered ? .38 : .24,
                      ),
                      child: const SizedBox.expand(),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x66000000), Color(0x00000000)],
                          stops: [0, .7],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 8, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  board.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.p.copyWith(
                                    color: white,
                                    fontWeight: FontWeight.w700,
                                    height: 1.25,
                                  ),
                                ),
                              ),
                              StarButton(
                                starred: board.starred,
                                onPressed: () => session.toggleStar(board.id),
                                light: true,
                                visible: hovered || board.starred,
                              ),
                            ],
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              AvatarStack(
                                [
                                  for (final id in board.members)
                                    People.byId(id),
                                ],
                                size: 20,
                                max: 3,
                                ring: const Color(0x33FFFFFF),
                              ),
                              const Spacer(),
                              Text(
                                '${board.cardCount} cards',
                                style: theme.textTheme.caption.copyWith(
                                  color: white.withValues(alpha: .85),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A star that marks a board, in white over a photograph when [light].
class StarButton extends StatelessWidget {
  const StarButton({
    required this.starred,
    required this.onPressed,
    this.light = false,
    this.visible = true,
    super.key,
  });

  final bool starred;
  final VoidCallback onPressed;
  final bool light;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFBBF24);
    final scheme = Theme.of(context).colorScheme;
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 150),
      child: IconButton.ghost(
        size: ButtonSize.sm,
        style: ButtonTheme(
          foregroundColor: starred
              ? gold
              : light
              ? const Color(0xFFFFFFFF)
              : scheme.mutedForeground,
          hoverForegroundColor: starred
              ? gold
              : light
              ? const Color(0xFFFFFFFF)
              : scheme.foreground,
          hoverBackgroundColor: light ? const Color(0x33FFFFFF) : null,
        ),
        icon: PopIn(
          key: ValueKey(starred),
          visible: true,
          child: PhosphorIcon(
            starred ? PhosphorIconsFill.star : PhosphorIconsRegular.star,
          ),
        ),
        semanticLabel: starred ? 'Unstar board' : 'Star board',
        onPressed: onPressed,
      ),
    );
  }
}

/// A section's heading on a page: an icon, a title, and an action at the
/// end.
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {this.icon, this.action, super.key});

  final String title;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      children: [
        if (icon != null) ...[
          PhosphorIcon(icon!, size: 18, color: scheme.mutedForeground),
          const Gap.sm(),
        ],
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: theme.textTheme.large.copyWith(
                color: scheme.foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        ?action,
      ],
    );
  }
}

/// A page's title, with a line under it and actions at the end.
class PageTitle extends StatelessWidget {
  const PageTitle(
    this.title, {
    this.subtitle,
    this.actions = const [],
    super.key,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style:
                      (theme.isPhone ? theme.textTheme.h3 : theme.textTheme.h2)
                          .copyWith(color: theme.colorScheme.foreground),
                ),
                if (subtitle != null) ...[
                  const Gap.xs(),
                  Text(subtitle!, style: theme.textTheme.muted),
                ],
              ],
            ),
          ),
        ),
        for (final action in actions) ...[const Gap.sm(), action],
      ],
    );
  }
}

/// Shows a toast with the app's defaults.
void showCoworkToast(
  BuildContext context,
  String title, {
  String? description,
  ToastVariant variant = ToastVariant.neutral,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final toaster = Toaster.of(context);
  late final Object id;
  id = toaster.show(
    Toast(
      variant: variant,
      title: Text(title),
      description: description == null ? null : Text(description),
      action: actionLabel == null
          ? null
          : Button.outline(
              size: ButtonSize.sm,
              onPressed: () {
                toaster.dismiss(id);
                onAction?.call();
              },
              child: Text(actionLabel),
            ),
    ),
  );
}

/// A button's label that gives way with an ellipsis when the button is
/// narrower than its text: a [Button] lays its child out at its natural
/// width.
class ButtonLabel extends StatelessWidget {
  const ButtonLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Flexible(
    child: Text(
      text,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
    ),
  );
}

/// The workspace's square mark: its initials on its colour.
class WorkspaceMark extends StatelessWidget {
  const WorkspaceMark(this.workspace, {this.size = 32, super.key});

  final Workspace workspace;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(workspace.color, const Color(0xFFFFFFFF), .15)!,
            Color.lerp(workspace.color, const Color(0xFF000000), .15)!,
          ],
        ),
      ),
      child: Text(
        workspace.initials,
        style: theme.textTheme.small.copyWith(
          color: const Color(0xFFFFFFFF),
          fontWeight: FontWeight.w800,
          fontSize: size * .38,
          height: 1,
        ),
      ),
    );
  }
}

/// A small square of a board's background, for lists of boards.
class BoardSwatch extends StatelessWidget {
  const BoardSwatch(this.background, {this.size = 24, super.key});

  final BoardBackground background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .25),
      child: SizedBox(
        width: size * 1.33,
        height: size,
        child: BoardBackdrop(background),
      ),
    );
  }
}
