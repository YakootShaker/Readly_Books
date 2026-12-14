import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:readly/services/app_logger.dart';
import 'package:readly/services/auth_service.dart';
import 'package:readly/services/firestore_service.dart';

/// Authentication state controller bridging [AuthService] and [FirestoreService].
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required AuthService authService,
    required FirestoreService firestoreService,
    Future<void> Function()? onBeforeSignOut,
    AppLogger logger = const AppLogger(),
  })  : _authService = authService,
        _firestoreService = firestoreService,
        _onBeforeSignOut = onBeforeSignOut,
        _logger = logger {
    _user = _authService.currentUser;
    _authSub = _authService.authStateChanges.listen((user) {
      _user = user;
      notifyListeners();
    });
  }

  final AuthService _authService;
  final FirestoreService _firestoreService;
  Future<void> Function()? _onBeforeSignOut;
  final AppLogger _logger;

  StreamSubscription<User?>? _authSub;
  User? _user;
  bool _isSubmitting = false;
  String? _errorMessage;

  User? get user => _user;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  void setOnBeforeSignOut(Future<void> Function()? callback) {
    _onBeforeSignOut = callback;
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final signedInUser = await _authService.signIn(
        email: email,
        password: password,
      );
      unawaited(
        _firestoreService
            .ensureUserProfile(signedInUser)
            .catchError((Object e, StackTrace st) {
          _logger.logUncaught(e, st);
        }),
      );
      return true;
    } catch (e) {
      _errorMessage = AuthService.mapAuthError(e);
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final createdUser = await _authService.signUp(
        displayName: displayName,
        email: email,
        password: password,
      );
      unawaited(
        _firestoreService
            .ensureUserProfile(createdUser, fallbackName: displayName)
            .catchError((Object e, StackTrace st) {
          _logger.logUncaught(e, st);
        }),
      );
      return true;
    } catch (e) {
      _errorMessage = AuthService.mapAuthError(e);
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _onBeforeSignOut?.call();
      await _authService.signOut();
    } catch (e, st) {
      _logger.logUncaught(e, st);
      _errorMessage = AuthService.mapAuthError(e);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
