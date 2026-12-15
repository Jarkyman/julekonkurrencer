import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../theme/dimensions.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.onOpenNotifications,
    required this.onOpenPredefined,
    required this.onShowAbout,
    required this.openMapsEnabled,
    required this.onToggleOpenMaps,
  });

  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenPredefined;
  final VoidCallback onShowAbout;
  final bool openMapsEnabled;
  final ValueChanged<bool> onToggleOpenMaps;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: Dimensions.lg),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Dimensions.gutter,
                Dimensions.sm,
                Dimensions.gutter,
                Dimensions.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(
                      Dimensions.controlRadius,
                    ),
                    child: Image.asset(
                      'assets/icon.png',
                      width: Dimensions.control,
                      height: Dimensions.control,
                    ),
                  ),
                  const SizedBox(height: Dimensions.md),
                  Text('Julekonkurrencer', style: theme.textTheme.titleLarge),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.calendar_month_outlined),
              title: const Text('Find julekalendere'),
              onTap: () {
                Navigator.of(context).pop();
                onOpenPredefined();
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications_none_rounded),
              title: const Text('Påmindelser'),
              onTap: () {
                Navigator.of(context).pop();
                onOpenNotifications();
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Om appen'),
              onTap: () {
                Navigator.of(context).pop();
                onShowAbout();
              },
            ),
            const Padding(
              padding: EdgeInsets.symmetric(
                horizontal: Dimensions.gutter,
                vertical: Dimensions.md,
              ),
              child: Divider(),
            ),
            SwitchListTile(
              title: const Text('Åbn lokation på kort'),
              subtitle: const Text(
                'Vis stedet på et kort, når du trykker på en fysisk kalender med en lokation.',
              ),
              value: openMapsEnabled,
              onChanged: onToggleOpenMaps,
            ),
            FutureBuilder<PackageInfo>(
              future: PackageInfo.fromPlatform(),
              builder: (context, snapshot) {
                final version = snapshot.data?.version;
                return Padding(
                  padding: const EdgeInsets.all(Dimensions.gutter),
                  child: Text(
                    version == null
                        ? 'Hartvig Solutions'
                        : 'Hartvig Solutions · v$version',
                    style: theme.textTheme.bodySmall,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
