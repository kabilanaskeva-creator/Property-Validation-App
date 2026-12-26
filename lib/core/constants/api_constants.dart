import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConstants {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Base URL for the YA Valuation CRM backend (`/api/v1`).
  /// Override at build/run time with `--dart-define=API_BASE_URL=https://...`.
  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    }
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://192.168.1.38:2030/api/v1';
    }
    return 'http://127.0.0.1:2030/api/v1';
  }

  /// Origin (scheme + host + port) used to resolve relative `/api/v1/documents/file/...` URLs.
  static String get serverOrigin {
    final uri = Uri.tryParse(baseUrl);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return '';
    return uri.hasPort
        ? '${uri.scheme}://${uri.host}:${uri.port}'
        : '${uri.scheme}://${uri.host}';
  }

  static const Duration timeout = Duration(seconds: 15);
  static const Duration uploadTimeout = Duration(seconds: 60);

  // Auth
  static const String healthEndpoint = '/health';
  static const String loginEndpoint = '/auth/login';
  static const String refreshEndpoint = '/auth/refresh';
  static const String logoutEndpoint = '/auth/logout';
  static const String meEndpoint = '/auth/me';
  static const String changePasswordEndpoint = '/auth/change-password';

  // Workspace & Geo
  static const String workspaceEndpoint = '/workspace';
  static const String geoReverseEndpoint = '/geo/reverse';
  static const String eventsEndpoint = '/events';

  // Site Engineer Visits & Inspections
  static const String mySiteVisitsEndpoint = '/site-visits/mine';
  static const String myVisitLogEndpoint = '/site-visits/mine/log';
  static String acceptSiteVisitEndpoint(String assignmentId) =>
      '/site-visits/$assignmentId/accept';
  static String siteVisitStepsEndpoint(String assignmentId) =>
      '/site-visits/$assignmentId/steps';
  static String siteVisitDraftEndpoint(String assignmentId) =>
      '/site-visits/$assignmentId/draft';
  static String siteVisitInspectionEndpoint(String assignmentId) =>
      '/site-visits/$assignmentId/inspection';
  static String siteVisitTrackEndpoint(String assignmentId) =>
      '/site-visits/$assignmentId/track';

  // Properties & Documents
  static String propertyFileEndpoint(String propertyId) =>
      '/properties/$propertyId/file';
  static String assignmentFileEndpoint(String assignmentId) =>
      '/properties/file-of/assignment/$assignmentId';
  static const String documentsEndpoint = '/documents';
  static const String documentsDataUrlEndpoint = '/documents/data-url';

  // Expenses, Notifications & KV
  static const String expenseClaimsEndpoint = '/expense-claims';
  static const String notificationsEndpoint = '/notifications';
  static const String notificationsActivityEndpoint = '/notifications/activity';
  static const String notificationsReadEndpoint = '/notifications/read';
  static const String kvEndpoint = '/kv';
}
