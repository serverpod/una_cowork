import 'package:flutter/widgets.dart';
import 'package:una/una.dart';
import 'package:una_cowork/data.dart';
import 'package:una_cowork/widgets/create_board.dart';
import 'package:una_cowork/widgets/pieces.dart';

/// Ready-made boards by category: pick one and it starts with its lists.
class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final templates = [
      for (final t in BoardTemplate.all)
        if (_category == null || t.category == _category) t,
    ];
    return UnaPageContainer(
      scrollable: true,
      maxWidth: 1180,
      child: UnaColumn(
        gap: GapSize.lg,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageTitle(
            'Templates',
            subtitle:
                'Start from a board that already works for teams '
                'like yours.',
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: UnaChipGroup<String?>(
              value: _category,
              allowDeselection: true,
              onChanged: (c) => setState(() => _category = c),
              items: [
                const UnaChipGroupItem(value: null, label: Text('All')),
                for (final c in BoardTemplate.categories)
                  UnaChipGroupItem(value: c, label: Text(c)),
              ],
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final columns = width >= 1000
                  ? 3
                  : width >= 600
                  ? 2
                  : 1;
              final gap = theme.gap(GapSize.lg);
              final tileWidth = (width - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final t in templates)
                    SizedBox(width: tileWidth, child: _TemplateCard(t)),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard(this.template);

  final BoardTemplate template;

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final radius = theme.cardTheme.borderRadius ?? theme.radii.xl;
    return UnaCard(
      style: const UnaCardTheme(padding: EdgeInsets.zero),
      onTap: () => showCreateBoard(context, template: template),
      semanticLabel: template.title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.only(
              topLeft: radius.topLeft,
              topRight: radius.topRight,
            ),
            child: SizedBox(
              height: 128,
              child: BoardBackdrop(
                template.background,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (i, list)
                          in template.lists.take(4).indexed) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xE6FFFFFF),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  list,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.caption.copyWith(
                                    color: const Color(0xFF1F2937),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 10,
                                  ),
                                ),
                                for (var j = 0; j < 3 - i % 3; j++)
                                  Container(
                                    margin: const EdgeInsets.only(top: 4),
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE5E7EB),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        template.title,
                        style: theme.textTheme.p.copyWith(
                          color: scheme.foreground,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    UnaBadge.outline(child: Text(template.category)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  template.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.muted,
                ),
                const Gap.md(),
                Row(
                  children: [
                    PhosphorIcon(
                      PhosphorIconsRegular.copy,
                      size: 14,
                      color: scheme.mutedForeground,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${(template.uses / 1000).toStringAsFixed(1)}K boards',
                        style: theme.textTheme.caption,
                      ),
                    ),
                    UnaButton.secondary(
                      size: UnaButtonSize.sm,
                      onPressed: () =>
                          showCreateBoard(context, template: template),
                      child: const Text('Use template'),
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
