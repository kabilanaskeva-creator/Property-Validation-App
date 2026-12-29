class ApiConstants {
  static const String defaultBaseUrl = 'https://yassociates.askeva.io/api/v1';
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Normalizes a server origin or `/api/v1` base URL so root URLs like
  /// `https://yassociates.askeva.io/` automatically resolve to `/api/v1`.
  static String normalizeBaseUrl(String rawUrl) {
    final cleaned = rawUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    if (cleaned.isEmpty) return defaultBaseUrl;
    if (cleaned.endsWith('/api/v1')) return cleaned;
    final uri = Uri.tryParse(cleaned);
    if (uri != null && (uri.path.isEmpty || uri.path == '/')) {
      return '$cleaned/api/v1';
    }
    return cleaned;
  }

  /// Base URL for the YA Valuation CRM backend (`/api/v1`).
  /// Override at build/run time with `--dart-define=API_BASE_URL=https://...`.
  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return normalizeBaseUrl(_envBaseUrl);
    }
    return defaultBaseUrl;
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
