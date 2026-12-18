import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rolodex/data/auth_cubit.dart';
import 'package:rolodex/data/auth_state.dart';
import 'package:rolodex/screens/groups_screen.dart';
import 'package:rolodex/screens/login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) => switch (state) {
        AuthChecking() => const CupertinoPageScaffold(
          child: Center(child: CupertinoActivityIndicator()),
        ),
        AuthUnauthenticated(:final message) => LoginScreen(message: message),
        AuthLoggingIn() => const LoginScreen(isLoading: true),
        AuthAuthenticated() => const GroupsScreen(),
      },
    );
  }
}
