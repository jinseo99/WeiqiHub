import 'package:flutter/material.dart';

class ThemeNotifier extends ChangeNotifier {
  void reloadAppTheme() {
    notifyListeners(); // triggers MaterialApp rebuild if listening
  }
}
