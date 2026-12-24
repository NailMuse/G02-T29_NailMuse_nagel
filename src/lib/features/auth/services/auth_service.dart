// src/lib/features/auth/services/auth_service.dart
// NFR-02 Login / Register (UI-01). Written by Aida.
//
// Uses Firebase Authentication + Cloud Firestore ('users' collection) and
// requires an active internet connection (no offline in-memory fallback).
// Register is for customers only, so nobody can sign up as the owner.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

class AuthRoles {
  AuthRoles._();

  static const String customer = 'customer';
  static const String owner = 'owner';
}

class AuthUser {
  final String name;
  final String email;
  final String phone;
  final String role; // AuthRoles.customer | AuthRoles.owner

  const AuthUser({
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
  });

  bool get isOwner => role == AuthRoles.owner;
}

class AuthService {
  AuthService._();

  static const String _offlineMessage =
      'No internet connection. Please reconnect and try again.';

  static FirebaseAuth get _auth => FirebaseAuth.instance;
  static FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// The person who is logged in now (null when nobody is).
  /// null also means a guest (not logged in yet).
  static AuthUser? currentUser;

  static bool _testSessionEnabled = false;
  static Future<AuthUser?> Function(String email, String password)?
  _loginOverride;

  @visibleForTesting
  static void setCurrentUserForTesting(AuthUser? user) {
    _testSessionEnabled = true;
    currentUser = user;
  }

  @visibleForTesting
  static void setLoginOverrideForTesting(
    Future<AuthUser?> Function(String email, String password) callback,
  ) {
    _testSessionEnabled = true;
    _loginOverride = callback;
  }

  @visibleForTesting
  static void resetForTesting() {
    _testSessionEnabled = false;
    _loginOverride = null;
    currentUser = null;
    ownerPreview.value = false;
  }

  /// true while the owner is looking at the customer screens.
  /// A "Back to Owner" button shows on every screen (see main.dart).
  static final ValueNotifier<bool> ownerPreview = ValueNotifier<bool>(false);

  static Future<bool> _hasInternetConnection() async {
    try {
      return await InternetConnection().hasInternetAccess;
    } catch (e) {
      debugPrint('Connectivity check error: $e');
      // Let Firebase Auth perform the authoritative network check.
      return true;
    }
  }

  static Future<void> _safeSignOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint('Sign-out error: $e');
    }
  }

  /// Returns the user when email and password match, or null for wrong
  /// credentials. Throws an Exception on offline / network / profile errors.
  static Future<AuthUser?> login(String email, String password) async {
    final override = _loginOverride;
    if (override != null) {
      final user = await override(email, password);
      currentUser = user;
      return user;
    }

    if (!await _hasInternetConnection()) {
      throw Exception(_offlineMessage);
    }

    final cleanEmail = email.trim().toLowerCase();
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        return null;
      }

      final doc = await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .get();
      final data = doc.data();
      if (!doc.exists || data == null) {
        currentUser = null;
        await _safeSignOut();
        throw Exception(
          'Account profile not found. Please contact the salon owner.',
        );
      }

      final storedName = (data['userName'] as String?)?.trim() ?? '';
      final storedEmail = (data['userEmail'] as String?)?.trim() ?? '';
      final storedPhone = (data['userPhone'] as String?)?.trim() ?? '';
      final storedRole = (data['userRole'] as String?)?.trim();
      final fallbackName = firebaseUser.displayName?.trim() ?? '';

      final user = AuthUser(
        name: storedName.isNotEmpty
            ? storedName
            : (fallbackName.isNotEmpty ? fallbackName : cleanEmail),
        email: storedEmail.isNotEmpty ? storedEmail : cleanEmail,
        phone: storedPhone,
        role: storedRole == AuthRoles.owner
            ? AuthRoles.owner
            : AuthRoles.customer,
      );
      currentUser = user;
      return user;
    } on FirebaseAuthException catch (e) {
      debugPrint('Auth login error: ${e.code} - ${e.message}');
      if (e.code == 'network-request-failed') {
        throw Exception(_offlineMessage);
      }
      if (e.code == 'invalid-credential' ||
          e.code == 'wrong-password' ||
          e.code == 'user-not-found' ||
          e.code == 'invalid-email') {
        return null;
      }
      if (e.code == 'too-many-requests') {
        throw Exception('Too many login attempts. Please try again later.');
      }
      if (e.code == 'user-disabled') {
        throw Exception('This account has been disabled.');
      }
      throw Exception('Could not log in. Please try again.');
    } on FirebaseException catch (e) {
      debugPrint('Firestore login error: ${e.code} - ${e.message}');
      currentUser = null;
      await _safeSignOut();
      if (e.code == 'unavailable' || e.code == 'network-request-failed') {
        throw Exception(_offlineMessage);
      }
      if (e.code == 'permission-denied') {
        throw Exception(
          'Could not load account profile. Please check Firestore rules.',
        );
      }
      throw Exception('Could not load account profile. Please try again.');
    }
  }

  /// Makes a new CUSTOMER account in Firebase Auth + Cloud Firestore.
  /// Returns an error message, or null when it worked.
  static Future<String?> register({
    required String name,
    required String phone,
    required String email,
    required String password,
  }) async {
    if (!await _hasInternetConnection()) {
      return _offlineMessage;
    }

    final cleanName = name.trim();
    final cleanPhone = phone.trim();
    final cleanEmail = email.trim().toLowerCase();

    UserCredential? credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        return 'Could not create account. Please try again.';
      }
      final uid = firebaseUser.uid;

      await _firestore.collection('users').doc(uid).set({
        'userId': uid,
        'userName': cleanName,
        'userEmail': cleanEmail,
        'userPhone': cleanPhone,
        'userRole': AuthRoles.customer,
        'createdAt': FieldValue.serverTimestamp(),
      });

      try {
        await firebaseUser.updateDisplayName(cleanName);
      } catch (e) {
        debugPrint('Display name update skipped: $e');
      }

      currentUser = AuthUser(
        name: cleanName,
        email: cleanEmail,
        phone: cleanPhone,
        role: AuthRoles.customer,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      debugPrint('Auth register error: ${e.code} - ${e.message}');
      if (e.code == 'network-request-failed') {
        return _offlineMessage;
      }
      if (e.code == 'email-already-in-use') {
        return 'This email is already registered';
      }
      if (e.code == 'invalid-email') {
        return 'Enter a real email';
      }
      if (e.code == 'weak-password') {
        return 'Use at least 6 characters';
      }
      if (e.code == 'too-many-requests') {
        return 'Too many attempts. Please try again later.';
      }
      return 'Could not create account. Please try again.';
    } on FirebaseException catch (e) {
      debugPrint('Firestore register error: ${e.code} - ${e.message}');
      try {
        await credential?.user?.delete();
      } catch (_) {}
      await _safeSignOut();
      if (e.code == 'unavailable' || e.code == 'network-request-failed') {
        return _offlineMessage;
      }
      if (e.code == 'permission-denied') {
        return 'Could not save account profile. Please check Firestore rules.';
      }
      return 'Could not create account. Please try again.';
    } catch (e) {
      debugPrint('Unexpected register error: $e');
      try {
        await credential?.user?.delete();
      } catch (_) {}
      await _safeSignOut();
      return 'Could not create account. Please try again.';
    }
  }

  static void logout() {
    currentUser = null;
    ownerPreview.value = false;

    if (_testSessionEnabled) {
      return;
    }

    try {
      _auth.signOut().catchError((Object e) {
        debugPrint('Sign-out error: $e');
      });
    } catch (e) {
      debugPrint('Sign-out unavailable: $e');
    }
  }
}
