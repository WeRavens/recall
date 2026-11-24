import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  /// Returns true only when [user] is non-guest and has a verified email
  /// (OAuth providers like Google are verified upstream; password accounts
  /// must verify via the link sent by Firebase Auth).
  static bool isUserVerified(User? user) {
    if (user == null || user.isAnonymous) return false;
    if (user.emailVerified) return true;
    return user.providerData.any((p) => p.providerId != 'password');
  }

  Stream<User?> get authStateChanges {
    try {
      return _auth.userChanges().map(
        (user) => isUserVerified(user) ? user : null,
      );
    } catch (_) {
      return const Stream.empty();
    }
  }

  User? get currentUser {
    try {
      return _auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  /// Current Firebase user only when verified (or OAuth); null if unverified.
  User? get verifiedCurrentUser {
    final user = currentUser;
    return isUserVerified(user) ? user : null;
  }

  bool get isLoggedIn => verifiedCurrentUser != null;

  /// Sign In with Google
  Future<UserCredential?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        // User cancelled sign-in
        return null;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      return await _auth.signInWithCredential(credential);
    } catch (e) {
      debugPrint('[AuthService] Error signInWithGoogle: $e');
      rethrow;
    }
  }

  /// Sign In with Email & Password. Reloads user metadata so `emailVerified`
  /// reflects the latest state from Firebase.
  Future<UserCredential> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      try {
        await cred.user?.reload();
      } catch (_) {}
      return cred;
    } catch (e) {
      debugPrint('[AuthService] Error signInWithEmailPassword: $e');
      rethrow;
    }
  }

  /// Register new user with Email & Password and immediately dispatch a free
  /// Firebase email verification link.
  Future<UserCredential> registerWithEmailPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (displayName != null && displayName.trim().isNotEmpty) {
        await cred.user?.updateDisplayName(displayName.trim());
      }

      await cred.user?.sendEmailVerification();
      return cred;
    } catch (e) {
      debugPrint('[AuthService] Error registerWithEmailPassword: $e');
      rethrow;
    }
  }

  /// Refreshes the active user profile from Firebase and returns true once verified.
  Future<bool> reloadAndCheckEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return isUserVerified(_auth.currentUser);
  }

  /// Re-sends the Firebase verification email for the pending unverified account.
  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user == null || isUserVerified(user)) return;
    await user.sendEmailVerification();
  }

  /// Clears a pending unverified session if the user abandons verification.
  Future<void> signOutIfUnverified() async {
    final user = currentUser;
    if (user != null && !isUserVerified(user)) {
      await signOut();
    }
  }

  /// Sign Out
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  /// Delete current Firebase user account permanently
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await user.delete();
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
  }

  /// Send Password Reset Email
  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }
}
