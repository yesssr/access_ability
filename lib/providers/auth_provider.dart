// Tujuan: State auth Riverpod, inisialisasi sesi, role redirect signal, register/login/logout, dan update profil user.
// Caller: app router, auth screens, profile screen.
// Dependensi: AuthRepository via app_providers.
// Main Functions: AuthNotifier.initialize/login/loginWithGoogleMobile/registerUser/registerProvider/updateCurrentUser/logout/clearFieldError/clearErrors.
// Side Effects: Memicu HTTP auth/profile melalui repository, sinkronisasi push notification device token lewat service, dan update state UI; registrasi provider sukses tidak langsung membuat sesi login aktif, dan operasi auth menjaga state initialized agar router tidak melempar user ke landing saat error backend terjadi.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user.dart';
import 'app_providers.dart';

class AuthState {
  const AuthState({
    this.user,
    this.loading = false,
    this.googleLoading = false,
    this.initialized = false,
    this.error,
    this.fieldErrors = const {},
  });

  final User? user;
  final bool loading;
  final bool googleLoading;
  final bool initialized;
  final String? error;
  final Map<String, String> fieldErrors;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    User? user,
    bool? loading,
    bool? googleLoading,
    bool? initialized,
    String? error,
    Map<String, String>? fieldErrors,
    bool clearError = false,
  }) {
    return AuthState(
      user: user ?? this.user,
      loading: loading ?? this.loading,
      googleLoading: googleLoading ?? this.googleLoading,
      initialized: initialized ?? this.initialized,
      error: clearError ? null : (error ?? this.error),
      fieldErrors: fieldErrors ?? this.fieldErrors,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this.ref) : super(const AuthState());

  final Ref ref;

  Future<void> initialize() async {
    state = state.copyWith(loading: true, clearError: true);
    final repo = ref.read(authRepositoryProvider);
    final token = await repo.loadToken();
    final user = await repo.loadCurrentUser();
    if (token != null && token.isNotEmpty && user != null) {
      state = AuthState(user: user, initialized: true, loading: false);
      return;
    }
    state = const AuthState(initialized: true, loading: false);
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(
      loading: true,
      initialized: true,
      clearError: true,
    );
    final repo = ref.read(authRepositoryProvider);
    try {
      final user = await repo.login(email, password);
      state = AuthState(user: user, initialized: true, loading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        loading: false,
        initialized: true,
        error: repo.parseError(e),
      );
      return false;
    }
  }

  Future<bool> loginWithGoogleMobile() async {
    state = state.copyWith(
      googleLoading: true,
      initialized: true,
      clearError: true,
    );
    final repo = ref.read(authRepositoryProvider);
    try {
      final user = await repo.loginWithGoogleMobile();
      state = AuthState(user: user, initialized: true, googleLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        googleLoading: false,
        initialized: true,
        error: repo.parseError(e),
      );
      return false;
    }
  }

  Future<bool> registerUser({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
  }) async {
    state = state.copyWith(
      loading: true,
      initialized: true,
      clearError: true,
    );
    final repo = ref.read(authRepositoryProvider);
    try {
      final user = await repo.registerUser(
        fullName: fullName,
        email: email,
        password: password,
        phoneNumber: phoneNumber,
      );
      state = AuthState(user: user, initialized: true, loading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        loading: false,
        initialized: true,
        error: repo.parseError(e),
      );
      return false;
    }
  }

  Future<bool> registerProvider({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
    required String provinceId,
    required String provinceName,
    required String regencyId,
    required String regencyName,
    required String baseLocationCity,
    required num pricePerHour,
    String? yearsExperience,
    String? bio,
    required List<int> providerSpecializationIds,
    required File profileImage,
    required File certificateFile,
    void Function(int sentBytes, int totalBytes)? onSendProgress,
  }) async {
    state = state.copyWith(
      loading: true,
      initialized: true,
      clearError: true,
    );
    final repo = ref.read(authRepositoryProvider);
    try {
      await repo.registerProvider(
        fullName: fullName,
        email: email,
        password: password,
        phoneNumber: phoneNumber,
        provinceId: provinceId,
        provinceName: provinceName,
        regencyId: regencyId,
        regencyName: regencyName,
        baseLocationCity: baseLocationCity,
        pricePerHour: pricePerHour,
        yearsExperience: yearsExperience,
        bio: bio,
        providerSpecializationIds: providerSpecializationIds,
        profileImage: profileImage,
        certificateFile: certificateFile,
        onSendProgress: onSendProgress,
      );
      state = const AuthState(initialized: true, loading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        loading: false,
        initialized: true,
        error: repo.parseError(e),
        fieldErrors: repo.parseFieldErrors(e),
      );
      return false;
    }
  }

  void clearFieldError(String fieldName) {
    if (state.fieldErrors.isEmpty) return;
    if (!state.fieldErrors.containsKey(fieldName)) return;

    final updated = Map<String, String>.from(state.fieldErrors)
      ..remove(fieldName);
    state = state.copyWith(fieldErrors: updated, clearError: updated.isEmpty);
  }

  void clearErrors() {
    if (state.error == null && state.fieldErrors.isEmpty) {
      return;
    }
    state = state.copyWith(
      error: null,
      fieldErrors: const {},
      clearError: true,
    );
  }

  Future<void> logout() async {
    await ref.read(pushNotificationServiceProvider).unregisterCurrentUserDevices();
    await ref.read(authRepositoryProvider).logout();
    state = const AuthState(initialized: true);
  }

  Future<bool> updateCurrentUser({
    String? fullName,
    String? phoneNumber,
    File? profileImage,
  }) async {
    state = state.copyWith(
      loading: true,
      initialized: true,
      clearError: true,
    );
    final repo = ref.read(authRepositoryProvider);
    try {
      final user = await repo.updateCurrentUser(
        fullName: fullName,
        phoneNumber: phoneNumber,
        profileImage: profileImage,
      );
      state = AuthState(user: user, initialized: true, loading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        loading: false,
        initialized: true,
        error: repo.parseError(e),
      );
      return false;
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});
