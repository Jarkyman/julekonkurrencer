import 'dart:async';

import 'package:flutter/material.dart';

import '../services/app_picker.dart';
import '../theme/dimensions.dart';

class AppChoiceSheet extends StatefulWidget {
  const AppChoiceSheet({
    super.key,
    required this.initialQuery,
    required this.initialResults,
    required this.search,
    this.selectedPackage,
  });

  final String initialQuery;
  final List<AppChoice> initialResults;
  final FutureOr<List<AppChoice>> Function(String query) search;
  final String? selectedPackage;

  @override
  State<AppChoiceSheet> createState() => _AppChoiceSheetState();
}

class _AppChoiceSheetState extends State<AppChoiceSheet> {
  late List<AppChoice> _results = widget.initialResults;
  int _searchVersion = 0;

  Future<void> _search(String query) async {
    final version = ++_searchVersion;
    final results = await widget.search(query);
    if (mounted && version == _searchVersion) {
      setState(() => _results = results);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: FractionallySizedBox(
          heightFactor: 0.85,
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  Dimensions.gutter,
                  Dimensions.xs,
                  Dimensions.gutter,
                  Dimensions.md,
                ),
                sliver: SliverToBoxAdapter(
                  child: TextFormField(
                    initialValue: widget.initialQuery,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      labelText: 'Søg efter app',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: _search,
                  ),
                ),
              ),
              if (_results.isEmpty)
                const SliverToBoxAdapter(
                  child: Center(child: Text('Ingen apps fundet')),
                )
              else
                SliverList.separated(
                  itemCount: _results.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, index) {
                    final app = _results[index];
                    return ListTile(
                      leading: _AppChoiceIcon(app: app),
                      title: Text(app.name),
                      subtitle: Text(app.packageName),
                      selected: app.packageName == widget.selectedPackage,
                      onTap: () => Navigator.of(context).pop(app),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppChoiceIcon extends StatelessWidget {
  const _AppChoiceIcon({required this.app});

  final AppChoice app;

  @override
  Widget build(BuildContext context) {
    const fallback = Icon(Icons.apps_rounded);
    final bytes = app.iconBytes;
    final url = app.iconUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Dimensions.sm),
      child: SizedBox.square(
        dimension: Dimensions.xxl,
        child: bytes != null
            ? Image.memory(
                bytes,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              )
            : url != null
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              )
            : fallback,
      ),
    );
  }
}
