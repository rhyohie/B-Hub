import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../widgets/common.dart';
import 'landlord/landlord_shell.dart';
import 'login_screen.dart';
import 'tenant/tenant_shell.dart';

/// Chooses the first screen: login, the landlord interface, or the tenant
/// interface, depending on who is signed in and the role stored in Firestore.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    return StreamBuilder<User?>(
      stream: auth.authChanges,
      builder: (context, authSnap) {
        if (authSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final firebaseUser = authSnap.data;
        if (firebaseUser == null) return const LoginScreen();

        return StreamBuilder<AppUser?>(
          stream: auth.watchProfile(firebaseUser.uid),
          builder: (context, profileSnap) {
            if (profileSnap.hasError) {
              return Scaffold(
                appBar: bhAppBar(context, 'BH Hub', showSignOut: true),
                body: const MessageView(
                  'Could not load your profile. Check your connection and try again.',
                  icon: Icons.error_outline,
                ),
              );
            }
            final profile = profileSnap.data;
            if (profile == null) {
              return Scaffold(
                appBar: bhAppBar(context, 'BH Hub', showSignOut: true),
                body: const Center(child: CircularProgressIndicator()),
              );
            }
            return profile.role == UserRole.landlord
                ? LandlordShell(key: ValueKey(profile.uid), user: profile)
                : TenantShell(key: ValueKey(profile.uid), user: profile);
          },
        );
      },
    );
  }
}
