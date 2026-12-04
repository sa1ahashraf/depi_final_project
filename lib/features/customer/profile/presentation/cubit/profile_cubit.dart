import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:depi_final_project/features/customer/profile/data/repositories/customer_profile_repository.dart';

import 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({required this.repository}) : super(const ProfileState());

  final CustomerProfileRepository repository;

  Future<void> loadProfile() async {
    emit(state.copyWith(status: ProfileStatus.loading, clearError: true));
    try {
      final profile = await repository.loadProfile();
      emit(
        state.copyWith(
          status: ProfileStatus.loaded,
          profile: profile,
          clearError: true,
        ),
      );
    } on FirebaseAuthException catch (error) {
      emit(state.copyWith(status: ProfileStatus.failure, error: error));
    } on FirebaseException catch (error) {
      emit(state.copyWith(status: ProfileStatus.failure, error: error));
    } on CustomerProfileException catch (error) {
      emit(state.copyWith(status: ProfileStatus.failure, error: error));
    } on Object catch (error) {
      emit(state.copyWith(status: ProfileStatus.failure, error: error));
    }
  }

  Future<bool> updateProfile({
    required String name,
    required String phone,
  }) async {
    final profile = state.profile;
    if (profile == null) return false;
    emit(state.copyWith(status: ProfileStatus.saving, clearError: true));
    try {
      final updated = await repository.updateProfile(
        uid: profile.uid,
        name: name,
        phone: phone,
      );
      emit(
        state.copyWith(
          status: ProfileStatus.loaded,
          profile: updated,
          clearError: true,
        ),
      );
      return true;
    } on FirebaseAuthException catch (error) {
      await _restoreLoadedState(error);
    } on FirebaseException catch (error) {
      await _restoreLoadedState(error);
    } on CustomerProfileException catch (error) {
      await _restoreLoadedState(error);
    } on Object catch (error) {
      await _restoreLoadedState(error);
    }
    return false;
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final profile = state.profile;
    if (profile == null) return false;
    emit(state.copyWith(status: ProfileStatus.saving, clearError: true));
    try {
      await repository.changePassword(
        uid: profile.uid,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      emit(state.copyWith(status: ProfileStatus.loaded, clearError: true));
      return true;
    } on FirebaseAuthException catch (error) {
      emit(state.copyWith(status: ProfileStatus.loaded, error: error));
    } on CustomerProfileException catch (error) {
      emit(state.copyWith(status: ProfileStatus.loaded, error: error));
    } on Object catch (error) {
      emit(state.copyWith(status: ProfileStatus.loaded, error: error));
    }
    return false;
  }

  Future<void> _restoreLoadedState(Object error) async {
    try {
      final profile = await repository.loadProfile();
      emit(
        state.copyWith(
          status: ProfileStatus.loaded,
          profile: profile,
          error: error,
        ),
      );
    } on FirebaseAuthException catch (reloadError) {
      emit(state.copyWith(status: ProfileStatus.failure, error: reloadError));
    } on FirebaseException catch (reloadError) {
      emit(state.copyWith(status: ProfileStatus.failure, error: reloadError));
    } on CustomerProfileException catch (reloadError) {
      emit(state.copyWith(status: ProfileStatus.failure, error: reloadError));
    } on Object catch (reloadError) {
      emit(state.copyWith(status: ProfileStatus.failure, error: reloadError));
    }
  }
}
