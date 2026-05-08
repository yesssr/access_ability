// Tujuan: Mengelola state dashboard provider untuk profil, sertifikat, availability, dan spesialisasi termasuk update lokasi provider.
// Caller: Provider dashboard tabs.
// Dependensi: providerRepositoryProvider, model ProviderProfile/ProviderCertificate/ProviderAvailability.
// Main Functions: currentProviderProfileProvider, profileEditProvider, certificateUploadProvider, availabilityManagementProvider, specializationManagementProvider.
// Side Effects: Refresh provider profile/certificate/specialization setelah mutasi API, termasuk invalidasi saat province/regency diubah.

import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/provider.dart';
import '../models/certificate.dart';
import 'app_providers.dart';

final currentProviderProfileProvider =
    FutureProvider.autoDispose<ProviderProfile>((ref) async {
      return ref.watch(providerRepositoryProvider).getCurrentProviderProfile();
    });

final providerCertificatesProvider =
    FutureProvider.autoDispose<List<ProviderCertificate>>((ref) async {
      return ref.watch(providerRepositoryProvider).getCertificates();
    });

final providerSpecializationsProvider =
    FutureProvider.autoDispose<List<ProviderSpecialization>>((ref) async {
      return ref.watch(providerRepositoryProvider).getSpecializations();
    });

final providerAvailabilitiesProvider =
    FutureProvider.autoDispose<List<ProviderAvailability>>((ref) async {
      final profile = await ref.watch(currentProviderProfileProvider.future);
      return profile.availabilities;
    });

// State notifier for managing profile edits
class ProfileEditState {
  const ProfileEditState({
    this.bio,
    this.pricePerHour,
    this.baseLocationCity,
    this.yearsExperience,
    this.provinceId,
    this.provinceName,
    this.regencyId,
    this.regencyName,
    this.isLoading = false,
    this.error,
  });

  final String? bio;
  final double? pricePerHour;
  final String? baseLocationCity;
  final int? yearsExperience;
  final String? provinceId;
  final String? provinceName;
  final String? regencyId;
  final String? regencyName;
  final bool isLoading;
  final String? error;

  ProfileEditState copyWith({
    String? bio,
    double? pricePerHour,
    String? baseLocationCity,
    int? yearsExperience,
    String? provinceId,
    String? provinceName,
    String? regencyId,
    String? regencyName,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return ProfileEditState(
      bio: bio ?? this.bio,
      pricePerHour: pricePerHour ?? this.pricePerHour,
      baseLocationCity: baseLocationCity ?? this.baseLocationCity,
      yearsExperience: yearsExperience ?? this.yearsExperience,
      provinceId: provinceId ?? this.provinceId,
      provinceName: provinceName ?? this.provinceName,
      regencyId: regencyId ?? this.regencyId,
      regencyName: regencyName ?? this.regencyName,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ProfileEditNotifier extends StateNotifier<ProfileEditState> {
  ProfileEditNotifier(this.ref) : super(const ProfileEditState());

  final Ref ref;

  Future<bool> updateProfile({
    String? bio,
    double? pricePerHour,
    String? baseLocationCity,
    int? yearsExperience,
    String? provinceId,
    String? provinceName,
    String? regencyId,
    String? regencyName,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = ref.read(providerRepositoryProvider);
      await repo.updateCurrentProviderProfile(
        bio: bio,
        pricePerHour: pricePerHour,
        baseLocationCity: baseLocationCity,
        yearsExperience: yearsExperience,
        provinceId: provinceId,
        provinceName: provinceName,
        regencyId: regencyId,
        regencyName: regencyName,
      );
      // Invalidate profile cache to trigger refresh
      var _ = ref.refresh(currentProviderProfileProvider);
      state = const ProfileEditState();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

final profileEditProvider =
    StateNotifierProvider<ProfileEditNotifier, ProfileEditState>((ref) {
      return ProfileEditNotifier(ref);
    });

// State notifier for certificate uploads
class CertificateUploadState {
  const CertificateUploadState({
    this.isLoading = false,
    this.uploadProgress = 0.0,
    this.error,
  });

  final bool isLoading;
  final double uploadProgress;
  final String? error;

  CertificateUploadState copyWith({
    bool? isLoading,
    double? uploadProgress,
    String? error,
    bool clearError = false,
  }) {
    return CertificateUploadState(
      isLoading: isLoading ?? this.isLoading,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class CertificateUploadNotifier extends StateNotifier<CertificateUploadState> {
  CertificateUploadNotifier(this.ref) : super(const CertificateUploadState());

  final Ref ref;

  Future<bool> uploadCertificate(
    File file, {
    required String name,
    DateTime? expiresAt,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = ref.read(providerRepositoryProvider);
      await repo.uploadCertificate(
        file,
        name: name,
        expiresAt: expiresAt,
        onSendProgress: (sent, total) {
          if (total > 0) {
            state = state.copyWith(uploadProgress: sent / total);
          }
        },
      );
      // Invalidate certificate cache to trigger refresh
      var _ = ref.refresh(providerCertificatesProvider);
      state = const CertificateUploadState();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> deleteCertificate(String certificateId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = ref.read(providerRepositoryProvider);
      await repo.deleteCertificate(certificateId);
      // Invalidate certificate cache to trigger refresh
      var _ = ref.refresh(providerCertificatesProvider);
      state = const CertificateUploadState();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

final certificateUploadProvider =
    StateNotifierProvider<CertificateUploadNotifier, CertificateUploadState>((
      ref,
    ) {
      return CertificateUploadNotifier(ref);
    });

class AvailabilityManagementState {
  const AvailabilityManagementState({this.isLoading = false, this.error});

  final bool isLoading;
  final String? error;

  AvailabilityManagementState copyWith({
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return AvailabilityManagementState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AvailabilityManagementNotifier
    extends StateNotifier<AvailabilityManagementState> {
  AvailabilityManagementNotifier(this.ref)
    : super(const AvailabilityManagementState());

  final Ref ref;

  Future<bool> createAvailability({
    required int dayOfWeek,
    required String startTime,
    required String endTime,
    bool isActive = true,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref
          .read(providerRepositoryProvider)
          .createAvailability(
            dayOfWeek: dayOfWeek,
            startTime: startTime,
            endTime: endTime,
            isActive: isActive,
          );
      final profileRefresh = ref.refresh(currentProviderProfileProvider);
      final availabilityRefresh = ref.refresh(providerAvailabilitiesProvider);
      profileRefresh;
      availabilityRefresh;
      state = const AvailabilityManagementState();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> updateAvailability(
    String availabilityId, {
    int? dayOfWeek,
    String? startTime,
    String? endTime,
    bool? isActive,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref
          .read(providerRepositoryProvider)
          .updateAvailability(
            availabilityId,
            dayOfWeek: dayOfWeek,
            startTime: startTime,
            endTime: endTime,
            isActive: isActive,
          );
      final profileRefresh = ref.refresh(currentProviderProfileProvider);
      final availabilityRefresh = ref.refresh(providerAvailabilitiesProvider);
      profileRefresh;
      availabilityRefresh;
      state = const AvailabilityManagementState();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> deleteAvailability(String availabilityId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref
          .read(providerRepositoryProvider)
          .deleteAvailability(availabilityId);
      final profileRefresh = ref.refresh(currentProviderProfileProvider);
      final availabilityRefresh = ref.refresh(providerAvailabilitiesProvider);
      profileRefresh;
      availabilityRefresh;
      state = const AvailabilityManagementState();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

final availabilityManagementProvider =
    StateNotifierProvider<
      AvailabilityManagementNotifier,
      AvailabilityManagementState
    >((ref) {
      return AvailabilityManagementNotifier(ref);
    });

// State notifier for specialization management
class SpecializationManagementState {
  const SpecializationManagementState({this.isLoading = false, this.error});

  final bool isLoading;
  final String? error;

  SpecializationManagementState copyWith({
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return SpecializationManagementState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SpecializationManagementNotifier
    extends StateNotifier<SpecializationManagementState> {
  SpecializationManagementNotifier(this.ref)
    : super(const SpecializationManagementState());

  final Ref ref;

  Future<bool> addSpecialization(String serviceTypeId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = ref.read(providerRepositoryProvider);
      await repo.addSpecialization(serviceTypeId);
      // Invalidate specialization cache to trigger refresh
      var _ = ref.refresh(providerSpecializationsProvider);
      state = const SpecializationManagementState();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> removeSpecialization(String specializationId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = ref.read(providerRepositoryProvider);
      await repo.removeSpecialization(specializationId);
      // Invalidate specialization cache to trigger refresh
      var _ = ref.refresh(providerSpecializationsProvider);
      state = const SpecializationManagementState();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

final specializationManagementProvider =
    StateNotifierProvider<
      SpecializationManagementNotifier,
      SpecializationManagementState
    >((ref) {
      return SpecializationManagementNotifier(ref);
    });
