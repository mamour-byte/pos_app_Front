import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ThemeModeNotifier extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  static ThemeModeNotifier of(BuildContext context) =>
      Provider.of<ThemeModeNotifier>(context, listen: false);
}
