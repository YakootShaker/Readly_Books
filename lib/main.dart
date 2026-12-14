import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:readly/config/app_theme.dart';
import 'package:readly/firebase_options.dart';
import 'package:readly/providers/auth_provider.dart';
import 'package:readly/providers/debug_config_provider.dart';
import 'package:readly/providers/discover_provider.dart';
import 'package:readly/providers/shelves_provider.dart';
import 'package:readly/screens/auth_gate.dart';
import 'package:readly/services/app_logger.dart';
import 'package:readly/services/auth_service.dart';
import 'package:readly/services/firestore_service.dart';
import 'package:readly/services/local_cache_service.dart';
import 'package:readly/services/open_library_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const logger = AppLogger();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    logger.logUncaught(
      details.exception,
      details.stack ?? StackTrace.current,
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    logger.logUncaught(error, stack);
    return true;
  };

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  final prefs = await SharedPreferences.getInstance();

  final debugConfigProvider = DebugConfigProvider();
  final authService = AuthService();
  final firestoreService = FirestoreService(logger: logger);
  final cacheService = LocalCacheService(prefs, logger: logger);
  final openLibraryService = OpenLibraryService(
    logger: logger,
    isTimeoutSimulated: () => debugConfigProvider.simulateTimeout,
  );

  final shelvesProvider = ShelvesProvider(
    firestoreService: firestoreService,
    logger: logger,
  );
  final authProvider = AuthProvider(
    authService: authService,
    firestoreService: firestoreService,
    onBeforeSignOut: shelvesProvider.clear,
    logger: logger,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<DebugConfigProvider>.value(
          value: debugConfigProvider,
        ),
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider<ShelvesProvider>.value(value: shelvesProvider),
        Provider<OpenLibraryService>.value(value: openLibraryService),
        Provider<FirestoreService>.value(value: firestoreService),
        ChangeNotifierProvider<DiscoverProvider>(
          create: (_) => DiscoverProvider(
            openLibraryService: openLibraryService,
            cacheService: cacheService,
          ),
        ),
      ],
      child: const ReadlyApp(),
    ),
  );
}

/// Root [MaterialApp] widget for Readly.
class ReadlyApp extends StatelessWidget {
  const ReadlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Readly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const AuthGate(),
    );
  }
}
