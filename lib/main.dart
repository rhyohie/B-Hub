import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'controllers/app_navigation.dart';
import 'firebase_options.dart';
import 'mock/mock_store.dart';
import 'screens/auth_gate.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const BhHubApp());
}

class BhHubApp extends StatelessWidget {
  const BhHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    // These providers sit above MaterialApp so that screens opened with
    // Navigator.push can still read them.
    return MultiProvider(
      providers: [
        Provider<AuthService>(create: (_) => AuthService()),
        // Mock backend for payments, receipts, readings, and reminders.
        ChangeNotifierProvider<MockStore>(create: (_) => MockStore()),
        ChangeNotifierProvider<AppNavigation>(create: (_) => AppNavigation()),
      ],
      child: MaterialApp(
        title: 'BH Hub',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const AuthGate(),
      ),
    );
  }
}
