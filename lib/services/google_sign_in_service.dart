import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class GoogleSignInService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    // No clientId needed for Android/iOS when using Firebase Auth
  );

  static Future<UserCredential?> signInWithGoogle() async {
    try {
      // Check if we're on web and prevent execution
      if (kIsWeb) {
        throw Exception('Google Sign-In is not configured for web. Please run on Android device.');
      }

      // Trigger Google Sign-In flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      if (googleUser == null) {
        return null; // User canceled the sign-in
      }

      // Obtain auth details from request
      final GoogleSignInAuthentication googleAuth = 
          await googleUser.authentication;

      // Create credentials
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase with credentials
      return await FirebaseAuth.instance.signInWithCredential(credential);
    } catch (error) {
      print('Google Sign-In Error: $error');
      rethrow;
    }
  }

  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    await FirebaseAuth.instance.signOut();
  }

  static Future<void> disconnect() async {
    await _googleSignIn.disconnect();
  }
}