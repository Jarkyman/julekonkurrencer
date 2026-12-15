import 'package:flutter/material.dart';

import '../models/advent_calendar_entry.dart';
import '../theme/dimensions.dart';
import 'calendar_mark.dart';
import 'screen_content.dart';

class PredefinedCard extends StatelessWidget {
  const PredefinedCard({
    super.key,
    required this.entry,
    required this.selected,
    this.onTap,
  });

  final AdventCalendarEntry entry;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final note = entry.note?.trim();
    final supporting = note != null && note.isNotEmpty
        ? note
        : switch (entry.type) {
            CalendarType.website => 'Webkalender',
            CalendarType.app => 'Appkalender',
            CalendarType.physical => 'Fysisk kalender',
            CalendarType.email => 'E-mailkalender',
          };
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: Material(
        color: selected ? colors.primaryContainer : colors.surface,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(Dimensions.cardRadius),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(Dimensions.md),
            child: Row(
              children: [
                CalendarMark(entry: entry),
                const SizedBox(width: Dimensions.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: Dimensions.xs),
                      Text(
                        supporting,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Dimensions.md),
                Icon(
                  onTap == null || selected
                      ? Icons.check_circle
                      : Icons.add_circle_outline,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PredefinedCalendarList extends StatelessWidget {
  const PredefinedCalendarList({
    super.key,
    required this.heading,
    required this.entries,
    required this.selectedIds,
    required this.onToggle,
    this.alreadyAddedIds = const {},
  });

  final ScreenHeading heading;
  final List<AdventCalendarEntry> entries;
  final Set<String> selectedIds;
  final Set<String> alreadyAddedIds;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.only(bottom: Dimensions.lg),
          sliver: SliverToBoxAdapter(child: heading),
        ),
        if (entries.isEmpty)
          const SliverToBoxAdapter(child: Text('Der er ingen forslag lige nu.'))
        else
          SliverList.separated(
            itemCount: entries.length,
            separatorBuilder: (_, _) => const SizedBox(height: Dimensions.sm),
            itemBuilder: (context, index) {
              final entry = entries[index];
              final added = alreadyAddedIds.contains(entry.id);
              return PredefinedCard(
                entry: entry,
                selected: added || selectedIds.contains(entry.id),
                onTap: added ? null : () => onToggle(entry.id),
              );
            },
          ),
      ],
    );
  }
}
