import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthController {
  AuthController(this._auth);
  final FirebaseAuth _auth;
  Future<void>? _googleInitialization;

  Stream<User?> get session => _auth.authStateChanges();

  Future<void> email(
    String email,
    String password, {
    required bool register,
  }) async {
    if (register) {
      await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } else {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    }
  }

  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  Future<void> google() async {
    if (kIsWeb) {
      await _auth.signInWithPopup(GoogleAuthProvider());
      return;
    }

    final google = GoogleSignIn.instance;
    try {
      await (_googleInitialization ??= google.initialize());
    } catch (_) {
      _googleInitialization = null;
      rethrow;
    }
    try {
      final account = await google.authenticate();
      final token = account.authentication.idToken;
      if (token == null) throw StateError('Token do Google indisponível.');
      await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: token),
      );
    } on GoogleSignInException catch (error) {
      if (error.code != GoogleSignInExceptionCode.canceled) rethrow;
    }
  }

  Future<void> signOut() async {
    if (!kIsWeb && _googleInitialization != null) {
      try {
        await GoogleSignIn.instance.signOut();
      } finally {
        await _auth.signOut();
      }
    } else {
      await _auth.signOut();
    }
  }
}
