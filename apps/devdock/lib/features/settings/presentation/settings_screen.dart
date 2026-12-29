import 'dart:async';

import 'package:devdock/app/providers.dart';
import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/features/backup/presentation/backup_actions.dart';
import 'package:devdock/features/lock/application/lock_controller.dart';
import 'package:devdock/features/lock/domain/device_auth.dart';
import 'package:devdock/features/lock/presentation/unlock_screen.dart';
import 'package:devdock/features/settings/application/settings_controller.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/page_header.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Reference 07C.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  static const _themes = {
    AppearanceMode.dark: 'Dark',
    AppearanceMode.light: 'Light',
    AppearanceMode.system: 'System',
  };

  /// One action at a time, so a double tap cannot open two dialogs.
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on Exception {
      if (mounted) showMessage(context, 'Could not save. Try again.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _change(DeviceSettings Function(DeviceSettings) edit) =>
      ref.read(settingsProvider.notifier).change(edit);

  Future<void> _setAppLock(bool enabled) async {
    final result = await ref
        .read(lockProvider.notifier)
        .setAppLock(enabled: enabled);
    final message = authMessage(result);
    if (message != null && mounted) showMessage(context, message);
  }

  Future<void> _chooseAutoLock(Duration current) async {
    final chosen = await showChoice(
      context,
      title: 'Auto-lock',
      value: current,
      options: {
        for (final d in DeviceSettings.autoLockChoices) d: '${d.inMinutes} min',
      },
    );
    if (chosen != null) await _change((s) => s.copyWith(autoLock: chosen));
  }

  Future<void> _chooseTheme(AppearanceMode current) async {
    final chosen = await showChoice(
      context,
      title: 'Appearance',
      value: current,
      options: _themes,
    );
    if (chosen != null) await _change((s) => s.copyWith(appearance: chosen));
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final environment = ref.watch(appEnvironmentProvider);
    final DeviceAuth auth = environment.deviceAuth;
    const section = AppSection.settings;

    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: EdgeInsets.all(
          constraints.maxWidth < 600 ? AppSpacing.lg : AppSpacing.xxxl,
        ),
        children: [
          Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(title: section.title, subtitle: section.subtitle),
                  _Group(
                    title: 'Security',
                    rows: [
                      if (auth.isSupported) ...[
                        _Row.toggle(
                          icon: LucideIcons.fingerprintPattern,
                          title: 'Biometric lock',
                          subtitle: 'Use fingerprint or face unlock',
                          value: settings.appLock,
                          onChanged: (v) => _run(() => _setAppLock(v)),
                        ),
                        _Row(
                          icon: LucideIcons.lock,
                          title: 'Auto-lock',
                          subtitle: 'Lock the app after inactivity',
                          value: settings.appLock
                              ? '${settings.autoLock.inMinutes} min'
                              : 'Off',
                          // Needs a way to unlock again.
                          onTap: settings.appLock
                              ? () => _run(
                                  () => _chooseAutoLock(settings.autoLock),
                                )
                              : () => showMessage(
                                  context,
                                  'Turn on Biometric lock first.',
                                ),
                        ),
                      ],
                      _Row.toggle(
                        icon: LucideIcons.eyeOff,
                        title: 'Read-only mode',
                        subtitle: 'Prevent changes to projects and services',
                        value: settings.readOnly,
                        onChanged: (v) =>
                            _run(() => _change((s) => s.copyWith(readOnly: v))),
                      ),
                    ],
                  ),
                  _Group(
                    title: 'Preferences',
                    rows: [
                      _Row(
                        icon: LucideIcons.moon,
                        title: 'Appearance',
                        subtitle: 'App theme',
                        value: _themes[settings.appearance]!,
                        onTap: () =>
                            _run(() => _chooseTheme(settings.appearance)),
                      ),
                      _Row(
                        icon: LucideIcons.bell,
                        title: 'Notifications',
                        subtitle: 'Deployments, alerts, and updates',
                        value: environment.isDemo ? 'On' : 'Off',
                        onTap: () => unawaited(
                          showAppOverlay<void>(
                            context,
                            title: 'Notifications',
                            builder: (_) => const StateMessage(
                              icon: LucideIcons.bell,
                              title: 'Not available yet',
                              message:
                                  'This version does not send notifications.',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  _Group(
                    title: 'Data',
                    rows: [
                      _Row(
                        icon: LucideIcons.upload,
                        title: 'Export backup',
                        subtitle: 'Download your DevDock data',
                        onTap: () => _run(() => exportBackup(context, ref)),
                      ),
                      _Row(
                        icon: LucideIcons.download,
                        title: 'Import backup',
                        subtitle: 'Restore from a backup file',
                        onTap: () => _run(() => importBackup(context, ref)),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxxl),
                  Text(
                    'DevDock • Open source',
                    textAlign: TextAlign.center,
                    style: context.text.bodySmall?.copyWith(
                      color: context.colors.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: AppSpacing.lg),
      Semantics(
        header: true,
        child: Text(title, style: context.text.titleMedium),
      ),
      const SizedBox(height: AppSpacing.sm),
      AppCard.rows(children: rows),
    ],
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.value,
  }) : toggled = null;

  _Row.toggle({
    required this.icon,
    required this.title,
    required this.subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) : toggled = value,
       value = null,
       onTap = (() => onChanged(!value));

  final IconData icon;
  final String title;
  final String subtitle;
  final String? value;
  final bool? toggled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: toggled == null,
      toggled: toggled,
      child: TapSurface(
        onTap: onTap,
        radius: 0,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Icon(icon, size: 24),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.text.titleSmall),
                    Text(subtitle, style: context.text.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              if (toggled != null)
                _SwitchMark(on: toggled!)
              else ...[
                if (value != null) ...[
                  Text(value!, style: context.text.bodyMedium),
                  const SizedBox(width: AppSpacing.sm),
                ],
                const Icon(LucideIcons.chevronRight, size: 20),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

/// Shows the state only: the whole row is the target and speaks for it.
class _SwitchMark extends StatelessWidget {
  const _SwitchMark({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 150),
      width: 44,
      height: 26,
      padding: const EdgeInsets.all(3),
      alignment: on ? Alignment.centerRight : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: on
            ? colors.success
            : colors.secondary.withValues(alpha: dark ? .4 : .8),
        borderRadius: BorderRadius.circular(13),
      ),
      child: const DecoratedBox(
        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: SizedBox.square(dimension: 20),
      ),
    );
  }
}
