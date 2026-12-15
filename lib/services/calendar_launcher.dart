import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_device_apps/flutter_device_apps.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/advent_calendar_entry.dart';
import 'calendar_link.dart';

class CalendarLauncher {
  Future<bool> openEntry(
    BuildContext context,
    AdventCalendarEntry entry, {
    required bool openMapsForPhysical,
  }) async {
    switch (entry.type) {
      case CalendarType.website:
        return _openWebsite(context, entry);
      case CalendarType.app:
        return _openApp(context, entry);
      case CalendarType.physical:
        await _maybeLaunchMaps(entry.location ?? '', openMapsForPhysical);
        return true;
      case CalendarType.email:
        await _handleEmail();
        return true;
    }
  }

  Future<bool> _maybeLaunchMaps(String location, bool enabled) async {
    if (!enabled || location.isEmpty) return false;

    final query = Uri.encodeComponent(location);
    final candidates = [
      Uri.parse('geo:0,0?q=$query'),
      Uri.parse('https://www.google.com/maps/search/?api=1&query=$query'),
      Uri.parse('https://maps.apple.com/?q=$query'),
    ];

    for (final uri in candidates) {
      if (await _launch(uri)) return true;
    }
    return false;
  }

  Future<bool> _openWebsite(
    BuildContext context,
    AdventCalendarEntry entry,
  ) async {
    final uri = parseCalendarLink(entry.url);
    if (uri == null) {
      _showSnack(context, 'Ingen URL fundet for denne kalender.');
      return false;
    }

    if (await _launch(uri)) return true;
    if (context.mounted) _showSnack(context, 'Kunne ikke åbne linket.');
    return false;
  }

  Future<bool> _openApp(BuildContext context, AdventCalendarEntry entry) async {
    if (Platform.isAndroid && (entry.appPackage ?? '').isNotEmpty) {
      try {
        if (await FlutterDeviceApps.openApp(entry.appPackage!)) return true;
      } catch (_) {
        // Continue to the store or the saved link.
      }
    }
    if (Platform.isIOS && (entry.iosBundleId ?? '').isNotEmpty) {
      final schemeUri = Uri.tryParse('${entry.iosBundleId}://');
      if (schemeUri != null && await _launch(schemeUri)) return true;
    }

    // Fallback 1: butik fra app/bundle id.
    String? storeLink;
    if (Platform.isAndroid && (entry.appPackage ?? '').isNotEmpty) {
      storeLink = _storeLinkFromPackage(
        appPackage: entry.appPackage,
        iosBundleId: null,
      );
    } else if (Platform.isIOS && (entry.iosStoreLink ?? '').isNotEmpty) {
      storeLink = _iosStoreLink(entry.iosStoreLink!);
    }
    final storeUri = parseCalendarLink(storeLink);
    if (storeUri != null && await _launch(storeUri)) return false;

    // Fallback 2: deep link / manuel url.
    final uri = parseCalendarLink(entry.url);
    if (uri == null) {
      if (context.mounted) {
        _showSnack(context, 'Tilføj et link eller app-id for at åbne.');
      }
      return false;
    }

    if (await _launch(uri)) return true;
    if (context.mounted) {
      _showSnack(context, 'Kunne ikke åbne app eller butik.');
    }
    return false;
  }

  String? _storeLinkFromPackage({String? appPackage, String? iosBundleId}) {
    if ((appPackage ?? '').isNotEmpty) {
      return 'https://play.google.com/store/apps/details?id=$appPackage';
    }

    if ((iosBundleId ?? '').isNotEmpty) {
      return 'https://apps.apple.com/app/id$iosBundleId';
    }

    return null;
  }

  String _iosStoreLink(String id) {
    if (id.startsWith('https://')) return id;
    return 'https://apps.apple.com/dk/app/$id';
  }

  Future<void> _handleEmail() async {
    if (Platform.isAndroid) {
      final intent = Uri.parse(
        'intent:#Intent;action=android.intent.action.MAIN;category=android.intent.category.APP_EMAIL;end',
      );
      await _launch(intent);
    }
  }

  Future<bool> _launch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  void _showSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
