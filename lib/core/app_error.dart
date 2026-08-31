import 'package:supabase_flutter/supabase_flutter.dart' show AuthException, PostgrestException;

sealed class AppError implements Exception {
  final String userMessage;
  const AppError(this.userMessage);

  const factory AppError.network(String userMessage) = NetworkError;
  const factory AppError.auth(String userMessage) = AuthError;
  const factory AppError.server(String userMessage) = ServerError;
  const factory AppError.validation(String userMessage) = ValidationError;
  factory AppError.unknown(String userMessage, {Object? original}) =
      UnknownError;

  factory AppError.fromAuthException(AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('invalid login') || msg.contains('invalid credentials')) {
      return const AppError.auth('Incorrect email or password. Please try again.');
    }
    if (msg.contains('email not confirmed')) {
      return const AppError.auth('Please confirm your email before logging in.');
    }
    return AppError.auth(e.message);
  }

  factory AppError.fromPostgrestException(PostgrestException e) {
    final code = int.tryParse(e.code ?? '') ?? 0;
    if (code == 401 || e.code == 'PGRST301') {
      return const AppError.auth('Your session has expired. Please log in again.');
    }
    if (code >= 500) {
      return const AppError.server('Something went wrong on our end. Please try again later.');
    }
    return AppError.server(e.message);
  }

  @override
  String toString() => 'AppError($runtimeType): $userMessage';
}

class NetworkError extends AppError {
  const NetworkError(super.userMessage);
}

class AuthError extends AppError {
  const AuthError(super.userMessage);
}

class ServerError extends AppError {
  const ServerError(super.userMessage);
}

class ValidationError extends AppError {
  const ValidationError(super.userMessage);
}

class UnknownError extends AppError {
  final Object? original;
  const UnknownError(super.userMessage, {this.original});
}

extension AppErrorX on AppError {
  bool get isRetryable => switch (this) {
    NetworkError() => true,
    ServerError() => true,
    AuthError() => false,
    ValidationError() => false,
    UnknownError() => false,
  };

  bool get requiresLogout => this is AuthError;
}