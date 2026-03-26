import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../services/firebase_video_service.dart';
import '../models/video_item.dart';

/// Authentication state provider
/// Manages auth state and provides methods for UI to interact with auth
class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  final VideoService _videoService = VideoService();

  User? _user;
  bool _isLoading = false;
  String? _error;
  bool _isEmailVerified = false;

  // Video state
  List<VideoItem> _userVideos = [];
  bool _videosLoading = false;
  String? _videosError;

  // Getters
  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;
  bool get isEmailVerified => _isEmailVerified;
  String? get error => _error;
  String? get userEmail => _user?.email;

  // Video getters
  List<VideoItem> get userVideos => _userVideos;
  bool get videosLoading => _videosLoading;
  String? get videosError => _videosError;
  bool get hasMinimumVideos => _userVideos.length >= 2;

  AuthProvider() {
    // Listen to auth state changes
    _authService.authStateChanges.listen((user) {
      _user = user;
      _isEmailVerified = user?.emailVerified ?? false;
      notifyListeners();

      // Load videos when user is authenticated
      if (user != null) {
        _loadUserVideos();
      } else {
        _userVideos = [];
      }
    });
  }

  /// Register with email and password
  Future<bool> register(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _authService.registerWithEmailPassword(
        email: email,
        password: password,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Login with email and password
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _authService.loginWithEmailPassword(
        email: email,
        password: password,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Logout
  Future<void> logout() async {
    await _authService.signOut();
  }

  /// Send password reset email
  Future<bool> resetPassword(String email) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _authService.sendPasswordResetEmail(email);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Refresh user state (check email verification)
  Future<void> refreshUser() async {
    await _authService.reloadUser();
    _user = _authService.currentUser;
    _isEmailVerified = _user?.emailVerified ?? false;
    notifyListeners();
  }

  /// Resend verification email
  Future<bool> resendVerificationEmail() async {
    try {
      await _authService.sendEmailVerification();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Change email
  Future<bool> changeEmail(String newEmail, String currentPassword) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Re-authenticate first
      await _authService.reauthenticate(_user!.email!, currentPassword);
      await _authService.updateEmail(newEmail);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Change password
  Future<bool> changePassword(String newPassword, String currentPassword) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Re-authenticate first
      await _authService.reauthenticate(_user!.email!, currentPassword);
      await _authService.updatePassword(newPassword);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Delete account
  Future<bool> deleteAccount(String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Re-authenticate first
      await _authService.reauthenticate(_user!.email!, password);
      await _authService.deleteAccount();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Video methods

  /// Load user's videos from Firestore
  Future<void> _loadUserVideos() async {
    if (!isAuthenticated) return;

    _videosLoading = true;
    _videosError = null;
    notifyListeners();

    try {
      final videos = await _videoService.getAllVideos();
      _userVideos = videos;
      _videosLoading = false;
      notifyListeners();
    } catch (e) {
      _videosLoading = false;
      _videosError = e.toString();
      notifyListeners();
    }
  }

  /// Add a new video
  Future<bool> addVideo(String youtubeUrl) async {
    _videosError = null;
    notifyListeners();

    try {
      final video = await _videoService.addVideo(youtubeUrl);
      _userVideos.insert(0, video);
      notifyListeners();
      return true;
    } catch (e) {
      _videosError = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Delete a video
  Future<bool> deleteVideo(String videoId) async {
    _videosError = null;
    notifyListeners();

    try {
      await _videoService.deleteVideo(videoId);
      _userVideos.removeWhere((video) => video.id == videoId);
      notifyListeners();
      return true;
    } catch (e) {
      _videosError = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Clear videos error
  void clearVideosError() {
    _videosError = null;
    notifyListeners();
  }
}
