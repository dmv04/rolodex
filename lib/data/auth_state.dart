import 'package:equatable/equatable.dart';
import 'package:rolodex/data/auth/auth_user.dart';

sealed class AuthState extends Equatable {
  const AuthState();
}

final class AuthChecking extends AuthState {
  const AuthChecking();

  @override
  List<Object?> get props => [];
}

final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({this.message});
  final String? message;

  @override
  List<Object?> get props => [message];
}

final class AuthLoggingIn extends AuthState {
  const AuthLoggingIn();

  @override
  List<Object?> get props => [];
}

final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);
  final AuthUser user;

  @override
  List<Object?> get props => [user];
}
