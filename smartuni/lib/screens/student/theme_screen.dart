import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';

class ThemeScreen extends StatelessWidget {
  const ThemeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Theme')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            SwitchListTile(
              title: const Text('Dark mode'),
              subtitle: Text(
                themeProvider.isDark
                    ? 'Dark theme is active'
                    : 'Light theme is active',
              ),
              value: themeProvider.isDark,
              onChanged: themeProvider.setDarkMode,
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.light_mode),
              title: const Text('Light mode'),
              trailing: !themeProvider.isDark
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : null,
              onTap: () => themeProvider.setDarkMode(false),
            ),
            ListTile(
              leading: const Icon(Icons.dark_mode),
              title: const Text('Dark mode'),
              trailing: themeProvider.isDark
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : null,
              onTap: () => themeProvider.setDarkMode(true),
            ),
          ],
        ),
      ),
    );
  }
}
