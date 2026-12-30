import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Top-level destinations of a workspace.
///
/// Projects and Services use different icons on compact and wide layouts
/// because the reference PNGs do.
enum AppSection {
  home(
    path: 'home',
    label: 'Home',
    title: 'Overview',
    subtitle: 'Your local-first developer infrastructure.',
    icon: LucideIcons.house,
    selectedCompactIcon: Icons.home_rounded,
  ),
  projects(
    path: 'projects',
    label: 'Projects',
    subtitle: 'Manage and deploy your applications.',
    icon: LucideIcons.layers,
    compactIcon: LucideIcons.folder,
  ),
  services(
    path: 'services',
    label: 'Services',
    subtitle: 'Connect and manage your infrastructure services.',
    icon: LucideIcons.box,
    compactIcon: LucideIcons.layers,
  ),
  activity(
    path: 'activity',
    label: 'Activity',
    subtitle: 'A timeline of your projects and infrastructure.',
    icon: LucideIcons.activity,
  ),
  settings(
    path: 'settings',
    label: 'Settings',
    subtitle: 'Manage your security, preferences, and data.',
    icon: LucideIcons.settings,
    selectedCompactIcon: Icons.settings_rounded,
  ),
  terminal(
    path: 'tools/terminal',
    label: 'Terminal',
    icon: LucideIcons.terminal,
  ),
  sqlEditor(
    path: 'tools/sql-editor',
    label: 'SQL Editor',
    icon: LucideIcons.database,
  ),
  apiClient(
    path: 'tools/api-client',
    label: 'API Client',
    icon: LucideIcons.webhook,
  );

  const AppSection({
    required this.path,
    required this.label,
    required this.icon,
    String? title,
    this.subtitle,
    IconData? compactIcon,
    IconData? selectedCompactIcon,
  }) : title = title ?? label,
       compactIcon = compactIcon ?? icon,
       selectedCompactIcon = selectedCompactIcon ?? compactIcon ?? icon;

  final String path;
  final String label;
  final String title;
  final String? subtitle;
  final IconData icon;
  final IconData compactIcon;

  /// Filled for Home and Settings, as in the references.
  final IconData selectedCompactIcon;

  /// Bottom bar order. The sidebar moves Settings to its own footer.
  static const primary = [home, projects, services, activity, settings];
  static const tools = [terminal, sqlEditor, apiClient];

  /// The section [path] belongs to, pages below it included.
  static AppSection? fromPath(String path) => values
      .where((s) => path == s.path || path.startsWith('${s.path}/'))
      .firstOrNull;
}
