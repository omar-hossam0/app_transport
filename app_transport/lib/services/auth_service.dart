import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

/// Authentication service backed by Firebase Authentication and Realtime Database.
class AuthService extends ChangeNotifier {
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final fb_auth.FirebaseAuth _auth = fb_auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  UserModel? _currentUser;
  bool _isLoading = false;
  bool _isRestoringSession = true;
  String? _errorMessage;
  bool _needsEmailVerification = false;
  String? _pendingVerificationEmail;

  // Getters
  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isRestoringSession => _isRestoringSession;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _currentUser != null;
  bool get needsEmailVerification => _needsEmailVerification;
  String? get pendingVerificationEmail => _pendingVerificationEmail;

  AuthService() {
    _loadSavedSession();
  }

  // ─────────────────────────────────────────────────
  // Session Persistence
  // ─────────────────────────────────────────────────

  static const _kSessionUidKey = 'logged_in_uid';
  static const _kCachedProfileKey = 'cached_user_profile';

  /// Saves both the session uid and the full user profile locally so the app
  /// can open straight into the dashboard on the next launch — even before
  /// (or without) a network round-trip.
  Future<void> _persistProfile(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSessionUidKey, user.uid);
      await prefs.setString(_kCachedProfileKey, jsonEncode(user.toMap()));
    } catch (e) {
      debugPrint('[Auth] Could not cache profile: $e');
    }
  }

  UserModel? _readCachedProfile(SharedPreferences prefs) {
    final raw = prefs.getString(_kCachedProfileKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return UserModel.fromMap(Map<String, dynamic>.from(decoded));
      }
    } catch (e) {
      debugPrint('[Auth] Ignoring corrupt cached profile: $e');
    }
    return null;
  }

  bool _isSocialProvider(fb_auth.User user) {
    return user.providerData.any(
      (provider) =>
          provider.providerId == 'google.com' ||
          provider.providerId == 'facebook.com',
    );
  }

  UserModel _profileFromFirebaseUser(
    fb_auth.User firebaseUser, {
    UserModel? cached,
  }) {
    final sameUser = cached != null && cached.uid == firebaseUser.uid;
    final email = (firebaseUser.email ?? '').trim().toLowerCase();
    final displayName = (firebaseUser.displayName ?? '').trim();
    final cachedName = sameUser ? cached.name.trim() : '';
    final phone = (firebaseUser.phoneNumber ?? '').trim();
    final photo = (firebaseUser.photoURL ?? '').trim();
    return UserModel(
      uid: firebaseUser.uid,
      email: email.isNotEmpty ? email : (sameUser ? cached.email : ''),
      name: displayName.isNotEmpty
          ? displayName
          : (cachedName.isNotEmpty ? cachedName : 'Traveler'),
      phoneNumber: phone.isNotEmpty
          ? phone
          : (sameUser ? cached.phoneNumber : ''),
      photoUrl: photo.isNotEmpty
          ? photo
          : (sameUser ? cached.photoUrl : ''),
      isAdmin: sameUser ? cached.isAdmin : false,
      createdAt: sameUser ? cached.createdAt : DateTime.now(),
      lastLogin: DateTime.now(),
    );
  }

  Future<void> _loadSavedSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUid = prefs.getString(_kSessionUidKey);
      final cached = _readCachedProfile(prefs);
      final firebaseUser = _auth.currentUser;

      if (firebaseUser != null) {
        final isSocial = _isSocialProvider(firebaseUser);
        final verified = firebaseUser.emailVerified || isSocial;
        final matchingCache = (cached != null && cached.uid == firebaseUser.uid)
            ? cached
            : null;

        // Restore immediately from cache / Firebase user so navigation to the
        // dashboard does not wait for a network call.
        _currentUser =
            matchingCache ??
            _profileFromFirebaseUser(firebaseUser, cached: matchingCache);
        _needsEmailVerification = !verified;
        _pendingVerificationEmail = verified ? null : firebaseUser.email;
        notifyListeners();
        await _persistProfile(_currentUser!);

        // Refresh profile, role and verification state in the background.
        unawaited(_refreshSessionFromFirebase(firebaseUser));
        return;
      }

      // Firebase session missing: restore the cached profile immediately
      // (offline-friendly) and try to refresh it from the database.
      if (savedUid != null && savedUid.isNotEmpty) {
        if (cached != null && cached.uid == savedUid) {
          _currentUser = cached;
          notifyListeners();
        }
        await _loadUserFromDatabase(savedUid);
      }
    } catch (e) {
      debugPrint('[Auth] Error loading saved session: $e');
      try {
        final prefs = await SharedPreferences.getInstance();
        final cached = _readCachedProfile(prefs);
        if (cached != null) {
          _currentUser = cached;
          notifyListeners();
        }
      } catch (_) {}
    } finally {
      _isRestoringSession = false;
      notifyListeners();
    }
  }

  Future<void> _refreshSessionFromFirebase(fb_auth.User firebaseUser) async {
    try {
      try {
        await firebaseUser.reload();
      } catch (e) {
        debugPrint('[Auth] Session reload skipped: $e');
      }

      final refreshed = _auth.currentUser;
      if (refreshed == null || refreshed.uid != firebaseUser.uid) return;

      final isSocial = _isSocialProvider(refreshed);
      final verified = refreshed.emailVerified || isSocial;
      _needsEmailVerification = !verified;
      _pendingVerificationEmail = verified ? null : refreshed.email;

      if (!verified && !isSocial) {
        notifyListeners();
        return;
      }

      final profile = await _ensureUserProfile(firebaseUser: refreshed);
      if (_currentUser?.uid != profile.uid) return; // signed out meanwhile
      _currentUser = profile;
      await _persistProfile(profile);
      notifyListeners();
    } catch (e) {
      // Keep the cached session on transient/offline errors.
      debugPrint('[Auth] Background session refresh skipped: $e');
    }
  }

  Future<void> _saveSession(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSessionUidKey, uid);
  }

  Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSessionUidKey);
    await prefs.remove(_kCachedProfileKey);
  }

  // ─────────────────────────────────────────────────
  // ─────────────────────────────────────────────────
  // Email Key Encoding (Firebase doesn't allow . @ in keys)
  // ─────────────────────────────────────────────────

  String _encodeEmail(String email) {
    return email.toLowerCase().replaceAll('.', ',').replaceAll('@', '_at_');
  }

  // ─────────────────────────────────────────────────
  // ─────────────────────────────────────────────────
  // Load User from Database
  // ─────────────────────────────────────────────────

  Future<String> _loadPhotoUrlFromFirestore(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        final data = doc.data();
        return (data?['photoUrl'] as String?) ?? '';
      }
    } catch (e) {
      debugPrint('[Auth] Error loading photo url: $e');
    }
    return '';
  }

  Future<void> _loadUserFromDatabase(String uid) async {
    try {
      final snapshot = await _database
          .ref('users/$uid')
          .get()
          .timeout(const Duration(seconds: 10));

      if (snapshot.exists) {
        final data = Map<String, dynamic>.from(snapshot.value as Map);
        final baseUser = UserModel.fromMap(data);
        final photoUrl = await _loadPhotoUrlFromFirestore(uid);
        _currentUser = baseUser.copyWith(photoUrl: photoUrl);
        await _persistProfile(_currentUser!);
        notifyListeners();
        debugPrint('[Auth] Session restored for: ${_currentUser!.email}');
      }
    } catch (e) {
      debugPrint('[Auth] Error loading user: $e');
    }
  }

  Future<UserModel> _ensureUserProfile({
    required fb_auth.User firebaseUser,
    String? name,
    String phoneNumber = '',
  }) async {
    final uid = firebaseUser.uid;
    final now = DateTime.now();
    final userRef = _database.ref('users/$uid');
    final userSnap = await userRef.get().timeout(const Duration(seconds: 10));

    if (userSnap.exists && userSnap.value != null) {
      final data = Map<String, dynamic>.from(userSnap.value as Map);
      // Keep profile synced with verified auth email.
      if ((data['email'] as String? ?? '') != (firebaseUser.email ?? '')) {
        await userRef.update({'email': firebaseUser.email ?? ''});
        data['email'] = firebaseUser.email ?? '';
      }
      if ((data['lastLogin'] as String?) == null) {
        data['lastLogin'] = now.toIso8601String();
        await userRef.update({'lastLogin': data['lastLogin']});
      }
      final baseUser = UserModel.fromMap(data);
      final photoUrl = await _loadPhotoUrlFromFirestore(uid);
      return baseUser.copyWith(photoUrl: photoUrl);
    }

    final profile = UserModel(
      uid: uid,
      email: (firebaseUser.email ?? '').trim().toLowerCase(),
      name: (name ?? firebaseUser.displayName ?? '').trim().isEmpty
          ? 'User'
          : (name ?? firebaseUser.displayName!).trim(),
      phoneNumber: phoneNumber.trim(),
      isAdmin: false,
      createdAt: now,
      lastLogin: now,
    );

    await userRef.set(profile.toMap()).timeout(const Duration(seconds: 10));
    final emailKey = _encodeEmail(profile.email);
    await _database
        .ref('email_index/$emailKey')
        .set({'uid': uid})
        .timeout(const Duration(seconds: 10));

    final photoUrl = await _loadPhotoUrlFromFirestore(uid);
    return profile.copyWith(photoUrl: photoUrl);
  }

  // ─────────────────────────────────────────────────
  // Sign Up
  // ─────────────────────────────────────────────────

  Future<bool> signUp({
    required String email,
    required String password,
    required String name,
    String phoneNumber = '',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final trimmedEmail = email.trim().toLowerCase();

      if (trimmedEmail.isEmpty || password.isEmpty || name.isEmpty) {
        _setError('All fields are required');
        return false;
      }
      if (!trimmedEmail.contains('@') || !trimmedEmail.contains('.')) {
        _setError('Invalid email address');
        return false;
      }
      if (password.length < 6) {
        _setError('Password must be at least 6 characters');
        return false;
      }

      final cred = await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );

      final firebaseUser = cred.user;
      if (firebaseUser == null) {
        _setError('Failed to create account');
        return false;
      }

      await firebaseUser.updateDisplayName(name.trim());
      await firebaseUser.sendEmailVerification();
      _currentUser = await _ensureUserProfile(
        firebaseUser: firebaseUser,
        name: name.trim(),
        phoneNumber: phoneNumber,
      );
      await _persistProfile(_currentUser!);
      _needsEmailVerification = true;
      _pendingVerificationEmail = trimmedEmail;
      _errorMessage =
          'Verification email sent to $trimmedEmail. Please verify your email to continue.';
      _isLoading = false;
      notifyListeners();

      debugPrint(
        '[Auth] Sign up successful (verification required): $trimmedEmail',
      );
      return true;
    } on fb_auth.FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        _setError('This email is already registered');
      } else if (e.code == 'invalid-email') {
        _setError('Please enter a valid email');
      } else if (e.code == 'weak-password') {
        _setError('Password is too weak');
      } else if (e.code == 'operation-not-allowed' ||
          e.code == 'invalid-api-key' ||
          e.code == 'app-not-authorized') {
        _setError(_authSetupMessage());
      } else {
        _setError('Sign up failed: ${e.message ?? e.code}');
      }
      return false;
    } catch (e) {
      final raw = e.toString();
      if (_looksLikeAuthConfigError(raw)) {
        _setError(_authSetupMessage());
      } else {
        _setError('An unexpected error occurred: $e');
      }
      return false;
    }
  }

  // ─────────────────────────────────────────────────
  // Sign In
  // ─────────────────────────────────────────────────

  Future<bool> signIn({required String email, required String password}) async {
    final trimmedEmail = email.trim().toLowerCase();
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (trimmedEmail.isEmpty || password.isEmpty) {
        _setError('Email and password are required');
        return false;
      }

      final cred = await _auth.signInWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );

      final firebaseUser = cred.user;
      if (firebaseUser == null) {
        _setError('Sign in failed');
        return false;
      }

      await firebaseUser.reload();
      final refreshedUser = _auth.currentUser;
      if (refreshedUser == null) {
        _setError('Failed to refresh user session');
        return false;
      }

      var profile = await _ensureUserProfile(firebaseUser: refreshedUser);
      if (!refreshedUser.emailVerified) {
        await refreshedUser.sendEmailVerification();
        _needsEmailVerification = true;
        _pendingVerificationEmail = trimmedEmail;
        await _loadUserFromDatabase(refreshedUser.uid);
        _isLoading = false;
        _errorMessage =
            'Please verify your email to continue. A verification link has been sent.';
        notifyListeners();
        return false;
      }

      final now = DateTime.now();
      await _database.ref('users/${profile.uid}').update({
        'lastLogin': now.toIso8601String(),
      });

      _currentUser = profile.copyWith(lastLogin: now);
      await _saveSession(profile.uid);
      await _persistProfile(_currentUser!);
      _isLoading = false;
      _needsEmailVerification = false;
      _pendingVerificationEmail = null;
      _errorMessage = null;
      notifyListeners();

      debugPrint('[Auth] Sign in successful: $trimmedEmail');
      return true;
    } on fb_auth.FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' ||
          e.code == 'invalid-credential' ||
          e.code == 'wrong-password') {}

      if (e.code == 'user-not-found') {
        _setError('Email not found. Please sign up');
      } else if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        if (e.code == 'invalid-credential') {
          await _resolveInvalidCredential(trimmedEmail);
        } else {
          _setError('Incorrect password');
        }
      } else if (e.code == 'invalid-email') {
        _setError('Invalid email address');
      } else if (e.code == 'too-many-requests') {
        _setError('Too many login attempts. Please try again later');
      } else if (e.code == 'operation-not-allowed' ||
          e.code == 'invalid-api-key' ||
          e.code == 'app-not-authorized') {
        _setError(_authSetupMessage());
      } else {
        _setError('Sign in failed: ${e.message ?? e.code}');
      }
      return false;
    } catch (e) {
      final raw = e.toString();
      if (_looksLikeAuthConfigError(raw)) {
        _setError(_authSetupMessage());
      } else {
        _setError('Sign in error: $e');
      }
      return false;
    }
  }

  Future<bool> signInWithGoogle({bool requireNewAccount = false}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      late final fb_auth.UserCredential cred;

      if (kIsWeb) {
        final provider = fb_auth.GoogleAuthProvider()
          ..addScope('email')
          ..setCustomParameters({'prompt': 'select_account'});

        try {
          cred = await _auth.signInWithPopup(provider);
        } on fb_auth.FirebaseAuthException catch (e) {
          final msg = (e.message ?? '').toLowerCase();
          final popupClosed =
              e.code == 'popup-closed-by-user' || msg.contains('popup');

          if (!popupClosed) {
            rethrow;
          }

          // Fallback for browsers that block/close the popup: use redirect flow.
          await _auth.signInWithRedirect(provider);
          cred = await _auth.getRedirectResult();

          if (cred.user == null) {
            _setError(
              'Google sign in was cancelled or blocked. Please allow popups and try again',
            );
            return false;
          }
        }
      } else {
        final googleUser = await GoogleSignIn(scopes: ['email']).signIn();

        if (googleUser == null) {
          _setError('Google sign in was cancelled');
          return false;
        }

        final googleAuth = await googleUser.authentication;
        final credential = fb_auth.GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        cred = await _auth.signInWithCredential(credential);
      }

      final firebaseUser = cred.user;
      if (firebaseUser == null) {
        _setError('Google sign in failed');
        return false;
      }

      final isNewUser = cred.additionalUserInfo?.isNewUser ?? false;
      final normalizedEmail = (firebaseUser.email ?? '').trim().toLowerCase();

      if (requireNewAccount &&
          (!isNewUser ||
              (normalizedEmail.isNotEmpty &&
                  await _emailExistsInDatabase(normalizedEmail)))) {
        if (!kIsWeb) {
          try {
            await GoogleSignIn().signOut();
          } catch (_) {}
        }
        await _auth.signOut();
        _setError('This Google account is already registered. Please sign in');
        return false;
      }

      String? successMessage;
      if (requireNewAccount && isNewUser) {
        await _sendFirstSocialConfirmationEmailIfPossible(firebaseUser);
        if (normalizedEmail.isNotEmpty) {
          successMessage =
              'Account created. A confirmation email was sent to $normalizedEmail';
        }
      }

      var profile = await _ensureUserProfile(
        firebaseUser: firebaseUser,
        name: firebaseUser.displayName,
      );
      final now = DateTime.now();
      await _database.ref('users/${profile.uid}').update({
        'lastLogin': now.toIso8601String(),
      });

      _currentUser = profile.copyWith(lastLogin: now);
      await _saveSession(profile.uid);
      await _persistProfile(_currentUser!);
      _isLoading = false;
      _needsEmailVerification = false;
      _pendingVerificationEmail = null;
      _errorMessage = successMessage;
      notifyListeners();
      return true;
    } on fb_auth.FirebaseAuthException catch (e) {
      if (e.code == 'account-exists-with-different-credential') {
        _setError('This email is already linked to another sign in method');
      } else if (e.code == 'operation-not-allowed' ||
          e.code == 'invalid-api-key' ||
          e.code == 'app-not-authorized') {
        _setError(_googleAuthSetupMessage());
      } else {
        _setError('Google sign in failed: ${e.message ?? e.code}');
      }
      return false;
    } on PlatformException catch (e) {
      final raw = '${e.code} ${e.message ?? ''} ${e.details ?? ''}';
      final txt = raw.toLowerCase();

      // User-cancelled flows should not be shown as setup/config errors.
      if (e.code == 'sign_in_canceled' ||
          txt.contains('12501') ||
          txt.contains('canceled')) {
        _setError('Google sign in was cancelled');
      } else if (txt.contains('network_error')) {
        _setError('Network error during Google sign in. Please try again');
      } else if (_looksLikeGoogleConfigError(raw)) {
        _setError(_googleAuthSetupMessage());
      } else {
        _setError('Google sign in failed: ${e.message ?? e.code}');
      }
      return false;
    } catch (e) {
      final raw = e.toString();
      final txt = raw.toLowerCase();
      if (txt.contains('permission_denied') ||
          txt.contains('permission denied')) {
        _setError(
          'Google sign-in succeeded, but Database rules blocked profile sync (PERMISSION_DENIED).\n'
          'Check Realtime Database rules for users/{uid} read/write with auth.uid.',
        );
      } else if (_looksLikeAuthConfigError(raw) ||
          _looksLikeGoogleConfigError(raw)) {
        _setError(_googleAuthSetupMessage());
      } else {
        _setError('Google sign in failed: $e');
      }
      return false;
    }
  }

  Future<bool> signInWithFacebook({bool requireNewAccount = false}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (!kIsWeb &&
          defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS) {
        _setError(
          'Facebook sign in is supported on Android, iOS, and Web only',
        );
        return false;
      }

      late final fb_auth.UserCredential cred;

      if (kIsWeb) {
        final provider = fb_auth.FacebookAuthProvider()
          ..addScope('email')
          ..setCustomParameters({'display': 'popup'});
        cred = await _auth.signInWithPopup(provider);
      } else {
        final result = await FacebookAuth.instance.login(
          permissions: const ['email', 'public_profile'],
        );

        if (result.status == LoginStatus.cancelled) {
          _setError('Facebook sign in was cancelled');
          return false;
        }

        if (result.status != LoginStatus.success ||
            result.accessToken == null) {
          _setError(result.message ?? 'Facebook sign in failed');
          return false;
        }

        final credential = fb_auth.FacebookAuthProvider.credential(
          result.accessToken!.tokenString,
        );
        cred = await _auth.signInWithCredential(credential);
      }

      final firebaseUser = cred.user;
      if (firebaseUser == null) {
        _setError('Facebook sign in failed');
        return false;
      }

      final isNewUser = cred.additionalUserInfo?.isNewUser ?? false;
      final normalizedEmail = (firebaseUser.email ?? '').trim().toLowerCase();

      if (requireNewAccount &&
          (!isNewUser ||
              (normalizedEmail.isNotEmpty &&
                  await _emailExistsInDatabase(normalizedEmail)))) {
        if (!kIsWeb) {
          try {
            await FacebookAuth.instance.logOut();
          } catch (_) {}
        }
        await _auth.signOut();
        _setError(
          'This Facebook account is already registered. Please sign in',
        );
        return false;
      }

      String? successMessage;
      if (requireNewAccount && isNewUser) {
        await _sendFirstSocialConfirmationEmailIfPossible(firebaseUser);
        if (normalizedEmail.isNotEmpty) {
          successMessage =
              'Account created. A confirmation email was sent to $normalizedEmail';
        }
      }

      var profile = await _ensureUserProfile(
        firebaseUser: firebaseUser,
        name: firebaseUser.displayName,
      );
      final now = DateTime.now();
      await _database.ref('users/${profile.uid}').update({
        'lastLogin': now.toIso8601String(),
      });

      _currentUser = profile.copyWith(lastLogin: now);
      await _saveSession(profile.uid);
      await _persistProfile(_currentUser!);
      _isLoading = false;
      _needsEmailVerification = false;
      _pendingVerificationEmail = null;
      _errorMessage = successMessage;
      notifyListeners();
      return true;
    } on fb_auth.FirebaseAuthException catch (e) {
      if (e.code == 'account-exists-with-different-credential') {
        _setError('This email is already linked to another sign in method');
      } else if (e.code == 'operation-not-allowed' ||
          e.code == 'invalid-api-key' ||
          e.code == 'app-not-authorized') {
        _setError(_facebookAuthSetupMessage());
      } else {
        _setError('Facebook sign in failed: ${e.message ?? e.code}');
      }
      return false;
    } on PlatformException catch (e) {
      final raw = '${e.code} ${e.message ?? ''} ${e.details ?? ''}';
      if (_looksLikeFacebookConfigError(raw)) {
        _setError(_facebookAuthSetupMessage());
      } else {
        _setError('Facebook sign in failed: ${e.message ?? e.code}');
      }
      return false;
    } catch (e) {
      final raw = e.toString();
      if (_looksLikeAuthConfigError(raw) ||
          _looksLikeFacebookConfigError(raw)) {
        _setError(_facebookAuthSetupMessage());
      } else {
        _setError('Facebook sign in failed: $e');
      }
      return false;
    }
  }

  Future<void> _resolveInvalidCredential(String email) async {
    try {
      final inIndex = await _database
          .ref('email_index/${_encodeEmail(email)}')
          .get()
          .timeout(const Duration(seconds: 8));

      if (!inIndex.exists) {
        _setError('Email not found. Please sign up');
        return;
      }

      _setError(
        'Incorrect credentials. Try "Forgot Password" or create a new account.',
      );
    } catch (_) {
      _setError('Incorrect password');
    }
  }

  // ─────────────────────────────────────────────────
  // Sign Out
  // ─────────────────────────────────────────────────

  Future<bool> signOut() async {
    bool firebaseSignOutOk = true;
    try {
      if (!kIsWeb) {
        try {
          await GoogleSignIn().signOut();
        } catch (_) {
          // Best effort: keep Firebase sign out successful even if Google cache fails.
        }
        try {
          await FacebookAuth.instance.logOut();
        } catch (_) {
          // Best effort: keep Firebase sign out successful even if Facebook cache fails.
        }
      }

      try {
        await _auth.signOut();
      } catch (e) {
        firebaseSignOutOk = false;
        debugPrint('[Auth] Firebase signOut failed: $e');
      }

      await _clearSession();
      _currentUser = null;
      _needsEmailVerification = false;
      _pendingVerificationEmail = null;
      _errorMessage = null;
      notifyListeners();

      if (firebaseSignOutOk) {
        debugPrint('[Auth] 👋 Signed out');
      } else {
        debugPrint(
          '[Auth] 👋 Signed out locally (Firebase signOut had an issue)',
        );
      }

      return firebaseSignOutOk;
    } catch (e) {
      debugPrint('[Auth] Error signing out: $e');

      // Fallback: never keep local session active after explicit logout request.
      await _clearSession();
      _currentUser = null;
      _needsEmailVerification = false;
      _pendingVerificationEmail = null;
      _errorMessage = null;
      notifyListeners();

      return false;
    }
  }

  // ─────────────────────────────────────────────────
  // Update Profile
  // ─────────────────────────────────────────────────

  Future<bool> updateUserProfile({
    required String name,
    String? phoneNumber,
  }) async {
    if (_currentUser == null) return false;

    try {
      final updates = <String, dynamic>{'name': name.trim()};
      if (phoneNumber != null) updates['phoneNumber'] = phoneNumber.trim();

      await _database
          .ref('users/${_currentUser!.uid}')
          .update(updates)
          .timeout(const Duration(seconds: 10));

      _currentUser = _currentUser!.copyWith(
        name: name,
        phoneNumber: phoneNumber ?? _currentUser!.phoneNumber,
      );
      await _persistProfile(_currentUser!);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('[Auth] Error updating profile: $e');
      return false;
    }
  }

  Future<bool> updateUserPhotoUrl(String photoUrl) async {
    if (_currentUser == null) return false;

    try {
      await _firestore.collection('users').doc(_currentUser!.uid).set({
        'photoUrl': photoUrl.trim(),
        'photoUpdatedAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));

      _currentUser = _currentUser!.copyWith(photoUrl: photoUrl.trim());
      await _persistProfile(_currentUser!);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('[Auth] Error updating profile photo: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────────────
  // Change Password
  // ─────────────────────────────────────────────────

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_currentUser == null) {
      _setError('Please sign in first');
      return false;
    }

    try {
      if (currentPassword.isEmpty || newPassword.isEmpty) {
        _setError('All fields are required');
        return false;
      }
      if (newPassword.length < 6) {
        _setError('Password must be at least 6 characters');
        return false;
      }

      final firebaseUser = _auth.currentUser;
      final email = firebaseUser?.email;
      if (firebaseUser == null || email == null || email.isEmpty) {
        _setError('Invalid user session. Please sign in again');
        return false;
      }

      final credential = fb_auth.EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );
      await firebaseUser.reauthenticateWithCredential(credential);
      await firebaseUser.updatePassword(newPassword);

      final uid = _currentUser!.uid;
      final nowIso = DateTime.now().toIso8601String();
      await _database
          .ref('users/$uid')
          .update({'passwordUpdatedAt': nowIso})
          .timeout(const Duration(seconds: 10));

      await _database.ref('user_activity/$uid/password_changes').push().set({
        'changedAt': nowIso,
      });

      _errorMessage = null;
      notifyListeners();
      return true;
    } on fb_auth.FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        _setError('Current password is incorrect');
      } else if (e.code == 'requires-recent-login') {
        _setError('Please sign in again and try again');
      } else if (e.code == 'weak-password') {
        _setError('New password is too weak');
      } else {
        _setError('Failed to change password: ${e.message ?? e.code}');
      }
      return false;
    } catch (e) {
      _setError('Failed to change password: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────────────
  // Account switch logging
  // ─────────────────────────────────────────────────

  Future<void> logAccountSwitch() async {
    if (_currentUser == null) return;
    try {
      final uid = _currentUser!.uid;
      final nowIso = DateTime.now().toIso8601String();
      await _database.ref('users/$uid').update({'lastAccountSwitchAt': nowIso});
      await _database.ref('user_activity/$uid/account_switches').push().set({
        'switchedAt': nowIso,
      });
    } catch (e) {
      debugPrint('[Auth] Error logging account switch: $e');
    }
  }

  // ─────────────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────────────

  void _setError(String message) {
    _errorMessage = message;
    _isLoading = false;
    notifyListeners();
    debugPrint('[Auth] Error: $message');
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> resendVerificationEmail() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return;
    await firebaseUser.sendEmailVerification();
    _needsEmailVerification = true;
    _pendingVerificationEmail = firebaseUser.email;
    notifyListeners();
  }

  Future<bool> sendPasswordResetEmail(String email) async {
    final trimmedEmail = email.trim().toLowerCase();
    if (trimmedEmail.isEmpty) {
      _setError('Please enter your email');
      return false;
    }
    try {
      await _auth.sendPasswordResetEmail(email: trimmedEmail);
      _errorMessage =
          'Password reset link sent to $trimmedEmail. Check your email to reset your password.';
      notifyListeners();
      return true;
    } on fb_auth.FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'invalid-email') {
        _setError('Email not found');
      } else {
        _setError('Failed to send password reset email');
      }
      return false;
    } catch (_) {
      _setError('Failed to send password reset email');
      return false;
    }
  }

  Future<bool> refreshVerificationAndSyncSession() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return false;

    await firebaseUser.reload();
    final refreshed = _auth.currentUser;
    if (refreshed == null || !refreshed.emailVerified) {
      _needsEmailVerification = true;
      _pendingVerificationEmail = refreshed?.email ?? _pendingVerificationEmail;
      notifyListeners();
      return false;
    }

    final profile = await _ensureUserProfile(firebaseUser: refreshed);
    final now = DateTime.now();
    await _database.ref('users/${profile.uid}').update({
      'lastLogin': now.toIso8601String(),
    });

    _currentUser = profile.copyWith(lastLogin: now);
    await _saveSession(profile.uid);
    await _persistProfile(_currentUser!);
    _needsEmailVerification = false;
    _pendingVerificationEmail = null;
    _errorMessage = null;
    notifyListeners();
    return true;
  }

  bool _looksLikeAuthConfigError(String raw) {
    final txt = raw.toLowerCase();
    return txt.trim() == 'error' ||
        txt.contains('configuration_not_found') ||
        txt.contains('getprojectconfig') ||
        txt.contains('identitytoolkit') ||
        txt.contains('operation-not-allowed') ||
        txt.contains('invalid-api-key') ||
        txt.contains('app-not-authorized');
  }

  String _authSetupMessage() {
    return 'Authentication setup is incomplete in Firebase.\n\n'
        'Enable Email/Password in:\n'
        'Firebase Console > Authentication > Sign-in method\n\n'
        'Also verify Authorized domains include localhost.';
  }

  bool _looksLikeGoogleConfigError(String raw) {
    final txt = raw.toLowerCase();
    return txt.contains('developer_error') ||
        txt.contains('api exception: 10') ||
        txt.contains('sign_in_failed') ||
        txt.contains('12500') ||
        txt.contains('oauth') ||
        txt.contains('sha-1') ||
        txt.contains('sha1') ||
        txt.contains('google_sign_in');
  }

  String _googleAuthSetupMessage() {
    return 'Google sign-in is not fully configured.\n\n'
        'Required steps in Firebase:\n'
        '1) Authentication > Sign-in method > Enable Google\n'
        '2) Project settings > Your Android app > Add SHA-1 and SHA-256\n'
        '3) Download the updated google-services.json and replace android/app/google-services.json\n\n'
        'Then run: flutter clean ; flutter pub get ; flutter run';
  }

  Future<bool> _emailExistsInDatabase(String email) async {
    try {
      final emailKey = _encodeEmail(email);
      final emailIndexSnap = await _database
          .ref('email_index/$emailKey')
          .get()
          .timeout(const Duration(seconds: 8));

      if (!emailIndexSnap.exists || emailIndexSnap.value is! Map) {
        return false;
      }

      final uid = (emailIndexSnap.value as Map)['uid'] as String?;
      if (uid == null || uid.isEmpty) {
        return false;
      }

      final userSnap = await _database
          .ref('users/$uid')
          .get()
          .timeout(const Duration(seconds: 8));

      return userSnap.exists;
    } catch (_) {
      return false;
    }
  }

  Future<void> _sendFirstSocialConfirmationEmailIfPossible(
    fb_auth.User firebaseUser,
  ) async {
    try {
      await firebaseUser.sendEmailVerification();
    } catch (_) {
      // Some social providers already verify email and may reject this call.
    }
  }

  bool _looksLikeFacebookConfigError(String raw) {
    final txt = raw.toLowerCase();
    return txt.contains('facebook') ||
        txt.contains('invalid key hash') ||
        txt.contains('keyhash') ||
        txt.contains('app id') ||
        txt.contains('oauth') ||
        txt.contains('login_failed') ||
        txt.contains('operation_not_supported') ||
        txt.contains('missingpluginexception');
  }

  String _facebookAuthSetupMessage() {
    return 'Facebook sign-in is not fully configured.\n\n'
        'Required setup:\n'
        '1) Firebase Authentication > Sign-in method > Enable Facebook\n'
        '2) Add Facebook App ID and App Secret in Firebase\n'
        '3) In Facebook Developers, add Android package name and key hashes\n'
        '4) Make sure OAuth redirect URI from Firebase is added in Facebook app settings\n\n'
        'Then run: flutter clean ; flutter pub get ; flutter run';
  }
}
