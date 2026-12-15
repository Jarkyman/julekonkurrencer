import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/advent_calendar_entry.dart';
import '../services/app_picker.dart';
import '../services/calendar_link.dart';
import '../theme/dimensions.dart';
import '../widgets/app_choice_sheet.dart';
import '../widgets/primary_button.dart';
import '../widgets/screen_content.dart';

class EditEntryScreen extends StatefulWidget {
  const EditEntryScreen({super.key, this.entry});

  final AdventCalendarEntry? entry;

  @override
  State<EditEntryScreen> createState() => _EditEntryScreenState();
}

class _EditEntryScreenState extends State<EditEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _urlController;
  late final TextEditingController _iosBundleController;
  late final TextEditingController _locationController;
  late final TextEditingController _noteController;
  late CalendarType _type;
  final _appPicker = AppPickerService();
  String? _selectedAppPackage;
  String? _selectedAppName;
  bool _loadingApps = false;
  Uint8List? _selectedAppIcon;
  String? _selectedAppIconUrl;
  String? _selectedIosStoreId;
  Timer? _linkLookupTimer;
  int _linkLookupVersion = 0;
  String? _suggestedName;
  String? _suggestedNote;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _type = entry?.type ?? CalendarType.website;
    _nameController = TextEditingController(text: entry?.name ?? '');
    _urlController = TextEditingController(text: entry?.url ?? '');
    _iosBundleController = TextEditingController(
      text: entry?.iosBundleId ?? '',
    );
    _locationController = TextEditingController(text: entry?.location ?? '');
    _noteController = TextEditingController(text: entry?.note ?? '');
    _selectedAppPackage = entry?.appPackage;
    _selectedAppName = entry?.appPackage != null ? entry?.name : null;
    _selectedAppIcon = null;
    _selectedAppIconUrl = entry?.logo;
    _selectedIosStoreId = entry?.iosStoreLink;
    _appPicker.warmUp();
    _loadSelectedAppDetails();
  }

  @override
  void dispose() {
    _linkLookupTimer?.cancel();
    _nameController.dispose();
    _urlController.dispose();
    _iosBundleController.dispose();
    _locationController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.entry != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Rediger kalender' : 'Ny kalender'),
      ),
      body: SafeArea(
        top: false,
        child: ScreenContent(
          child: Form(
            key: _formKey,
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(
                Dimensions.gutter,
                Dimensions.sm,
                Dimensions.gutter,
                Dimensions.xl,
              ),
              children: [
                ScreenHeading(
                  title: isEditing ? 'Kalenderdetaljer' : 'Tilføj din egen',
                  description:
                      'Gem det, du skal bruge for at deltage hver dag.',
                ),
                const SizedBox(height: Dimensions.xl),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Navn',
                    hintText: 'Fx Coop julekalender',
                  ),
                  onChanged: (_) => _suggestedName = null,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Navn er påkrævet.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: Dimensions.lg),
                Text('Type', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: Dimensions.xs),
                Wrap(
                  spacing: Dimensions.sm,
                  runSpacing: Dimensions.xs,
                  children: [
                    for (final type in CalendarType.values)
                      ChoiceChip(
                        label: Text(_labelForType(type)),
                        selected: _type == type,
                        onSelected: (selected) {
                          if (selected) _selectType(type);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: Dimensions.lg),
                ..._buildTypeFields(),
                TextFormField(
                  controller: _noteController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Note (valgfri)',
                    hintText: 'Sådan deltager du eller andre detaljer',
                    alignLabelWithHint: true,
                  ),
                  onChanged: (_) => _suggestedNote = null,
                  maxLines: 3,
                ),
                const SizedBox(height: Dimensions.xl),
                PrimaryButton(label: 'Gem', onPressed: _onSave),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildTypeFields() {
    switch (_type) {
      case CalendarType.website:
        return [
          TextFormField(
            controller: _urlController,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: 'Link',
              hintText: 'https://...',
              suffixIcon: IconButton(
                tooltip: 'Indsæt link',
                icon: const Icon(Icons.content_paste),
                onPressed: _pasteLink,
              ),
            ),
            onChanged: _queueLinkLookup,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Link er påkrævet for webkalendere.';
              }
              return null;
            },
          ),
          const SizedBox(height: Dimensions.lg),
        ];
      case CalendarType.app:
        return [_buildAppPicker(), const SizedBox(height: Dimensions.lg)];
      case CalendarType.physical:
        return [
          TextFormField(
            controller: _locationController,
            decoration: const InputDecoration(
              labelText: 'Lokation',
              hintText: 'Fx SuperBrugsen i Aarhus',
            ),
          ),
          const SizedBox(height: Dimensions.lg),
        ];
      case CalendarType.email:
        return [];
    }
  }

  void _selectType(CalendarType type) {
    if (_type == type) return;
    _linkLookupTimer?.cancel();
    _linkLookupVersion++;
    _clearSuggestions();
    setState(() => _type = type);
    if (type == CalendarType.website) {
      _queueLinkLookup(_urlController.text);
    }
  }

  Future<void> _pasteLink() async {
    final previous = _urlController.text;
    ClipboardData? clipboard;
    try {
      clipboard = await Clipboard.getData(Clipboard.kTextPlain);
    } on PlatformException {
      return;
    }
    final value = clipboard?.text?.trim();
    if (!mounted ||
        _type != CalendarType.website ||
        _urlController.text != previous ||
        value == null ||
        value.isEmpty) {
      return;
    }
    _urlController.text = value;
    _queueLinkLookup(value);
  }

  Uri? _webLink(String value) {
    final uri = parseCalendarLink(value);
    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.userInfo.isNotEmpty ||
        !uri.host.contains('.')) {
      return null;
    }
    return uri;
  }

  void _queueLinkLookup(String value) {
    _linkLookupTimer?.cancel();
    final version = ++_linkLookupVersion;
    _clearSuggestions();
    final uri = _webLink(value);
    if (uri == null) return;
    if (_nameController.text.trim().isNotEmpty &&
        _noteController.text.trim().isNotEmpty) {
      return;
    }
    _linkLookupTimer = Timer(
      const Duration(milliseconds: 450),
      () => unawaited(_applyLinkDetails(uri, version)),
    );
  }

  Future<void> _applyLinkDetails(Uri uri, int version) async {
    final domain = uri.host.replaceFirst(RegExp(r'^www\.'), '');
    _applySuggestions(domain, null);
    final details = await readCalendarLinkDetails(uri);
    if (!mounted || version != _linkLookupVersion) return;
    _applySuggestions(details.title ?? domain, details.description);
  }

  void _applySuggestions(String name, String? description) {
    if (_nameController.text.trim().isEmpty ||
        _nameController.text == _suggestedName) {
      _nameController.text = name;
      _suggestedName = name;
    }

    final shortDescription = description
        ?.replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (shortDescription == null || shortDescription.isEmpty) return;
    if (_noteController.text.trim().isEmpty ||
        _noteController.text == _suggestedNote) {
      final characters = shortDescription.characters;
      final note = characters.length > 180
          ? '${characters.take(179).toString().trimRight()}…'
          : shortDescription;
      _noteController.text = note;
      _suggestedNote = note;
    }
  }

  void _clearSuggestions() {
    if (_suggestedName != null && _nameController.text == _suggestedName) {
      _nameController.clear();
    }
    if (_suggestedNote != null && _noteController.text == _suggestedNote) {
      _noteController.clear();
    }
    _suggestedName = null;
    _suggestedNote = null;
  }

  void _onSave() {
    if (_type == CalendarType.website && _nameController.text.trim().isEmpty) {
      final uri = _webLink(_urlController.text);
      if (uri != null) {
        _nameController.text = uri.host.replaceFirst(RegExp(r'^www\.'), '');
      }
    }
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    final now = DateTime.now();
    final existing = widget.entry;
    final trimmedName = _nameController.text.trim();

    final payload =
        (existing ?? AdventCalendarEntry.create(name: trimmedName, type: _type))
            .copyWith(
              name: trimmedName,
              type: _type,
              logo: _type == CalendarType.app ? _selectedAppIconUrl : null,
              url: _urlController.text.trim().isEmpty
                  ? null
                  : _urlController.text.trim(),
              appPackage: _selectedAppPackage?.isNotEmpty == true
                  ? _selectedAppPackage
                  : null,
              iosBundleId: _iosBundleController.text.trim().isEmpty
                  ? null
                  : _iosBundleController.text.trim(),
              iosStoreLink: _selectedIosStoreId?.isNotEmpty == true
                  ? _selectedIosStoreId
                  : null,
              location: _locationController.text.trim().isEmpty
                  ? null
                  : _locationController.text.trim(),
              note: _noteController.text.trim().isEmpty
                  ? null
                  : _noteController.text.trim(),
              updatedAt: now,
            );

    Navigator.of(context).pop(payload);
  }

  Widget _buildAppPicker() {
    final selectionText = _selectedAppPackage == null
        ? 'Ingen app valgt'
        : (_selectedAppName ?? _selectedAppPackage!);

    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(Dimensions.cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _buildAppIcon(),
                const SizedBox(width: Dimensions.md),
                Expanded(
                  child: Text(
                    selectionText,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Dimensions.sm),
            FilledButton.tonal(
              onPressed: _loadingApps ? null : _onSelectAppPressed,
              child: _loadingApps
                  ? const SizedBox.square(
                      dimension: Dimensions.lg,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Vælg app'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppIcon() {
    final bytes = _selectedAppIcon;
    final url = _selectedAppIconUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Dimensions.controlRadius),
      child: SizedBox.square(
        dimension: Dimensions.logo,
        child: bytes != null
            ? Image.memory(
                bytes,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _appPlaceholder(),
              )
            : url != null
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _appPlaceholder(),
              )
            : _appPlaceholder(),
      ),
    );
  }

  Future<void> _onSelectAppPressed() async {
    final query = _nameController.text.trim();
    setState(() => _loadingApps = true);

    late final FutureOr<List<AppChoice>> Function(String) search;
    late final List<AppChoice> initialResults;
    try {
      if (Platform.isIOS) {
        search = _appPicker.searchIosApps;
        initialResults = await search(query);
      } else {
        final apps = await _appPicker.loadInstalledApps();
        search = (value) {
          final filter = value.trim().toLowerCase();
          return apps.where((app) {
            return app.name.toLowerCase().contains(filter) ||
                app.packageName.toLowerCase().contains(filter);
          }).toList();
        };
        initialResults = await search(query);
      }
    } finally {
      if (mounted) setState(() => _loadingApps = false);
    }
    if (!mounted) return;

    final choice = await showModalBottomSheet<AppChoice>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => AppChoiceSheet(
        initialQuery: query,
        initialResults: initialResults,
        search: search,
        selectedPackage: _selectedAppPackage,
      ),
    );
    if (choice == null || !mounted) return;

    setState(() {
      _selectedAppPackage = choice.packageName;
      _selectedAppName = choice.name;
      _selectedAppIcon = choice.iconBytes;
      _selectedAppIconUrl = choice.iconUrl;
      if (Platform.isIOS) _iosBundleController.text = choice.packageName;
      final storeId = choice.iosStoreId;
      _selectedIosStoreId = storeId == null ? null : 'id$storeId';
    });
    _clearSuggestions();
    _applySuggestions(choice.name, choice.description);
  }

  Future<void> _loadSelectedAppDetails() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    final package = _selectedAppPackage;
    if (package == null || package.isEmpty) return;
    if (Platform.isAndroid) {
      final apps = await _appPicker.loadInstalledApps();
      final match = apps
          .where((a) => a.packageName == package)
          .cast<AppChoice?>()
          .firstWhere((a) => a != null, orElse: () => null);
      if (!mounted || match == null || _selectedAppPackage != package) return;
      setState(() {
        _selectedAppName = match.name;
        _selectedAppIcon = match.iconBytes;
      });
    } else if (Platform.isIOS) {
      final app = await _appPicker.lookupIosApp(package);
      if (!mounted || app == null || _selectedAppPackage != package) return;
      setState(() {
        _selectedAppName = app.name;
        _selectedAppIconUrl = app.iconUrl;
        if (app.iosStoreId != null) {
          _selectedIosStoreId = 'id${app.iosStoreId}';
        }
      });
    }
  }

  Widget _appPlaceholder() {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.primaryContainer,
      child: Icon(Icons.apps_rounded, color: colors.onPrimaryContainer),
    );
  }

  String _labelForType(CalendarType type) {
    switch (type) {
      case CalendarType.website:
        return 'Web';
      case CalendarType.app:
        return 'App';
      case CalendarType.physical:
        return 'Fysisk';
      case CalendarType.email:
        return 'E-mail';
    }
  }
}
