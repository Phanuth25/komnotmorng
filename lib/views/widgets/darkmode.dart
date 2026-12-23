import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:komnotmorng2/core/theme_controller.dart';

/// Lets the user pick Auto, Light or Dark. The choice is saved.
class DarkModeTile extends StatelessWidget {
  const DarkModeTile({super.key});

  static const _labels = {
    ThemeMode.system: 'Auto',
    ThemeMode.light: 'Off',
    ThemeMode.dark: 'On',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Get.find<ThemeController>();

    return Obx(() {
      final current = theme.mode.value;

      return ExpansionTile(
        leading: const Icon(Icons.dark_mode_outlined),
        title: const Text('Dark mode'),
        subtitle: Text(_labels[current]!),
        children: [
          for (final option in _labels.entries)
            ListTile(
              contentPadding: const EdgeInsets.only(left: 72, right: 16),
              title: Text(option.value),
              selected: option.key == current,
              trailing: option.key == current ? const Icon(Icons.check) : null,
              onTap: () => theme.setMode(option.key),
            ),
        ],
      );
    });
  }
}
