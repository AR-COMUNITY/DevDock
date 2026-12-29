import 'package:devdock/catalog/catalog_sections.dart';
import 'package:devdock/ui/theme/app_theme.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/menus.dart';
import 'package:devdock/ui/widgets/page_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shows every shared widget in every state, with theme and text scale.
class CatalogApp extends StatefulWidget {
  const CatalogApp({this.mode = ThemeMode.dark, super.key});

  final ThemeMode mode;

  @override
  State<CatalogApp> createState() => _CatalogAppState();
}

class _CatalogAppState extends State<CatalogApp> {
  late ThemeMode _mode = widget.mode;

  /// Null follows the system setting.
  double? _scale;

  @override
  Widget build(BuildContext context) => ProviderScope(
    child: MaterialApp(
      title: 'DevDock catalog',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: _mode,
      builder: (context, child) => _scale == null
          ? child!
          : MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(_scale!)),
              child: child!,
            ),
      home: Builder(
        builder: (context) => Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: EdgeInsets.all(
                  constraints.maxWidth < 600 ? AppSpacing.lg : AppSpacing.xxxl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const PageHeader(
                      title: 'Catalog',
                      subtitle: 'Every shared widget and its states.',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.md,
                      children: [
                        IconSegments<ThemeMode>(
                          value: _mode,
                          onChanged: (mode) => setState(() => _mode = mode),
                          segments: const [
                            IconSegment(
                              value: ThemeMode.dark,
                              icon: LucideIcons.moon,
                              label: 'Dark',
                            ),
                            IconSegment(
                              value: ThemeMode.light,
                              icon: LucideIcons.sun,
                              label: 'Light',
                            ),
                          ],
                        ),
                        AppSelect<double?>(
                          label: 'Text scale',
                          icon: LucideIcons.aLargeSmall,
                          value: _scale,
                          options: {
                            null: 'System',
                            1: '100%',
                            1.3: '130%',
                            2: '200%',
                          },
                          onChanged: (scale) => setState(() => _scale = scale),
                        ),
                      ],
                    ),
                    for (final (title, section) in catalogSections) ...[
                      const SizedBox(height: AppSpacing.xxxl),
                      Semantics(
                        header: true,
                        child: Text(title, style: context.text.titleLarge),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      section,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
