import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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
    icon: LucideIcons.workflow,
  );

  const AppSection({
    required this.path,
    required this.label,
    required this.icon,
    String? title,
    this.subtitle,
    IconData? compactIcon,
  }) : title = title ?? label,
       compactIcon = compactIcon ?? icon;

  final String path;
  final String label;
  final String title;
  final String? subtitle;
  final IconData icon;
  final IconData compactIcon;

  /// Bottom bar order. The sidebar moves Settings to its own footer.
  static const primary = [home, projects, services, activity, settings];
  static const tools = [terminal, sqlEditor, apiClient];

  static AppSection? fromPath(String path) =>
      values.where((s) => s.path == path).firstOrNull;
}
