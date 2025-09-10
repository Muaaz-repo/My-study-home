
/*
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_study_home/features/friends/data/profile_user.dart';


class ProfileCubit extends Cubit<void> {
  ProfileCubit() : super(null);

  Future<ProfileUser?> getUserProfile(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (!doc.exists) return null;
      return ProfileUser.fromMap(doc.data()!, uid);
    } catch (e) {
      print('Error fetching user profile: $e');
      return null;
    }
  }
}
*/