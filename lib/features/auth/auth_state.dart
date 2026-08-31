import 'package:shopwave/models/user.dart';

sealed class AuthState {
  const AuthState();
}

class AuthStateInitial extends AuthState{
  const AuthStateInitial();

}
class AuthStateLoading extends AuthState{
  const AuthStateLoading();
}

class AuthStateAuthenticated extends AuthState {
  final User user;
  const AuthStateAuthenticated(this.user);
}

class AuthStateGuest extends AuthState {
  const AuthStateGuest();
}

class AuthStateError extends AuthState {
  final String message;

  const AuthStateError(this.message);
}