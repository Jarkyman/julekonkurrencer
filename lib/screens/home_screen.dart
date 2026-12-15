import 'dart:async';

import 'package:flutter/material.dart';

import '../models/advent_calendar_entry.dart';
import '../services/analytics_service.dart';
import '../services/calendar_launcher.dart';
import '../services/calendar_storage.dart';
import '../theme/dimensions.dart';
import '../widgets/about_dialog.dart';
import '../widgets/home_overview.dart';
import '../widgets/screen_content.dart';
import '../widgets/widgets.dart';
import '../widgets/reminder_settings_sheet.dart';
import 'edit_entry_screen.dart';
import 'home/home_manager.dart';
import '../services/predefined_calendar_loader.dart';
import '../services/reminder_service.dart';
import '../services/done_today_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.analytics});

  final AnalyticsService analytics;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _storage = CalendarStorage();
  final _launcher = CalendarLauncher();
  final _predefinedLoader = PredefinedCalendarLoader();
  final _reminders = ReminderService();
  final _doneToday = DoneTodayService();
  late final HomeManager _manager;
  late final Future<void> _reminderInitialization;
  late final AppLifecycleListener _lifecycle;
  final _statusUpdates = <String>{};
  bool _manualOrder = false;
  bool _openMapsEnabled = true;
  bool _openingCatalog = false;
  List<AdventCalendarEntry> _entries = [];
  bool _loading = true;
  CalendarType? _filter;
  static const _defaultReminderTime = TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _reminderTime = _defaultReminderTime;

  @override
  void initState() {
    super.initState();
    _manager = HomeManager(
      storage: _storage,
      predefinedLoader: _predefinedLoader,
      doneToday: _doneToday,
      analytics: widget.analytics,
    );
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(_refreshDoneToday()),
    );
    _loadEntries();
    _loadOpenSettings();
    _reminderInitialization = _initReminders();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _loadOpenSettings() async {
    final maps = await _storage.mapsOpenEnabled();
    if (!mounted) return;
    setState(() {
      _openMapsEnabled = maps;
    });
  }

  Future<void> _loadEntries() async {
    final result = await _manager.loadEntries();

    if (!mounted) return;

    setState(() {
      _entries = result.entries;
      _loading = false;
      _manualOrder = result.manualOrderEnabled;
    });

    if (!result.hasSeenOnboarding) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startOnboarding(result.predefined);
      });
    }
  }

  Future<void> _initReminders() async {
    _reminderTime = await _reminders.currentReminderTime(_defaultReminderTime);
    try {
      await _reminders.restoreSchedule();
    } catch (error) {
      debugPrint('Could not restore reminders: $error');
    }
  }

  Future<void> _openReminderSettings() async {
    await _reminderInitialization;
    final enabled = await _reminders.isEnabled();
    final currentTime = _reminderTime;

    if (!mounted) return;

    final result = await showReminderSettingsSheet(
      context: context,
      initialEnabled: enabled,
      initialTime: currentTime,
    );

    if (result == null) return;

    try {
      await _saveReminderSettings(result.enabled, result.time);
    } catch (error) {
      debugPrint('Could not save reminder settings: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kunne ikke gemme påmindelser. Prøv igen.'),
        ),
      );
    }
  }

  Future<void> _saveReminderSettings(bool enabled, TimeOfDay time) async {
    if (enabled) {
      final granted = await _reminders.requestPermission();
      if (!granted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Tillad notifikationer i Indstillinger for påmindelser.',
              ),
            ),
          );
        }
        return;
      }
      await _reminders.enableDailyReminders(time);
      if (!mounted) return;
      setState(() {
        _reminderTime = time;
      });
    } else {
      await _reminders.disableReminders();
    }
  }

  Future<void> _persist() async {
    await _storage.saveEntries(_entries);
    await _storage.setManualOrderEnabled(_manualOrder);
  }

  void _alignManualOrder() {
    final favorites = <AdventCalendarEntry>[];
    final others = <AdventCalendarEntry>[];
    for (final entry in _entries) {
      if (entry.doneToday) continue;
      if (entry.isFavorite) {
        favorites.add(entry);
      } else {
        others.add(entry);
      }
    }
    final orderedNotDone = [...favorites, ...others];
    for (var i = 0; i < orderedNotDone.length; i++) {
      orderedNotDone[i] = orderedNotDone[i].copyWith(sortOrder: i);
    }

    final done = _entries.where((e) => e.doneToday).toList();
    _entries = [...orderedNotDone, ...done];
  }

  Future<void> _startOnboarding(List<AdventCalendarEntry> predefined) async {
    if (!mounted) return;
    final outcome = await _manager.startOnboarding(
      context: context,
      predefined: predefined,
      existingEntries: _entries,
      reminders: _reminders,
    );

    if (outcome == null) return;

    if (outcome.reminderTime != null) {
      _reminderTime = outcome.reminderTime!;
    }

    await _addNewEntries(outcome.newEntries);
  }

  Future<void> _openEditor({AdventCalendarEntry? entry}) async {
    final result = await Navigator.of(context).push<AdventCalendarEntry>(
      MaterialPageRoute(builder: (_) => EditEntryScreen(entry: entry)),
    );

    if (result == null) {
      return;
    }

    setState(() {
      final index = _entries.indexWhere((item) => item.id == result.id);
      if (index >= 0) {
        _entries[index] = result;
      } else {
        _entries.add(result);
      }
      if (!_manualOrder) {
        _entries = _manager.sortEntries(_entries);
      } else {
        _alignManualOrder();
      }
    });

    if (entry == null) {
      await widget.analytics.logAddCalendar(result);
    }

    await _persist();
  }

  Future<void> _deleteEntry(AdventCalendarEntry entry) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Slet kalender'),
          content: Text('Er du sikker på, at du vil slette "${entry.name}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Fortryd'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Slet'),
            ),
          ],
        );
      },
    );

    if (confirm != true) {
      return;
    }

    setState(() {
      _entries.removeWhere((item) => item.id == entry.id);
    });
    await widget.analytics.logDeleteCalendar(entry);
    await _persist();
  }

  Future<void> _openEntry(AdventCalendarEntry entry) async {
    final opened = await _launcher.openEntry(
      context,
      entry,
      openMapsForPhysical: _openMapsEnabled,
    );
    if (!opened || !mounted) return;
    await _setDoneToday(entry);
    await widget.analytics.logOpenCalendar(entry);
  }

  Future<void> _toggleFavorite(AdventCalendarEntry entry) async {
    AdventCalendarEntry? updated;
    setState(() {
      final index = _entries.indexWhere((item) => item.id == entry.id);
      if (index >= 0) {
        updated = entry.copyWith(
          isFavorite: !entry.isFavorite,
          updatedAt: DateTime.now(),
        );
        _entries[index] = updated!;
      }
      if (!_manualOrder) {
        _entries = _manager.sortEntries(_entries);
      } else {
        _alignManualOrder();
      }
    });
    if (updated != null) {
      await widget.analytics.logToggleFavorite(updated!);
    }
    await _persist();
  }

  void _onReorder(List<AdventCalendarEntry> reorderedNotDone) {
    setState(() {
      _manualOrder = true;
      final favorites = reorderedNotDone.where((e) => e.isFavorite).toList();
      final regular = reorderedNotDone.where((e) => !e.isFavorite).toList();
      final orderedNotDone = [...favorites, ...regular];

      for (var i = 0; i < orderedNotDone.length; i++) {
        orderedNotDone[i] = orderedNotDone[i].copyWith(sortOrder: i);
      }

      final done = _entries.where((e) => e.doneToday).toList();
      _entries = [...orderedNotDone, ...done];
    });
    _persist();
  }

  List<CalendarType> _availableTypes(List<AdventCalendarEntry> entries) {
    final types = <CalendarType>{};
    for (final entry in entries) {
      types.add(entry.type);
    }
    return types.toList()..sort(
      (a, b) => _manager.labelForType(a).compareTo(_manager.labelForType(b)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleEntries = _manager.filterByType(_entries, _filter);

    return Scaffold(
      drawer: AppDrawer(
        onOpenNotifications: _openReminderSettings,
        onOpenPredefined: _openPredefinedPicker,
        onShowAbout: () => showAboutAppDialog(context),
        openMapsEnabled: _openMapsEnabled,
        onToggleOpenMaps: (value) async {
          setState(() => _openMapsEnabled = value);
          await _storage.setMapsOpenEnabled(value);
        },
      ),
      appBar: AppBar(
        title: const Text('Julekonkurrencer'),
        leading: Builder(
          builder: (context) => IconButton(
            tooltip: 'Menu',
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Påmindelser',
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: _openReminderSettings,
          ),
          const SizedBox(width: Dimensions.sm),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ScreenContent(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _buildCalendarOverview(visibleEntries),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading ? null : _openAddMenu,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tilføj kalender'),
      ),
    );
  }

  Widget _buildCalendarOverview(List<AdventCalendarEntry> visibleEntries) {
    final overview = HomeOverview(
      total: _entries.length,
      usedToday: _entries.where((entry) => entry.doneToday).length,
    );
    if (_entries.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(
          Dimensions.gutter,
          Dimensions.sm,
          Dimensions.gutter,
          Dimensions.calendarListBottom,
        ),
        children: [
          overview,
          const SizedBox(height: Dimensions.xl),
          EmptyState(
            icon: Icons.calendar_month_outlined,
            title: 'Ingen kalendere endnu',
            message: 'Find en julekonkurrence på listen, eller tilføj en, du selv har fundet.',
            actionLabel: 'Find julekalendere',
            onAction: _openPredefinedPicker,
          ),
        ],
      );
    }

    return CalendarListCard(
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          overview,
          CalendarFilterBar(
            selected: _filter,
            availableTypes: _availableTypes(_entries),
            onSelected: (value) => setState(() => _filter = value),
            labelBuilder: _manager.labelForType,
          ),
        ],
      ),
      entries: _manager.groupByToday(visibleEntries),
      allowReorder: _filter == null,
      onOpen: _openEntry,
      onEdit: (entry) => _openEditor(entry: entry),
      onDelete: _deleteEntry,
      onToggleFavorite: _toggleFavorite,
      onToggleDoneToday: (entry) => _setDoneToday(entry, toggle: true),
      onReorder: _onReorder,
    );
  }

  Future<void> _setDoneToday(
    AdventCalendarEntry entry, {
    bool toggle = false,
  }) async {
    if (!_statusUpdates.add(entry.id)) return;
    try {
      final day = DateTime.now();
      final done = !toggle || !await _doneToday.isDone(entry.id, day);
      if (!mounted || !_entries.any((item) => item.id == entry.id)) return;
      if (done) {
        await _doneToday.setDone(entry.id, day);
      } else {
        await _doneToday.clearDone(entry.id);
      }
      await _refreshDoneToday();
    } finally {
      _statusUpdates.remove(entry.id);
    }
  }

  Future<void> _refreshDoneToday() async {
    final day = DateTime.now();
    final doneIds = await _doneToday.doneIdsOn(day);
    if (!mounted || !DateUtils.isSameDay(day, DateTime.now())) return;
    if (!_entries.any(
      (entry) => entry.doneToday != doneIds.contains(entry.id),
    )) {
      return;
    }
    setState(() {
      _entries = [
        for (final entry in _entries)
          entry.copyWith(doneToday: doneIds.contains(entry.id)),
      ];
    });
  }

  Future<void> _openAddMenu() async {
    final action = await showModalBottomSheet<_AddAction>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.calendar_month_outlined),
              title: const Text('Find julekalendere'),
              onTap: () => Navigator.of(context).pop(_AddAction.catalog),
            ),
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('Tilføj manuelt'),
              onTap: () => Navigator.of(context).pop(_AddAction.manual),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _AddAction.catalog:
        await _openPredefinedPicker();
      case _AddAction.manual:
        await _openEditor();
    }
  }

  Future<void> _addNewEntries(List<AdventCalendarEntry> newEntries) async {
    if (newEntries.isEmpty) return;
    setState(() {
      _entries = _manualOrder
          ? [..._entries, ...newEntries]
          : _manager.sortEntries([..._entries, ...newEntries]);
      if (_manualOrder) {
        _alignManualOrder();
      }
    });
    await _persist();
  }

  Future<void> _openPredefinedPicker() async {
    if (_openingCatalog) return;
    _openingCatalog = true;
    try {
      final allPredefined = await _predefinedLoader.load();
      if (!mounted) return;
      final existingIds = _entries.map((e) => e.id).toSet();
      final available = allPredefined
          .where((entry) => !existingIds.contains(entry.id))
          .toList();
      if (available.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ingen nye kalendere at tilføje.')),
        );
        return;
      }

      final newOnes = await _manager.selectPredefined(
        context: context,
        predefined: available,
        existingEntries: _entries,
      );
      if (mounted) await _addNewEntries(newOnes);
    } finally {
      _openingCatalog = false;
    }
  }
}

enum _AddAction { catalog, manual }
