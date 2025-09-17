import 'package:flutter/material.dart';
import 'package:wqhub/settings/settings_page.dart';

class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () {
        Navigator.pushNamed(
          context,
          SettingsPage.routeName,
        );
      },
      icon: Icon(Icons.settings),
    );
  }
}
