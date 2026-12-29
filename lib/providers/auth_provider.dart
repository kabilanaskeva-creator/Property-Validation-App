import 'dart:async';

import 'package:flutter/material.dart';

import '../core/network/api_client.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../tracking/tracking_manager.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  UserModel? _currentUser;
  bool _isAuthenticated = true;
  bool _hasLiveSession = false;
  bool _isDarkMode = false;
  bool _isLoading = false;
  String? _errorMessage;

  AuthProvider({AuthService? authService})
    : _authService = authService ?? AuthService() {
    _currentUser = _authService.getInitialUser();
  }

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _isAuthenticated;
  bool get hasLiveSession => _hasLiveSession;
  bool get isDarkMode => _isDarkMode;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void toggleDarkMode([bool? value]) {
    _isDarkMode = value ?? !_isDarkMode;
    notifyListeners();
  }

  void updateTaskStats({int? completedTasks, int? openTasks}) {
    if (_currentUser == null) return;
    _currentUser = _currentUser!.copyWith(
      completedTasks: completedTasks,
      openTasks: openTasks,
    );
    notifyListeners();
  }

  Future<bool> restoreSession() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final user = await _authService.restoreSession();
      if (user != null) {
        _currentUser = user;
        _isAuthenticated = true;
        _hasLiveSession = true;
        unawaited(TrackingManager.instance.syncCredentials());
        return true;
      }
      _hasLiveSession = false;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await _authService.login(email, password);
      _currentUser = user;
      _isAuthenticated = true;
      _hasLiveSession = true;
      unawaited(TrackingManager.instance.syncCredentials());
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _hasLiveSession = false;
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      _hasLiveSession = false;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final user = await _authService.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      _currentUser = user;
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void updateProfileImage(String? imagePath) {
    if (_currentUser != null) {
      _currentUser = imagePath == null || imagePath.isEmpty
          ? _currentUser!.copyWith(clearProfileImage: true)
          : _currentUser!.copyWith(profileImagePath: imagePath);
      notifyListeners();
    }
  }

  Future<void> logout() async {
    final prevUserId = _currentUser?.id;
    _isAuthenticated = false;
    _hasLiveSession = false;
    _errorMessage = null;
    notifyListeners();
    await TrackingManager.instance.stopAllOnLogout(employeeId: prevUserId);
    await _authService.logout();
  }
}
