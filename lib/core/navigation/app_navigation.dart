import 'package:flutter/material.dart';

import '../../main.dart';
import '../../views/auth/login.dart';

void navigateToLogin(BuildContext context) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const LoginPage()),
    (route) => false,
  );
}

void navigateToMainApp(
  BuildContext context, {
  int initialIndex = 0,
}) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(
      builder: (_) => MainApp(initialIndex: initialIndex),
    ),
    (route) => false,
  );
}
