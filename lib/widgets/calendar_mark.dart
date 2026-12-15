import 'package:flutter/material.dart';

import '../models/advent_calendar_entry.dart';
import '../theme/dimensions.dart';

class CalendarMark extends StatelessWidget {
  const CalendarMark({super.key, required this.entry});

  // These feed IDs also identify calendars saved before the logos were bundled.
  static const _bundledIds = {
    'bogide_julekalender_2026',
    'det_ny_teater_julekalender_2026',
    'dk_camp_adventskalender_2026',
    'faglige_seniorer_julekalender_2026',
    'holmen_dirt_julekalender_2026',
    'landbrugslotteriet_julekalender_2026',
    'legekaeden_julekalender_2026',
    'pension_for_alle_julekalender_2026',
    'visit_aarhus_julekalender_2026',
  };

  final AdventCalendarEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = entry.name.trim();
    final fallback = ColoredBox(
      color: colors.primaryContainer,
      child: Center(
        child: name.isEmpty
            ? Icon(
                Icons.calendar_month_outlined,
                color: colors.onPrimaryContainer,
              )
            : Padding(
                padding: const EdgeInsets.all(Dimensions.xs),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    name.characters.first.toUpperCase(),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
      ),
    );

    final bundled = _bundledIds.contains(entry.id)
        ? _logoSurface(
            Image.asset(
              'assets/calendar_logos/${entry.id}.png',
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => fallback,
            ),
          )
        : fallback;
    final url = Uri.tryParse(entry.logo?.trim() ?? '');
    final hasNetworkLogo =
        url != null &&
        (url.scheme == 'http' || url.scheme == 'https') &&
        url.host.isNotEmpty;
    final useBundled =
        _bundledIds.contains(entry.id) &&
        url?.host == 'www.google.com' &&
        url?.path == '/s2/favicons';

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: Dimensions.logo,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Dimensions.controlRadius),
          child: hasNetworkLogo && !useBundled
              ? Image.network(
                  url.toString(),
                  fit: BoxFit.contain,
                  frameBuilder: (_, image, frame, _) =>
                      frame == null ? bundled : _logoSurface(image),
                  errorBuilder: (_, _, _) => bundled,
                )
              : bundled,
        ),
      ),
    );
  }

  Widget _logoSurface(Widget image) => ColoredBox(
    // Brand marks can contain dark strokes even when the system uses dark mode.
    color: Colors.white,
    child: Padding(padding: const EdgeInsets.all(Dimensions.xs), child: image),
  );
}
