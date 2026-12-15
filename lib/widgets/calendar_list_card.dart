import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import '../models/advent_calendar_entry.dart';
import '../theme/dimensions.dart';
import 'calendar_mark.dart';

const _listPadding = EdgeInsets.fromLTRB(
  Dimensions.gutter,
  Dimensions.sm,
  Dimensions.gutter,
  Dimensions.calendarListBottom,
);

typedef CalendarEntryCallback = Future<void> Function(
  AdventCalendarEntry entry,
);
typedef CalendarReorderCallback = void Function(
  List<AdventCalendarEntry> reorderedNotDone,
);

class CalendarListCard extends StatelessWidget {
  const CalendarListCard({
    super.key,
    required this.entries,
    required this.header,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleFavorite,
    required this.onToggleDoneToday,
    required this.onReorder,
    this.allowReorder = true,
  });

  final List<AdventCalendarEntry> entries;
  final Widget header;
  final CalendarEntryCallback onOpen;
  final CalendarEntryCallback onEdit;
  final CalendarEntryCallback onDelete;
  final CalendarEntryCallback onToggleFavorite;
  final CalendarEntryCallback onToggleDoneToday;
  final CalendarReorderCallback onReorder;
  final bool allowReorder;

  @override
  Widget build(BuildContext context) {
    return SlidableAutoCloseBehavior(
      child: _CalendarSectionedList(
        header: header,
        sections: _sections(entries),
        onOpen: onOpen,
        onEdit: onEdit,
        onDelete: onDelete,
        onToggleFavorite: onToggleFavorite,
        onToggleDoneToday: onToggleDoneToday,
        onReorder: onReorder,
        allowReorder: allowReorder,
      ),
    );
  }

  List<_Section> _sections(List<AdventCalendarEntry> items) {
    final favorites = items.where((e) => e.isFavorite && !e.doneToday).toList();
    final notDone = items.where((e) => !e.doneToday && !e.isFavorite).toList();
    final doneToday = items.where((e) => e.doneToday).toList();
    return [
      if (favorites.isNotEmpty)
        _Section(label: 'Favoritter', entries: favorites),
      if (notDone.isNotEmpty) _Section(label: 'I dag', entries: notDone),
      if (doneToday.isNotEmpty)
        _Section(label: 'Brugt i dag', entries: doneToday),
    ];
  }
}

class _CalendarSectionedList extends StatelessWidget {
  const _CalendarSectionedList({
    required this.sections,
    required this.header,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleFavorite,
    required this.onToggleDoneToday,
    required this.onReorder,
    required this.allowReorder,
  });

  final List<_Section> sections;
  final Widget header;
  final CalendarEntryCallback onOpen;
  final CalendarEntryCallback onEdit;
  final CalendarEntryCallback onDelete;
  final CalendarEntryCallback onToggleFavorite;
  final CalendarEntryCallback onToggleDoneToday;
  final CalendarReorderCallback onReorder;
  final bool allowReorder;

  @override
  Widget build(BuildContext context) {
    final flattened = <_SectionEntry>[];
    for (final section in sections) {
      flattened.add(_SectionEntry.header(section.label));
      flattened.addAll(section.entries.map(_SectionEntry.item));
    }

    if (flattened.isEmpty) {
      return ListView(
        padding: _listPadding,
        children: [
          header,
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Dimensions.xl),
            child: Text(
              'Ingen kalendere matcher filteret.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      );
    }

    if (!allowReorder) {
      return ListView.builder(
        padding: _listPadding,
        itemCount: flattened.length + 1,
        itemBuilder: (context, index) => index == 0
            ? header
            : _buildItem(context, flattened[index - 1], index - 1),
      );
    }

    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: _listPadding,
      header: header,
      itemCount: flattened.length,
      onReorderItem: (oldIndex, newIndex) {
        final moving = flattened[oldIndex].entry;
        if (moving == null || moving.doneToday) return;

        var sectionStart = 0;
        final reordered = <AdventCalendarEntry>[];
        for (final section in sections) {
          final entries = section.entries;
          final source = entries.indexOf(moving);
          if (source == -1) {
            reordered.addAll(entries.where((entry) => !entry.doneToday));
          } else {
            final firstRow = sectionStart + 1;
            final target = (newIndex - firstRow).clamp(0, entries.length - 1);
            final group = [...entries]..removeAt(source);
            group.insert(target, moving);
            reordered.addAll(group);
          }
          sectionStart += entries.length + 1;
        }
        onReorder(reordered);
      },
      itemBuilder: (context, index) =>
          _buildItem(context, flattened[index], index, true),
    );
  }

  Widget _buildItem(
    BuildContext context,
    _SectionEntry entry,
    int index, [
    bool draggable = false,
  ]) {
    if (entry.isHeader) {
      return Padding(
        key: ValueKey('header-${entry.label}'),
        padding: const EdgeInsets.fromLTRB(
          Dimensions.xs,
          Dimensions.lg,
          Dimensions.xs,
          Dimensions.sm,
        ),
        child: Semantics(
          header: true,
          child: Text(
            entry.label!,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
      );
    }

    final cal = entry.entry!;
    final tile = CalendarListTile(
      entry: cal,
      onTap: () => onOpen(cal),
      onToggleFavorite: () => onToggleFavorite(cal),
    );

    final content = draggable && !cal.doneToday
        ? ReorderableDelayedDragStartListener(index: index, child: tile)
        : tile;

    return _SwipeTile(
      key: ValueKey(cal.id),
      doneToday: cal.doneToday,
      onToggle: () => onToggleDoneToday(cal),
      onEdit: () => onEdit(cal),
      onDelete: () => onDelete(cal),
      child: content,
    );
  }
}

class _SwipeTile extends StatefulWidget {
  const _SwipeTile({
    super.key,
    required this.doneToday,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.child,
  });

  final bool doneToday;
  final Future<void> Function() onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final Widget child;

  @override
  State<_SwipeTile> createState() => _SwipeTileState();
}

class _SwipeTileState extends State<_SwipeTile>
    with SingleTickerProviderStateMixin {
  late final _controller = SlidableController(this);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggleAndClose() async {
    await _controller.close();
    if (mounted) await widget.onToggle();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final statusLabel = widget.doneToday ? 'Ikke brugt' : 'Brugt i dag';
    return Padding(
      padding: const EdgeInsets.only(bottom: Dimensions.sm),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Dimensions.cardRadius),
        child: Slidable(
          controller: _controller,
          groupTag: 'calendars',
          onActionPaneChanged: (pane) {
            if (pane == ActionPaneType.start) _toggleAndClose();
          },
          startActionPane: ActionPane(
            motion: const DrawerMotion(),
            extentRatio: 0.30,
            children: [
              SlidableAction(
                autoClose: false,
                onPressed: (_) => _toggleAndClose(),
                icon: widget.doneToday ? Icons.undo : Icons.check,
                label: statusLabel,
                backgroundColor: colors.primaryContainer,
                foregroundColor: colors.onPrimaryContainer,
              ),
            ],
          ),
          endActionPane: ActionPane(
            motion: const DrawerMotion(),
            extentRatio: 0.50,
            children: [
              SlidableAction(
                onPressed: (_) => widget.onEdit(),
                icon: Icons.edit_outlined,
                label: 'Redigér',
                backgroundColor: colors.secondaryContainer,
                foregroundColor: colors.onSecondaryContainer,
              ),
              SlidableAction(
                onPressed: (_) => widget.onDelete(),
                icon: Icons.delete_outline,
                label: 'Slet',
                backgroundColor: colors.errorContainer,
                foregroundColor: colors.onErrorContainer,
              ),
            ],
          ),
          child: Material(
            color: colors.surface,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: colors.outlineVariant),
              borderRadius: BorderRadius.circular(Dimensions.cardRadius),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class CalendarListTile extends StatelessWidget {
  const CalendarListTile({
    super.key,
    required this.entry,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final AdventCalendarEntry entry;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ListTile(
      onTap: onTap,
      minVerticalPadding: Dimensions.md,
      contentPadding: const EdgeInsets.only(
        left: Dimensions.md,
        right: Dimensions.xs,
      ),
      leading: CalendarMark(entry: entry),
      title: Text(entry.name, style: theme.textTheme.titleMedium),
      subtitle: Text(_secondaryText(entry)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (entry.doneToday)
            Icon(
              Icons.check_circle_outline,
              color: colors.primary,
              semanticLabel: 'Brugt i dag',
              size: Dimensions.icon,
            ),
          IconButton(
            tooltip: entry.isFavorite ? 'Fjern favorit' : 'Markér som favorit',
            icon: Icon(
              entry.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
              color: entry.isFavorite
                  ? colors.primary
                  : colors.onSurfaceVariant,
            ),
            onPressed: onToggleFavorite,
          ),
        ],
      ),
    );
  }

  String _secondaryText(AdventCalendarEntry entry) {
    switch (entry.type) {
      case CalendarType.website:
        return 'Webkalender';
      case CalendarType.app:
        return 'Appkalender';
      case CalendarType.physical:
        return entry.location?.isNotEmpty == true
            ? entry.location!
            : 'Fysisk kalender';
      case CalendarType.email:
        return 'E-mailkalender';
    }
  }
}

class _Section {
  _Section({required this.label, required this.entries});
  final String label;
  final List<AdventCalendarEntry> entries;
}

class _SectionEntry {
  _SectionEntry.header(this.label) : entry = null, isHeader = true;

  _SectionEntry.item(this.entry) : label = null, isHeader = false;

  final String? label;
  final AdventCalendarEntry? entry;
  final bool isHeader;
}
