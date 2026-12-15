import 'package:flutter/material.dart';
import 'package:get/get.dart';

class DarkModeTile extends StatelessWidget {
  const DarkModeTile({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ExpansionTile(
      leading: const Icon(Icons.dark_mode_outlined),
      title: const Text('Dark mode'),
      subtitle: Text(isDark ? 'On' : 'Off'),
      children: [
        _option('Off', ThemeMode.light, !isDark),
        _option('On', ThemeMode.dark, isDark),
      ],
    );
  }

  Widget _option(String label, ThemeMode mode, bool selected) {
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 72, right: 16),
      title: Text(label),
      trailing: selected ? const Icon(Icons.check) : null,
      onTap: () => Get.changeThemeMode(mode),
    );
  }
}
