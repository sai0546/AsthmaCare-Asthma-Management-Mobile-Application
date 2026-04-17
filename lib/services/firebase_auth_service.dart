import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/material.dart';

/// Checks if Firebase has been properly initialized with all required services.
bool _isFirebaseReady() {
  try {
    Firebase.app(); // throws if not initialized
    return true;
  } catch (_) {
    return false;
  }
}

class FirebaseAuthService {
  static final FirebaseAuthService instance = FirebaseAuthService._();
  FirebaseAuthService._();

  fb_auth.FirebaseAuth? get _auth {
    if (!_isFirebaseReady()) return null;
    try {
      return fb_auth.FirebaseAuth.instance;
    } catch (_) {
      return null;
    }
  }

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    // Web client ID from google-services.json oauth_client (client_type: 3)
    clientId:
        '633946922374-fsvv794trkdhftthus9dajfnq9m4ob4l.apps.googleusercontent.com',
  );

  fb_auth.User? get currentFirebaseUser => _auth?.currentUser;
  bool get isSignedIn => _auth?.currentUser != null;

  /// Sign in with Google. Returns [GoogleSignInResult].
  Future<GoogleSignInResult> signInWithGoogle() async {
    if (!_isFirebaseReady()) {
      debugPrint('[FirebaseAuthService] Firebase not initialized — skipping Google Sign-In');
      return GoogleSignInResult(
          success: false,
          error:
              'Firebase is not configured. Please set up google-services.json with a valid SHA-1 fingerprint and enable Google Sign-In in Firebase Console.');
    }

    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return GoogleSignInResult(success: false, error: 'Sign-in cancelled');
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final credential = fb_auth.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final auth = _auth;
      if (auth == null) {
        return GoogleSignInResult(
            success: false, error: 'Firebase Auth unavailable');
      }

      final userCredential = await auth.signInWithCredential(credential);
      final user = userCredential.user;

      if (user == null) {
        return GoogleSignInResult(
            success: false, error: 'Failed to get user from Firebase');
      }

      return GoogleSignInResult(
        success: true,
        name: user.displayName ?? 'User',
        email: user.email ?? '',
        photoUrl: user.photoURL,
        uid: user.uid,
      );
    } on fb_auth.FirebaseAuthException catch (e) {
      final msg = _firebaseErrorMessage(e.code);
      return GoogleSignInResult(success: false, error: msg);
    } catch (e) {
      return GoogleSignInResult(success: false, error: e.toString());
    }
  }

  /// Sign out from Firebase and Google
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _auth?.signOut();
    } catch (e) {
      debugPrint('[FirebaseAuthService] Sign out error: $e');
    }
  }

  /// Check if current user is a Google sign-in user
  bool get isGoogleUser {
    final user = _auth?.currentUser;
    if (user == null) return false;
    return user.providerData.any((p) => p.providerId == 'google.com');
  }

  /// Human-readable Firebase error messages
  String _firebaseErrorMessage(String code) {
    switch (code) {
      case 'account-exists-with-different-credential':
        return 'An account already exists with a different sign-in method.';
      case 'invalid-credential':
        return 'Invalid credentials. Please try again.';
      case 'operation-not-allowed':
        return 'Google Sign-In is not enabled in Firebase Console.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
        return 'No account found. Please sign up first.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection.';
      default:
        return 'Google Sign-In failed ($code). Ensure SHA-1 is registered in Firebase.';
    }
  }
}

class GoogleSignInResult {
  final bool success;
  final String? name;
  final String? email;
  final String? photoUrl;
  final String? uid;
  final String? error;

  GoogleSignInResult({
    required this.success,
    this.name,
    this.email,
    this.photoUrl,
    this.uid,
    this.error,
  });
}
