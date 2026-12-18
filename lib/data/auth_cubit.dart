import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rolodex/data/api/api_failure.dart';
import 'package:rolodex/data/auth/auth_repository.dart';
import 'package:rolodex/data/auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._authRepository) : super(const AuthChecking());

  final AuthRepository _authRepository;

  Future<void> checkSession() async {
    emit(const AuthChecking());
    try {
      final user = await _authRepository.restoreSession();
      if (isClosed) return;

      emit(
        user == null ? const AuthUnauthenticated() : AuthAuthenticated(user),
      );
    } on ApiFailure catch (failure) {
      if (isClosed) return;
      emit(AuthUnauthenticated(message: failure.message));
    }
  }

  Future<void> login(String username, String password) async {
    emit(const AuthLoggingIn());
    try {
      final user = await _authRepository.login(
        username: username,
        password: password,
      );
      if (isClosed) return;

      emit(AuthAuthenticated(user));
    } on ApiFailure catch (failure) {
      if (isClosed) return;
      emit(AuthUnauthenticated(message: failure.message));
    }
  }

  Future<void> logout() async {
    await _authRepository.logout();
    if (isClosed) return;

    emit(const AuthUnauthenticated());
  }
}
