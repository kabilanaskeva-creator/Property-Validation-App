import 'dart:convert';

import '../core/constants/api_constants.dart';
import '../core/constants/app_constants.dart';
import '../core/network/api_client.dart';
import '../models/user_model.dart';

class AuthService {
  static const String requiredRole = 'site_engineer';

  final ApiClient _client;

  AuthService({ApiClient? client}) : _client = client ?? ApiClient.instance;

  UserModel getInitialUser() {
    return const UserModel(
      id: 'USR001',
      name: AppConstants.defaultEngineerName,
      role: AppConstants.defaultEngineerRole,
      rawRole: requiredRole,
      email: AppConstants.defaultEmail,
      phone: AppConstants.defaultPhone,
      initials: AppConstants.defaultInitials,
      completedTasks: AppConstants.defaultCompletedTasks,
      openTasks: AppConstants.defaultOpenTasks,
    );
  }

  Future<UserModel> login(String email, String password) async {
    final data = await _client.post(
      ApiConstants.loginEndpoint,
      body: {'email': email.trim(), 'password': password},
      includeAuth: false,
      allowRefresh: false,
    );
    return _persistSessionFromPayload(data);
  }

  Future<UserModel?> restoreSession() async {
    final accessToken = await _client.tokenStore.getAccessToken();
    final refreshCookie = await _client.tokenStore.getRefreshCookie();
    if ((accessToken == null || accessToken.isEmpty) &&
        (refreshCookie == null || refreshCookie.isEmpty)) {
      return null;
    }

    try {
      final data = await _client.get(ApiConstants.meEndpoint);
      if (data is Map<String, dynamic> && data['user'] is Map) {
        final userMap = Map<String, dynamic>.from(data['user'] as Map);
        _assertEngineerRole(userMap);
        await _client.tokenStore.setUserJson(jsonEncode(userMap));
        return UserModel.fromJson(userMap);
      }
      return null;
    } on ApiException catch (e) {
      if (e.isUnauthorized || e.isForbidden) {
        await _client.tokenStore.clear();
      }
      return null;
    } catch (_) {
      // Fall back to cached user snapshot only if network is temporarily unreachable
      final cachedJson = await _client.tokenStore.getUserJson();
      if (cachedJson != null && cachedJson.isNotEmpty) {
        try {
          final map = Map<String, dynamic>.from(jsonDecode(cachedJson) as Map);
          if ((map['role'] ?? '') == requiredRole) {
            return UserModel.fromJson(map);
          }
        } catch (_) {}
      }
      return null;
    }
  }

  Future<UserModel> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final data = await _client.post(
      ApiConstants.changePasswordEndpoint,
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
    return _persistSessionFromPayload(data);
  }

  Future<void> logout() async {
    try {
      await _client.post(
        ApiConstants.logoutEndpoint,
        includeAuth: true,
        includeRefreshCookie: true,
        allowRefresh: false,
      );
    } catch (_) {
      // Local session is still cleared even if offline.
    } finally {
      await _client.tokenStore.clear();
    }
  }

  Future<UserModel> _persistSessionFromPayload(dynamic data) async {
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Unexpected sign-in response from server.',
      );
    }
    final userRaw = data['user'];
    if (userRaw is! Map) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Missing user profile in response.',
      );
    }
    final userMap = Map<String, dynamic>.from(userRaw);
    try {
      _assertEngineerRole(userMap);
    } catch (_) {
      await _client.tokenStore.clear();
      rethrow;
    }

    final token = data['accessToken']?.toString();
    if (token != null && token.isNotEmpty) {
      await _client.tokenStore.setAccessToken(token);
    }
    await _client.tokenStore.setUserJson(jsonEncode(userMap));
    return UserModel.fromJson(userMap);
  }

  void _assertEngineerRole(Map<String, dynamic> userMap) {
    final role = (userMap['role'] ?? '').toString();
    if (role != requiredRole) {
      throw const ApiException(
        statusCode: 403,
        code: 'ROLE_NOT_ALLOWED',
        message: 'Only Site Engineer accounts can sign in to this mobile app.',
      );
    }
  }
}
