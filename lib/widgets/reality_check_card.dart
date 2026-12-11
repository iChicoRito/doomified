import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../design_system/design_system.dart';

/// Turns scroll time into everyday comparisons. The first item leads in large
/// type; the rest follow as compact rows.
class RealityCheckCard extends StatelessWidget {
  const RealityCheckCard({
    super.key,
    required this.items,
    this.userName = 'Scroller',
  });

  final List<RealityCheckDto> items;
  final String userName;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final name = userName.trim().isEmpty ? 'Scroller' : userName.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$name\'s Reality Check',
          style: DuoTypography.h2.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: 2),
        Text(
          'What your scroll time adds up to',
          style: DuoTypography.body.copyWith(
            fontSize: 14,
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: DuoSpacing.s3),
        DuoCard(
          padding: const EdgeInsets.all(DuoSpacing.s4),
          child: items.isEmpty
              ? _EmptyState(colors: colors)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _LeadItem(item: items.first),
                    for (final item in items.skip(1)) ...[
                      const SizedBox(height: DuoSpacing.s3),
                      Divider(height: 1, thickness: 1.5, color: colors.surfaceBorder),
                      const SizedBox(height: DuoSpacing.s3),
                      _CompactItem(item: item),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

IconData _iconFor(String id) => switch (id) {
      'book_pages' => LucideIcons.bookOpen,
      'walk_distance' => LucideIcons.footprints,
      'thumb_marathon' => LucideIcons.pointer,
      'home_meals' => LucideIcons.chefHat,
      'tv_episodes' => LucideIcons.tv,
      'doomscroll_share' => LucideIcons.flame,
      'songs_listened' => LucideIcons.music2,
      'clean_slate' => LucideIcons.leaf,
      _ => LucideIcons.sparkles,
    };

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon, required this.size});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.warningPale,
        borderRadius: DuoRadius.borderSm,
      ),
      child: Icon(icon, size: size * 0.48, color: colors.warningDeep),
    );
  }
}

class _LeadItem extends StatelessWidget {
  const _LeadItem({required this.item});

  final RealityCheckDto item;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _IconTile(icon: _iconFor(item.id), size: 52),
        const SizedBox(width: DuoSpacing.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: DuoTypography.h1.copyWith(
                  fontSize: 24,
                  height: 1.15,
                  color: colors.warningText,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: DuoSpacing.s1),
              Text(
                item.description,
                style: DuoTypography.body.copyWith(
                  fontSize: 14,
                  height: 1.4,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CompactItem extends StatelessWidget {
  const _CompactItem({required this.item});

  final RealityCheckDto item;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _IconTile(icon: _iconFor(item.id), size: 36),
        const SizedBox(width: DuoSpacing.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: DuoTypography.bodyBold.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.description,
                style: DuoTypography.body.copyWith(
                  fontSize: 13,
                  height: 1.4,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.colors});

  final DuoColors colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const _IconTile(icon: LucideIcons.sparkles, size: 36),
        const SizedBox(width: DuoSpacing.s3),
        Expanded(
          child: Text(
            'Comparisons appear once feed time is recorded.',
            style: DuoTypography.body.copyWith(color: colors.textSecondary),
          ),
        ),
      ],
    );
  }
}
