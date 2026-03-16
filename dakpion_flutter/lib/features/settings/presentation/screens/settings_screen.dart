import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/theme_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          // Theme
          _SectionHeader(title: 'Appearance'),
          ListTile(leading: const Icon(Icons.dark_mode), title: const Text('Theme'), subtitle: Text(_themeLabel(themeMode)), trailing: const Icon(Icons.chevron_right), onTap: () => _showThemePicker(context, ref, themeMode)),

          const Divider(),
          _SectionHeader(title: 'Account'),
          ListTile(leading: const Icon(Icons.person), title: const Text('Profile'), trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/profile')),
          ListTile(leading: const Icon(Icons.notifications), title: const Text('Notifications'), trailing: const Icon(Icons.chevron_right), onTap: () {}),
          ListTile(leading: const Icon(Icons.lock), title: const Text('Privacy'), trailing: const Icon(Icons.chevron_right), onTap: () {}),
          ListTile(leading: const Icon(Icons.devices), title: const Text('Linked Devices'), trailing: const Icon(Icons.chevron_right), onTap: () {}),

          const Divider(),
          _SectionHeader(title: 'About'),
          ListTile(leading: const Icon(Icons.info), title: const Text('About Dakpion Chat'), subtitle: const Text('Version 1.0.0')),

          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.error),
            title: const Text('Logout', style: TextStyle(color: AppColors.error)),
            onTap: () => _confirmLogout(context, ref),
          ),
        ],
      ),
    );
  }

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return 'System';
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
    }
  }

  void _showThemePicker(BuildContext context, WidgetRef ref, ThemeMode current) {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Theme'),
        children: ThemeMode.values.map((mode) {
          return RadioListTile<ThemeMode>(
            value: mode,
            groupValue: current,
            title: Text(_themeLabel(mode)),
            onChanged: (val) {
              if (val != null) {
                ref.read(themeModeProvider.notifier).setTheme(val);
              }
              Navigator.pop(ctx);
            },
          );
        }).toList(),
      ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 13),
      ),
    );
  }
}
