import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_study_home/features/profile/domain/entities/profile_user.dart';
import 'package:my_study_home/features/profile/domain/repos/profile_repo.dart';
import 'package:my_study_home/features/profile/presentation/cubits/profile_states.dart';

class ProfileCubit extends Cubit<ProfileState> {
  final ProfileRepo profileRepo;

  ProfileCubit({required this.profileRepo}) : super(ProfileInitial());

  // Fetch user profile
  Future<void> fetchUserProfile(String uid) async {
    try {
      emit(ProfileLoading());
      final user = await profileRepo.fetchUserProfile(uid);
      if (user != null) {
        emit(ProfileLoaded(user));
      } else {
        emit(ProfileError('User not found'));
      }
    } catch (e) {
      emit(ProfileError('Failed to load profile: $e'));
    }
  }

  // return user profile given uid -> useful for loading many profiles
  Future<ProfileUser?> getUserProfile(String uid) async {
    final user = await profileRepo.fetchUserProfile(uid);
    return user;
  }

  // Update user profile
  Future<void> updateProfile({
    required String uid,
    String? newName,
    String? newBio,
  }) async {
    emit(ProfileLoading());

    try {
      // fetch current profile
      final currentUser = await profileRepo.fetchUserProfile(uid);
      if (currentUser == null) {
        emit(ProfileError('User not found'));
        return;
      }

      // profile picture update

      // update new profile
      final updatedProfile = currentUser.copyWith(
        newName: newName ?? currentUser.name,
        newBio: newBio ?? currentUser.bio,
      );

      // update in repo
      await profileRepo.updateProfile(updatedProfile);

      // re-fetch updated profile
      await fetchUserProfile(uid);
    } catch (e) {
      emit(ProfileError('Failed to update profile: $e'));
    }
  }

  // Toggle follow/unfollow
  Future<void> toggleFollow(String currentUserUid, String targetUserUid) async {
    try {
      await profileRepo.toggleFollow(currentUserUid, targetUserUid);
    } catch (e) {
      emit(ProfileError('Failed to toggle follow: $e'));
    }
  }
}
