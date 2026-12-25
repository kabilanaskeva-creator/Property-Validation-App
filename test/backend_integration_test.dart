import 'dart:convert';
import 'dart:io';

import 'package:employee/core/network/api_client.dart';
import 'package:employee/models/employee_model.dart';
import 'package:employee/providers/auth_provider.dart';
import 'package:employee/providers/employee_provider.dart';
import 'package:employee/services/auth_service.dart';
import 'package:employee/services/employee_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('Site Engineer Backend Integration', () {
    test('login enforces site_engineer role and stores accessToken + ya_refresh cookie', () async {
      final tokenStore = InMemoryTokenStore();
      final mockHttp = MockClient((request) async {
        expect(request.url.path, '/api/v1/auth/login');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (body['email'] == 'admin@example.com') {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Signed in',
              'data': {
                'accessToken': 'tok_admin',
                'user': {
                  'id': 'usr_admin',
                  'name': 'Admin',
                  'email': 'admin@example.com',
                  'role': 'admin',
                },
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Signed in',
            'data': {
              'accessToken': 'tok_eng_1',
              'user': {
                'id': 'usr_eng_1',
                'name': 'Kabilan Engineer',
                'email': 'eng@example.com',
                'role': 'site_engineer',
                'teamId': 'usr_admin',
              },
            },
          }),
          200,
          headers: {
            'set-cookie': 'ya_refresh=rt_secret_1; Path=/api/v1/auth; HttpOnly',
          },
        );
      });

      final client = ApiClient(
        httpClient: mockHttp,
        tokenStore: tokenStore,
        baseUrlOverride: 'http://localhost:5000/api/v1',
      );
      final authProvider = AuthProvider(authService: AuthService(client: client));

      // Admin account is blocked on mobile app
      final blocked = await authProvider.login('admin@example.com', 'pass');
      expect(blocked, isFalse);
      expect(authProvider.hasLiveSession, isFalse);
      expect(authProvider.errorMessage, contains('Site Engineer'));
      expect(await tokenStore.getAccessToken(), isNull);

      // Site engineer account succeeds
      final ok = await authProvider.login('eng@example.com', 'Staff@12345');
      expect(ok, isTrue);
      expect(authProvider.hasLiveSession, isTrue);
      expect(authProvider.currentUser?.name, 'Kabilan Engineer');
      expect(authProvider.currentUser?.role, 'Site Engineer');
      expect(authProvider.currentUser?.initials, 'KE');
      expect(await tokenStore.getAccessToken(), 'tok_eng_1');
      expect(await tokenStore.getRefreshCookie(), 'rt_secret_1');
    });

    test('401 auto-refreshes via ya_refresh cookie and full site-visit lifecycle syncs', () async {
      final tokenStore = InMemoryTokenStore();
      await tokenStore.setAccessToken('expired_tok');
      await tokenStore.setRefreshCookie('rt_1');

      final tempDir = await Directory.systemTemp.createTemp('ya_backend_test_');
      final samplePhoto = File('${tempDir.path}/front_photo.jpg');
      await samplePhoto.writeAsBytes([1, 2, 3, 4]);
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      String? headerVal(http.Request req, String key) {
        for (final entry in req.headers.entries) {
          if (entry.key.toLowerCase() == key.toLowerCase()) {
            return entry.value;
          }
        }
        return null;
      }

      final seenCalls = <String>[];
      final mockHttp = MockClient((request) async {
        seenCalls.add('${request.method} ${request.url.path}');

        if (request.url.path == '/api/v1/auth/refresh') {
          expect(headerVal(request, 'cookie'), contains('ya_refresh=rt_1'));
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Session refreshed',
              'data': {
                'accessToken': 'fresh_tok_2',
                'user': {
                  'id': 'usr_eng_1',
                  'name': 'Kabilan Engineer',
                  'email': 'eng@example.com',
                  'role': 'site_engineer',
                },
              },
            }),
            200,
            headers: {
              'set-cookie': 'ya_refresh=rt_2; Path=/api/v1/auth; HttpOnly',
            },
          );
        }

        // First call with expired_tok returns 401
        if (headerVal(request, 'authorization') == 'Bearer expired_tok') {
          return http.Response(
            jsonEncode({
              'success': false,
              'error': {'code': 'UNAUTHORIZED', 'message': 'Expired'},
            }),
            401,
          );
        }

        expect(headerVal(request, 'authorization'), 'Bearer fresh_tok_2');

        if (request.url.path == '/api/v1/workspace') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'banks': [
                  {'id': 'bnk_1', 'name': 'Test Bank', 'code': 'TB'},
                ],
                'reportTypes': [
                  {'id': 'rt_1', 'name': 'Land & Building Valuation'},
                ],
                'settings': {'requirePhotoOnInspection': true},
              },
            }),
            200,
          );
        }

        if (request.url.path == '/api/v1/site-visits/mine') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'ids': ['asg_1'],
                'total': 1,
                'counts': {'All': 1, 'New': 1},
                'records': {
                  'assignments': [
                    {
                      'id': 'asg_1',
                      'propertyId': 'prop_1',
                      'engineerId': 'usr_eng_1',
                      'visitDate': '2026-12-28',
                      'status': 'New',
                      'step': 'not_started',
                      'instructions': 'Capture road and 4 boundaries',
                    },
                  ],
                  'properties': [
                    {
                      'id': 'prop_1',
                      'fileNo': 'VAL/2026/0201',
                      'name': 'Plot 12',
                      'bankId': 'bnk_1',
                      'reportTypeId': 'rt_1',
                      'clientId': 'cli_1',
                      'address': '12 Main St, Madurai',
                      'city': 'Madurai',
                      'loanType': 'Home Loan',
                      'documents': [
                        {
                          'id': 'doc_1',
                          'name': 'deed.pdf',
                          'category': 'ownership',
                          'url': '/api/v1/documents/file/ya-crm/deed.pdf',
                        },
                      ],
                    },
                  ],
                  'clients': [
                    {'id': 'cli_1', 'name': 'Client A', 'phone': '9876543210'},
                  ],
                },
              },
            }),
            200,
          );
        }

        if (request.url.path == '/api/v1/site-visits/mine/log') {
          return http.Response(
            jsonEncode({'success': true, 'data': {'rows': []}}),
            200,
          );
        }

        if (request.url.path == '/api/v1/expense-claims' &&
            request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'records': {
                  'expenses': [
                    {
                      'id': 'exp_1',
                      'userId': 'usr_eng_1',
                      'userName': 'Kabilan Engineer',
                      'type': 'Travel / Fuel',
                      'amount': 650,
                      'expenseDate': '2026-12-24',
                      'description': 'Fuel to Madurai site',
                      'status': 'Pending',
                    },
                  ],
                },
                'stats': {'total': 1},
              },
            }),
            200,
          );
        }

        if (request.url.path == '/api/v1/notifications') {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'success': true,
                'data': {
                  'unread': 1,
                  'records': {
                    'notifications': [
                      {
                        'id': 'ntc_1',
                        'title': 'New site assignment',
                        'message': 'VAL/2026/0201 — Plot 12 assigned.',
                        'link': '/engineer/tasks/asg_1',
                        'readBy': [],
                        'at': DateTime.now().toIso8601String(),
                      },
                    ],
                  },
                },
              }),
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        if (request.url.path == '/api/v1/site-visits/asg_1/accept' ||
            request.url.path == '/api/v1/site-visits/asg_1/steps' ||
            request.url.path == '/api/v1/site-visits/asg_1/draft' ||
            request.url.path == '/api/v1/site-visits/asg_1/inspection' ||
            request.url.path == '/api/v1/notifications/read' ||
            request.url.path == '/api/v1/expense-claims') {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': {'result': {'id': 'ok'}},
            }),
            200,
          );
        }

        if (request.url.path == '/api/v1/documents') {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Uploaded',
              'data': [
                {
                  'id': 'file_1',
                  'name': 'front_photo.jpg',
                  'mime': 'image/jpeg',
                  'size': 4,
                  'url': '/api/v1/documents/file/ya-crm/front_photo.jpg',
                  'storageKey': 'ya-crm/front_photo.jpg',
                },
              ],
            }),
            201,
          );
        }

        return http.Response(
          jsonEncode({
            'success': false,
            'error': {'code': 'NOT_FOUND', 'message': request.url.path},
          }),
          404,
        );
      });

      final client = ApiClient(
        httpClient: mockHttp,
        tokenStore: tokenStore,
        baseUrlOverride: 'http://localhost:5000/api/v1',
      );
      final provider = EmployeeProvider(service: EmployeeService(client: client));

      final synced = await provider.syncAll(currentUserId: 'usr_eng_1');
      expect(synced, isTrue, reason: provider.lastError);
      expect(provider.allTasks.length, 1);
      final task = provider.allTasks.first;
      expect(task.fileNo, 'VAL/2026/0201');
      expect(task.bankName, 'Test Bank (TB)');
      expect(task.reportType, 'Land & Building Valuation');
      expect(task.relatedDocuments.first.url, 'http://localhost:5000/api/v1/documents/file/ya-crm/deed.pdf');
      expect(provider.allClaims.first.amount, '₹ 650');
      expect(provider.unreadAlertsCount, 1);
      expect(provider.allAlerts.first.assignmentId, 'asg_1');
      expect(await tokenStore.getRefreshCookie(), 'rt_2');

      // Stage transitions + attachment upload + inspection submission
      expect(await provider.acceptTaskOnBackend('asg_1'), isNull);
      expect(
        await provider.recordVisitStepOnBackend(
          'asg_1',
          step: 'started',
          location: {'lat': 9.93, 'lng': 78.12},
        ),
        isNull,
      );
      expect(
        await provider.saveTaskDraftToBackend(
          'asg_1',
          {'remarks': 'Draft note'},
          backendForm: {'remarks': 'Draft note'},
          rawAttachments: [
            {'id': 'att_1', 'name': 'front_photo.jpg', 'category': 'Photo', 'filePath': samplePhoto.path},
          ],
        ),
        isNull,
      );
      expect(
        await provider.submitInspectionToBackend(
          'asg_1',
          backendForm: {'personMet': 'Owner', 'remarks': 'Final'},
          rawAttachments: [
            {'id': 'att_1', 'name': 'front_photo.jpg', 'category': 'Photo', 'filePath': samplePhoto.path},
          ],
          completedAt: DateTime.now(),
        ),
        isNull,
      );
      expect(provider.allTasks.first.status, 'Completed');

      // Expense claim + notifications read
      expect(
        await provider.submitExpenseClaimToBackend(
          claim: const ClaimModel(
            id: 'local_1',
            claimNo: 'NEW',
            title: 'Bus fare',
            category: 'Travel / Fuel',
            amount: '₹ 150',
            amountValue: 150,
            date: '2026-12-24',
            status: 'Pending Approval',
            employeeName: 'Kabilan Engineer',
          ),
        ),
        isNull,
      );
      await provider.markAllAlertsRead();
      expect(provider.unreadAlertsCount, 0);
      expect(seenCalls, contains('POST /api/v1/auth/refresh'));
      expect(seenCalls, contains('POST /api/v1/documents'));
      expect(seenCalls, contains('POST /api/v1/site-visits/asg_1/inspection'));
      expect(seenCalls, contains('POST /api/v1/expense-claims'));
      expect(seenCalls, contains('POST /api/v1/notifications/read'));
    });
  });
}
