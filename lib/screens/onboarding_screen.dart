import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/advent_calendar_entry.dart';
import '../theme/dimensions.dart';
import '../widgets/advent_panel.dart';
import '../widgets/predefined_card.dart';
import '../widgets/primary_button.dart';
import '../widgets/reminder_time_picker.dart';
import '../widgets/screen_content.dart';

class OnboardingResult {
  OnboardingResult({
    required this.selectedPredefined,
    required this.notificationsEnabled,
    this.reminderTime,
  });

  final List<AdventCalendarEntry> selectedPredefined;
  final bool notificationsEnabled;
  final TimeOfDay? reminderTime;
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.predefined,
    this.onOpenSettings,
    this.onRequestPermission,
  });

  final List<AdventCalendarEntry> predefined;
  final Future<void> Function()? onOpenSettings;
  final Future<bool> Function()? onRequestPermission;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with WidgetsBindingObserver {
  final Set<String> _selected = {};
  int _step = 0;
  bool _notificationsAllowed = false;
  bool _permissionRequested = false;
  bool _requestPending = false;
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _permissionRequested &&
        !_requestPending &&
        !_notificationsAllowed) {
      _refreshPermission();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ScreenContent(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Dimensions.gutter,
              Dimensions.sm,
              Dimensions.gutter,
              Dimensions.md,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    if (_step > 0)
                      IconButton(
                        tooltip: 'Forrige trin',
                        onPressed: () => setState(() => _step--),
                        icon: const BackButtonIcon(),
                      ),
                    Expanded(
                      child: Text(
                        'Trin ${_step + 1} af 3',
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Dimensions.sm),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: (_step + 1) / 3,
                    borderRadius: BorderRadius.circular(Dimensions.sm),
                  ),
                ),
                const SizedBox(height: Dimensions.lg),
                Expanded(
                  child: switch (_step) {
                    0 => _buildIntro(context),
                    1 => _buildPredefined(),
                    _ => _buildNotifications(),
                  },
                ),
                const SizedBox(height: Dimensions.sm),
                PrimaryButton(
                  label: const ['Kom i gang', 'Fortsæt', 'Færdig'][_step],
                  onPressed: _requestPending ? null : _advance,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIntro(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      children: [
        const AdventPanel(
          label: 'Julekonkurrencer',
          title: 'Klar til jul',
          description: 'En fast plads til alle dine julekalendere.',
        ),
        const SizedBox(height: Dimensions.xl),
        const ScreenHeading(
          title: 'Gør klar til december',
          description: 'Vælg kalendere fra vores liste, eller tilføj dine egne. Hver dag kan du se, hvilke du allerede har besøgt.',
        ),
        const SizedBox(height: Dimensions.lg),
        Text(
          'Hjemmesider, apps, fysiske kalendere og e-mail',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildPredefined() {
    return PredefinedCalendarList(
      heading: const ScreenHeading(
        title: 'Vælg dine kalendere',
        description: 'Du kan altid tilføje flere senere.',
      ),
      entries: widget.predefined,
      selectedIds: _selected,
      onToggle: (id) => setState(() {
        if (!_selected.remove(id)) _selected.add(id);
      }),
    );
  }

  Widget _buildNotifications() {
    return ListView(
      children: [
        const ScreenHeading(
          title: 'Vil du have en påmindelse?',
          description: 'Få en besked på det tidspunkt, hvor det passer dig at åbne dagens låger.',
        ),
        const SizedBox(height: Dimensions.xl),
        if (_notificationsAllowed)
          ReminderTimePicker(
            time: _time,
            onChanged: (time) => setState(() => _time = time),
          )
        else
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              onPressed: _requestPending
                  ? null
                  : _permissionRequested && widget.onOpenSettings != null
                  ? _openSettings
                  : _requestPermission,
              icon: const Icon(Icons.notifications_none_rounded),
              label: Text(
                _permissionRequested && widget.onOpenSettings != null
                    ? 'Åbn systemindstillinger'
                    : 'Slå påmindelser til',
              ),
            ),
          ),
        const SizedBox(height: Dimensions.md),
        const Text('Du kan ændre påmindelser senere i appen.'),
      ],
    );
  }

  void _advance() {
    if (_step < 2) {
      setState(() => _step++);
      return;
    }
    Navigator.of(context).pop(
      OnboardingResult(
        selectedPredefined: widget.predefined
            .where((entry) => _selected.contains(entry.id))
            .toList(growable: false),
        notificationsEnabled: _notificationsAllowed,
        reminderTime: _notificationsAllowed ? _time : null,
      ),
    );
  }

  Future<void> _requestPermission() async {
    setState(() => _requestPending = true);
    try {
      final request = widget.onRequestPermission;
      if (request == null) {
        await Permission.notification.request();
        await _refreshPermission();
      } else {
        final granted = await request();
        if (mounted) setState(() => _notificationsAllowed = granted);
      }
    } finally {
      if (mounted) {
        setState(() {
          _permissionRequested = true;
          _requestPending = false;
        });
      }
    }
  }

  Future<void> _refreshPermission() async {
    final status = await Permission.notification.status;
    if (mounted) {
      setState(
        () => _notificationsAllowed = status.isGranted || status.isLimited,
      );
    }
  }

  Future<void> _openSettings() async {
    await widget.onOpenSettings?.call();
    await _refreshPermission();
  }
}
