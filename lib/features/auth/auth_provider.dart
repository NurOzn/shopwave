import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shopwave/core/app_error.dart';
import 'package:shopwave/core/dio_client.dart';
import 'package:shopwave/features/auth/auth_state.dart';
import 'package:shopwave/features/cart/cart_provider.dart';
import 'package:shopwave/models/user.dart' as app_models;
import 'package:supabase_flutter/supabase_flutter.dart' as supa;

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    final client = ref.watch(supabaseClientProvider);

    
    client.auth.onAuthStateChange.listen((data) async {
      final session = data.session;
      if (session == null) {
        if (state is! AuthStateGuest) {
          state = const AuthStateInitial();
        }
        return;
      }
      final supabaseUser = session.user;
      try {
        final profileData = await client
            .from('profiles')
            .select('name, email')
            .eq('id', supabaseUser.id)
            .maybeSingle();
        final user = app_models.User.fromSupabaseUser(
          supabaseUser,
          profile: profileData,
        );
        state = AuthStateAuthenticated(user);
      } catch (_) {
        final user = app_models.User.fromSupabaseUser(supabaseUser);
        state = AuthStateAuthenticated(user);
      }
    });

   
    final existingSession = client.auth.currentSession;
    if (existingSession != null) {
      final user = app_models.User.fromSupabaseUser(existingSession.user);
      return AuthStateAuthenticated(user);
    }

    return const AuthStateInitial();
  }

  Future<void> login(String email, String password) async {
    state = const AuthStateLoading();
    try {
      final client = ref.read(supabaseClientProvider);
      final response = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final supabaseUser = response.user;
      if (supabaseUser == null) {
        state = const AuthStateError('Login failed. Please try again.');
        return;
      }
      final user = app_models.User.fromSupabaseUser(supabaseUser);
      state = AuthStateAuthenticated(user);
    } on supa.AuthException catch (e) {
      state = AuthStateError(AppError.fromAuthException(e).userMessage);
    } catch (_) {
      state = const AuthStateError('An unexpected error occurred.');
    }
  }

  Future<void> signUp(String email, String password, String name) async {
    state = const AuthStateLoading();
    try {
      final client = ref.read(supabaseClientProvider);
      final response = await client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'name': name.trim()},
      );
      final supabaseUser = response.user;
      if (supabaseUser == null) {
        state = const AuthStateError('Registration failed. Please try again.');
        return;
      }
      final user = app_models.User.fromSupabaseUser(
        supabaseUser,
        profile: {'name': name.trim()},
      );
      state = AuthStateAuthenticated(user);
    } on supa.AuthException catch (e) {
      state = AuthStateError(AppError.fromAuthException(e).userMessage);
    } catch (_) {
      state = const AuthStateError('An unexpected error occurred during registration.');
    }
  }

  Future<void> updateProfile({required String name}) async {
    final client = ref.read(supabaseClientProvider);
    final authState = state;
    if (authState is! AuthStateAuthenticated) return;

    final userId = authState.user.id;
    try {
      await client
          .from('profiles')
          .update({'name': name.trim()})
          .eq('id', userId);

      final updatedUser = app_models.User(
        id: authState.user.id,
        email: authState.user.email,
        name: name.trim(),
      );
      state = AuthStateAuthenticated(updatedUser);
    } on supa.PostgrestException catch (e) {
      throw AppError.fromPostgrestException(e);
    }
  }

  void loginAsGuest() {
    state = const AuthStateGuest();
  }

  Future<void> logout() async {
    final client = ref.read(supabaseClientProvider);
    await client.auth.signOut();
    ref.invalidate(cartProvider);
    state = const AuthStateInitial();
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
