/*

FIREBASE IS OUR BACKEND

*/

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:my_study_home/features/auth/domain/entities/app_user.dart';
import 'package:my_study_home/features/auth/domain/repos/auth_repo.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class FirebaseAuthRepo implements AuthRepo {
  // access to firebase
  final FirebaseAuth firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore firebaseFirestore = FirebaseFirestore.instance;

  // LOGIN: Email & Password
  @override
  Future<AppUser?> loginWithEmailPassword(String email, String password) async {
    try {
      // attempt sign in
      UserCredential userCredential = await firebaseAuth
          .signInWithEmailAndPassword(email: email, password: password);

      // create user
      AppUser user = AppUser(
        uid: userCredential.user!.uid,
        email: userCredential.user!.email!,
        name: userCredential.user!.displayName ?? '', // name can be null
      );

      // return user
      return user;
    } catch (e) {
      throw Exception('Login failed: $e');
    }
  }

  // REGISTER: Email & Password

  @override
  Future<AppUser> registerWithEmailPassword(
    String name,
    String email,
    String password,
  ) async {
    try {
      UserCredential userCredential = await firebaseAuth
          .createUserWithEmailAndPassword(email: email, password: password);
      print("Registering user with $email and $password");

      // create user
      AppUser user = AppUser(
        uid: userCredential.user!.uid,
        email: email,
        name: name, // include name
      );

      await firebaseFirestore.collection('users').doc(user.uid).set({
        ...user.toJson(),
        'coins': 0, // ✅ initialize coins
        'bio': '',
        'profileImageUrl': '',
        'followers': [],
        'following': [],
      });

      // return user
      return user;

      // any errors...
    } catch (e) {
      throw Exception('Registration failed: $e');
    }
  }

  // DELETE ACCOUNT
  @override
  Future<void> deleteAccount() async {
    try {
      // get current user
      final user = firebaseAuth.currentUser;

      // check if there is a logged-in user
      if (user == null) {
        throw Exception('No user is logged in..');
      }

      // delete account
      await user.delete();

      // logout
      await logout();
    } catch (e) {
      throw Exception('Account deletion failed: $e');
    }
  }

  // GET CURRENT USER
  @override
  Future<AppUser?> getCurrentUser() async {
    // get the current user from firebase
    final firebaseUser = firebaseAuth.currentUser;

    // no logged-in user
    if (firebaseUser == null) {
      return null; // no user is logged in
    }

    // logged-in user exist
    return AppUser(
      uid: firebaseUser.uid,
      email: firebaseUser.email ?? '', // email can be null
      name: firebaseUser.displayName ?? '', // name can be null
    );
  }

  // LOGOUT
  @override
  Future<void> logout() async {
    await firebaseAuth.signOut();
  }

  // SEND PASSWORD RESET EMAIL
  @override
  Future<String> sendPasswordResetEmail(String email) async {
    try {
      await firebaseAuth.sendPasswordResetEmail(email: email);
      return 'Password reset email! Check your inbox.';
    } catch (e) {
      return "An error occurred: $e";
    }
  }

  // SIGN IN WITH APPLE
  @override
  Future<AppUser?> signInWithApple() async {
    try {
      // request the user's Apple ID credentials
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      // create an OAuth credential
      final oAuthCredential = OAuthProvider("apple.com").credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode,
      );

      // sign in with the credential
      UserCredential userCredential = await firebaseAuth.signInWithCredential(
        oAuthCredential,
      );

      // firebase user
      final firebaseUser = userCredential.user;

      // user cancelled the sign-in process
      if (firebaseUser == null) {
        return null;
      }

      AppUser appUser = AppUser(
        uid: firebaseUser.uid,
        email: firebaseUser.email ?? '', // email can be null
        name: appleCredential.givenName ?? '', // name can be null
      );

      return appUser;
    } catch (e) {
      print("Error signing in with Apple: $e");
      return null;
    }
  }
  // TO DO FIX APPLE

  // SIGN IN WITH GOOGLE
  @override
  Future<AppUser?> signInWithGoogle() async {
    try {
      // begin the interactive sign-in process
      final GoogleSignInAccount? gUser = await GoogleSignIn().signIn();

      // user cancelled sign-in
      if (gUser == null) return null;

      // obtain auth details from request
      final GoogleSignInAuthentication gAuth = await gUser.authentication;

      // create a crendential for the user
      final credential = GoogleAuthProvider.credential(
        accessToken: gAuth.accessToken,
        idToken: gAuth.idToken,
      );

      // sign in with these credentials
      UserCredential userCredential = await firebaseAuth.signInWithCredential(
        credential,
      );

      // firebase user
      final firebaseUser = userCredential.user;

      // user cancelled sign-in process
      if (firebaseUser == null) return null;

      AppUser appUser = AppUser(
        uid: firebaseUser.uid,
        email: firebaseUser.email ?? '',
        name: firebaseUser.displayName ?? '',
      );

      final userDoc = firebaseFirestore.collection('users').doc(appUser.uid);
      final docSnapshot = await userDoc.get();
      if (!docSnapshot.exists) {
        await userDoc.set({
          ...appUser.toJson(),
          'bio': '',
          'profileImageUrl': '',
          'coins': 0, // initialize coins
          'followers': [],
          'following': [],
        });
      }

      return appUser;
    } catch (e) {
      print(e);
      return null;
    }
  }
}
