import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:readly/providers/auth_provider.dart';
import 'package:readly/providers/shelves_provider.dart';
import 'package:readly/screens/auth_screen.dart';
import 'package:readly/screens/main_shell.dart';

/// Root authentication gate routing between [AuthScreen] and [MainShell].
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthProvider, String?>((a) => a.user?.uid);
    final shelves = context.read<ShelvesProvider>();

    if (user == null) {
      if (shelves.boundUid != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          shelves.clear();
        });
      }
      return const AuthScreen();
    }

    if (shelves.boundUid != user) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        shelves.bindUser(user);
      });
    }
    return const MainShell();
  }
}
