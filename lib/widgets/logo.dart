import 'package:flutter/widgets.dart';
import 'package:una/una.dart';

/// The Una Cowork mark — three cards stacked in columns of a board, on a
/// tile in the brand's emerald-to-teal gradient — and the wordmark beside
/// it.
///
/// The same painter draws the web app's icons (see
/// `test/app_icons_test.dart`).
class CoworkLogo extends StatelessWidget {
  const CoworkLogo({this.onPressed, this.showWordmark = true, super.key});

  final VoidCallback? onPressed;
  final bool showWordmark;

  // A brand asset: off the theme's scales on purpose.
  static const _gap = 10.0;

  static double _tile(UnaThemeData theme) =>
      theme.formFactor == FormFactor.mobile ? 30 : 32;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final tile = _tile(theme);
    final style = theme.textTheme.large.copyWith(
      fontSize: 19,
      height: 1,
      fontWeight: FontWeight.w800,
      letterSpacing: -.03 * 19,
      color: scheme.foreground,
    );
    final logo = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: tile,
          child: const CustomPaint(painter: CoworkMarkPainter()),
        ),
        if (showWordmark) ...[
          const SizedBox(width: _gap),
          ConstrainedBox(
            // The wordmark's own width in the brand face, with room to
            // spare: a wider fallback face clips rather than pushing the
            // bar's actions off the edge.
            constraints: const BoxConstraints(maxWidth: 140),
            child: Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'una'),
                  TextSpan(
                    text: 'cowork',
                    style: style.copyWith(
                      color: scheme.tint,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.clip,
              style: style,
            ),
          ),
        ],
      ],
    );
    if (onPressed == null) {
      return Semantics(
        label: 'Una Cowork',
        child: ExcludeSemantics(child: logo),
      );
    }
    return Pressable(
      onPressed: onPressed,
      semanticLabel: 'Una Cowork home',
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        borderRadius: BorderRadius.circular(tile * .3),
        child: ExcludeSemantics(child: logo),
      ),
    );
  }
}

/// Paints the mark into its whole box. [radius] is the tile's corner as a
/// share of its side: 0 for a square that a platform masks itself.
class CoworkMarkPainter extends CustomPainter {
  const CoworkMarkPainter({this.radius = .3, this.inset = 0});

  final double radius;

  /// How far in from the edges the art sits, as a share of the side, on top
  /// of its own margin: maskable icons keep their art in the middle.
  final double inset;

  static const emerald = Color(0xFF0E9F6E);
  static const teal = Color(0xFF0D9488);
  static const ocean = Color(0xFF0B6E99);

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final box = Offset.zero & Size.square(side);
    final tile = RSuperellipse.fromRectAndRadius(
      box,
      Radius.circular(side * radius),
    );
    canvas.drawRSuperellipse(
      tile,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [emerald, teal, ocean],
          stops: [0, .5, 1],
        ).createShader(box),
    );
    // A soft sheen across the top, as glass catches it.
    canvas
      ..save()
      ..clipRSuperellipse(tile)
      ..drawRect(
        Rect.fromLTWH(0, 0, side, side * .5),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFFFFFFF).withValues(alpha: .18),
              const Color(0xFFFFFFFF).withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTWH(0, 0, side, side * .5)),
      )
      ..restore();

    // Three columns of a board on a 24-unit grid, all upright and centred:
    // the first holds two cards, the second one tall card, the third a
    // shorter one. Every edge is on a multiple of .75, a whole pixel in the
    // 32-pixel favicon, so the smallest icon stays crisp.
    final art = side * (1 - inset * 2);
    final unit = art / 24;
    canvas
      ..save()
      ..translate(side * inset, side * inset)
      ..scale(unit);
    const white = Color(0xFFFFFFFF);
    final solid = Paint()..color = white;
    final soft = Paint()..color = white.withValues(alpha: .62);
    const r = Radius.circular(1.6);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(3.75, 5.25, 4.5, 6.75), r),
        solid,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(3.75, 13.5, 4.5, 4.5), r),
        soft,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(9.75, 5.25, 4.5, 13.5), r),
        solid,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(15.75, 5.25, 4.5, 9), r),
        soft,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(CoworkMarkPainter oldDelegate) =>
      radius != oldDelegate.radius || inset != oldDelegate.inset;
}
