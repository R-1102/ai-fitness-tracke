import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth_bloc.dart';
import '../../../../shared/widgets/scope.dart';
import '../../../home/presentation/screens/home_shell.dart';
import 'profile_setup_screen.dart';
import 'welcome_screen.dart';

/// Decides what to show based on auth + profile state:
/// signed out -> Welcome, profile incomplete -> Setup, otherwise -> Home.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) => switch (state) {
        AuthInitial() => const _Loading(),
        AuthUnauthenticated() => const WelcomeScreen(),
        AuthProfileIncomplete(:final profile) => ProfileSetupScreen(profile: profile),
        AuthAuthenticated(:final profile) => ProfileScope(
            profile: profile,
            child: const HomeShell(),
          ),
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
