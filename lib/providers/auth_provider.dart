import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  UserModel? _currentUser;
  bool _isAuthenticated = true;
  bool _isDarkMode = false;
  bool _isLoading = false;

  AuthProvider({AuthService? authService})
      : _authService = authService ?? AuthService() {
    _currentUser = _authService.getInitialUser();
  }

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _isAuthenticated;
  bool get isDarkMode => _isDarkMode;
  bool get isLoading => _isLoading;

  void toggleDarkMode([bool? value]) {
    _isDarkMode = value ?? !_isDarkMode;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    final success = await _authService.login(email, password);
    if (success) {
      _currentUser = _authService.getInitialUser();
      _isAuthenticated = true;
    }
    _isLoading = false;
    notifyListeners();
    return success;
  }

  void updateProfileImage(String? imagePath) {
    if (_currentUser != null) {
      _currentUser = imagePath == null || imagePath.isEmpty
          ? _currentUser!.copyWith(clearProfileImage: true)
          : _currentUser!.copyWith(profileImagePath: imagePath);
      notifyListeners();
    }
  }

  void logout() {
    _isAuthenticated = false;
    notifyListeners();
  }
}
