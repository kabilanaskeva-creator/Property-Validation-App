import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/employee_model.dart';

class SiteVisitsPage {
  final List<EmployeeModel> tasks;
  final int total;
  final Map<String, int> counts;

  const SiteVisitsPage({
    required this.tasks,
    required this.total,
    required this.counts,
  });
}

class ExpenseClaimsPage {
  final List<ClaimModel> claims;
  final Map<String, dynamic> stats;

  const ExpenseClaimsPage({required this.claims, required this.stats});
}

class NotificationsPage {
  final List<AlertNotificationModel> alerts;
  final int unreadCount;

  const NotificationsPage({required this.alerts, required this.unreadCount});
}

class EmployeeService {
  final ApiClient _client;

  final Map<String, String> _bankNamesById = {};
  final Map<String, String> _reportTypeNamesById = {};
  Map<String, dynamic> _settings = const {};

  EmployeeService({ApiClient? client})
    : _client = client ?? ApiClient.instance;

  Map<String, dynamic> get settings => _settings;

  Future<Map<String, dynamic>> fetchWorkspace() async {
    final data = await _client.get(ApiConstants.workspaceEndpoint);
    if (data is! Map<String, dynamic>) return const {};

    final banks = data['banks'];
    if (banks is List) {
      _bankNamesById.clear();
      for (final b in banks) {
        if (b is Map) {
          final id = (b['id'] ?? b['_id'] ?? '').toString();
          final name = (b['name'] ?? '').toString();
          final code = (b['code'] ?? '').toString();
          if (id.isNotEmpty) {
            _bankNamesById[id] = code.isNotEmpty && name.isNotEmpty
                ? '$name ($code)'
                : (name.isNotEmpty ? name : code);
          }
        }
      }
    }

    final reportTypes = data['reportTypes'];
    if (reportTypes is List) {
      _reportTypeNamesById.clear();
      for (final rt in reportTypes) {
        if (rt is Map) {
          final id = (rt['id'] ?? rt['_id'] ?? '').toString();
          final name = (rt['name'] ?? '').toString();
          if (id.isNotEmpty && name.isNotEmpty) {
            _reportTypeNamesById[id] = name;
          }
        }
      }
    }

    if (data['settings'] is Map) {
      _settings = Map<String, dynamic>.from(data['settings'] as Map);
    }
    return data;
  }

  Future<SiteVisitsPage> fetchMyVisits({int page = 1, int limit = 100}) async {
    final tzMinutes = (-DateTime.now().timeZoneOffset.inMinutes).toString();
    final data = await _client.get(
      ApiConstants.mySiteVisitsEndpoint,
      query: {
        'page': page.toString(),
        'limit': limit.toString(),
        'tz': tzMinutes,
      },
    );
    if (data is! Map<String, dynamic>) {
      return const SiteVisitsPage(tasks: [], total: 0, counts: {});
    }

    final records = data['records'] is Map
        ? Map<String, dynamic>.from(data['records'] as Map)
        : const <String, dynamic>{};

    final assignments = _asMapList(records['assignments']);
    final propertiesById = _indexById(_asMapList(records['properties']));
    final clientsById = _indexById(_asMapList(records['clients']));
    final inspectionsByAssignment = <String, Map<String, dynamic>>{};
    for (final insp in _asMapList(records['inspections'])) {
      final asgId = (insp['assignmentId'] ?? '').toString();
      if (asgId.isNotEmpty) inspectionsByAssignment[asgId] = insp;
    }
    final reportsByProperty = <String, Map<String, dynamic>>{};
    for (final rep in _asMapList(records['reports'])) {
      final propId = (rep['propertyId'] ?? '').toString();
      if (propId.isNotEmpty) reportsByProperty[propId] = rep;
    }

    final tasks = assignments.map((asg) {
      final propertyId = (asg['propertyId'] ?? '').toString();
      final property = propertiesById[propertyId] ?? const <String, dynamic>{};
      final clientId = (property['clientId'] ?? '').toString();
      final client = clientsById[clientId] ?? const <String, dynamic>{};
      final inspection = inspectionsByAssignment[(asg['id'] ?? '').toString()];
      final report = reportsByProperty[propertyId];
      return _mapAssignmentToModel(
        asg: asg,
        property: property,
        client: client,
        inspection: inspection,
        report: report,
      );
    }).toList();

    final rawCounts = data['counts'] is Map
        ? Map<String, dynamic>.from(data['counts'] as Map)
        : const <String, dynamic>{};
    final counts = rawCounts.map(
      (k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0),
    );

    return SiteVisitsPage(
      tasks: tasks,
      total: (data['total'] as num?)?.toInt() ?? tasks.length,
      counts: counts,
    );
  }

  Future<EmployeeModel?> fetchAssignmentFile(String assignmentId) async {
    final data = await _client.get(
      ApiConstants.assignmentFileEndpoint(assignmentId),
    );
    if (data is! Map<String, dynamic>) return null;
    final records = data['records'] is Map
        ? Map<String, dynamic>.from(data['records'] as Map)
        : const <String, dynamic>{};
    final assignments = _asMapList(records['assignments']);
    final asg = assignments.firstWhere(
      (a) => (a['id'] ?? a['_id'] ?? '').toString() == assignmentId,
      orElse: () => assignments.isNotEmpty ? assignments.first : const {},
    );
    if (asg.isEmpty) return null;
    final props = _asMapList(records['properties']);
    final property = props.isNotEmpty ? props.first : const <String, dynamic>{};
    final clients = _asMapList(records['clients']);
    final client = clients.isNotEmpty ? clients.first : const <String, dynamic>{};
    final inspections = _asMapList(records['inspections']);
    final inspection = inspections.firstWhere(
      (i) => (i['assignmentId'] ?? '').toString() == assignmentId,
      orElse: () => inspections.isNotEmpty ? inspections.first : const {},
    );
    final reports = _asMapList(records['reports']);
    final report = reports.isNotEmpty ? reports.first : null;
    return _mapAssignmentToModel(
      asg: asg,
      property: property,
      client: client,
      inspection: inspection.isEmpty ? null : inspection,
      report: report,
    );
  }

  Future<List<Map<String, dynamic>>> fetchMyVisitLog() async {
    final data = await _client.get(ApiConstants.myVisitLogEndpoint);
    if (data is Map<String, dynamic> && data['rows'] is List) {
      return _asMapList(data['rows']);
    }
    return const [];
  }

  Future<void> acceptTask(String assignmentId) async {
    await _client.post(ApiConstants.acceptSiteVisitEndpoint(assignmentId));
  }

  Future<void> recordVisitStep({
    required String assignmentId,
    required String step,
    Map<String, dynamic>? location,
  }) async {
    await _client.post(
      ApiConstants.siteVisitStepsEndpoint(assignmentId),
      body: {
        'step': step,
        'location': ?location,
      },
    );
  }

  Future<void> trackVisitPoints({
    required String assignmentId,
    required List<Map<String, dynamic>> points,
  }) async {
    if (points.isEmpty) return;
    await _client.post(
      ApiConstants.siteVisitTrackEndpoint(assignmentId),
      body: {'points': points},
    );
  }

  Future<void> saveInspectionDraft({
    required String assignmentId,
    required Map<String, dynamic> form,
    required List<Map<String, dynamic>> attachments,
  }) async {
    await _client.put(
      ApiConstants.siteVisitDraftEndpoint(assignmentId),
      body: {'form': form, 'attachments': attachments},
    );
  }

  Future<void> submitInspection({
    required String assignmentId,
    required Map<String, dynamic> form,
    required List<Map<String, dynamic>> attachments,
    Map<String, dynamic>? location,
  }) async {
    await _client.post(
      ApiConstants.siteVisitInspectionEndpoint(assignmentId),
      body: {
        'form': form,
        'attachments': attachments,
        'location': ?location,
      },
    );
  }

  Future<Map<String, dynamic>?> uploadLocalFile({
    required String filePath,
    String category = 'general',
  }) async {
    final uploaded = await _client.uploadFiles(
      filePaths: [filePath],
      category: category,
    );
    if (uploaded.isEmpty) return null;
    final first = Map<String, dynamic>.from(uploaded.first);
    if (first['url'] != null) {
      first['url'] = _client.resolveUrl(first['url'].toString());
    }
    return first;
  }

  Future<Map<String, dynamic>> uploadDataUrl({
    required String dataUrl,
    required String name,
    String category = 'plan',
  }) async {
    final uploaded = await _client.uploadDataUrl(
      dataUrl: dataUrl,
      name: name,
      category: category,
    );
    final result = Map<String, dynamic>.from(uploaded);
    if (result['url'] != null) {
      result['url'] = _client.resolveUrl(result['url'].toString());
    }
    return result;
  }

  Future<ExpenseClaimsPage> fetchClaims({int page = 1, int limit = 100}) async {
    final data = await _client.get(
      ApiConstants.expenseClaimsEndpoint,
      query: {'mine': '1', 'page': page.toString(), 'limit': limit.toString()},
    );
    if (data is! Map<String, dynamic>) {
      return const ExpenseClaimsPage(claims: [], stats: {});
    }
    final records = data['records'] is Map
        ? Map<String, dynamic>.from(data['records'] as Map)
        : const <String, dynamic>{};
    final claims = _asMapList(records['expenses'])
        .map(
          (item) => ClaimModel.fromBackendJson(
            item,
            resolveUrl: _client.resolveUrl,
          ),
        )
        .toList();
    final stats = data['stats'] is Map
        ? Map<String, dynamic>.from(data['stats'] as Map)
        : const <String, dynamic>{};
    return ExpenseClaimsPage(claims: claims, stats: stats);
  }

  Future<String?> createExpenseClaim({
    required String type,
    required double amount,
    required String expenseDate,
    String description = '',
    Map<String, dynamic>? proof,
  }) async {
    final data = await _client.post(
      ApiConstants.expenseClaimsEndpoint,
      body: {
        'expense': {
          'type': type,
          'amount': amount,
          'expenseDate': expenseDate,
          'description': description,
          'proof': ?proof,
        },
      },
    );
    if (data is Map && data['result'] is Map) {
      return (data['result']['id'] ?? '').toString();
    }
    return null;
  }

  Future<NotificationsPage> fetchNotifications({
    String? currentUserId,
    int page = 1,
    int limit = 50,
  }) async {
    final data = await _client.get(
      ApiConstants.notificationsEndpoint,
      query: {'page': page.toString(), 'limit': limit.toString()},
    );
    if (data is! Map<String, dynamic>) {
      return const NotificationsPage(alerts: [], unreadCount: 0);
    }
    final records = data['records'] is Map
        ? Map<String, dynamic>.from(data['records'] as Map)
        : const <String, dynamic>{};
    final alerts = _asMapList(records['notifications'])
        .map(
          (item) => AlertNotificationModel.fromBackendJson(
            item,
            currentUserId: currentUserId,
          ),
        )
        .toList();
    final unread = (data['unread'] as num?)?.toInt() ??
        alerts.where((a) => !a.isRead).length;
    return NotificationsPage(alerts: alerts, unreadCount: unread);
  }

  Future<void> markNotificationsRead({
    List<String>? ids,
    bool all = false,
  }) async {
    if (!all && (ids == null || ids.isEmpty)) return;
    await _client.post(
      ApiConstants.notificationsReadEndpoint,
      body: all ? {'all': true} : {'ids': ids},
    );
  }

  Future<Map<String, dynamic>> reverseGeocode(double lat, double lng) async {
    final data = await _client.get(
      ApiConstants.geoReverseEndpoint,
      query: {'lat': lat.toString(), 'lng': lng.toString()},
    );
    return data is Map<String, dynamic> ? data : const {};
  }

  EmployeeModel _mapAssignmentToModel({
    required Map<String, dynamic> asg,
    required Map<String, dynamic> property,
    required Map<String, dynamic> client,
    Map<String, dynamic>? inspection,
    Map<String, dynamic>? report,
  }) {
    final status = (asg['status'] ?? 'New').toString();
    final step = (asg['step'] ?? 'not_started').toString();
    final draft = asg['draft'] is Map
        ? Map<String, dynamic>.from(asg['draft'] as Map)
        : null;
    final rawVisitDate = asg['visitDate']?.toString();

    int stage = 0;
    if (status == 'Completed') {
      stage = 4;
    } else if (status == 'Rework') {
      stage = 3;
    } else if (status == 'In Progress') {
      if (step == 'arrived' || step == 'inspecting' || draft != null) {
        stage = 3;
      } else {
        stage = 2;
      }
    } else if (status == 'Accepted') {
      stage = 1;
    }

    final bankId = (property['bankId'] ?? '').toString();
    final bankResolved = _bankNamesById[bankId] ?? '';
    final branch = (property['branch'] ?? property['bankBranch'] ?? '').toString();
    final bankRef = (property['bankFileRef'] ?? '').toString();
    final bankParts = [
      if (bankResolved.isNotEmpty) bankResolved,
      if (branch.isNotEmpty) branch,
    ];
    final bankDisplay = bankParts.isEmpty
        ? (bankRef.isNotEmpty ? bankRef : '—')
        : (bankRef.isNotEmpty ? '${bankParts.join(', ')} ($bankRef)' : bankParts.join(', '));

    final reportTypeId = (property['reportTypeId'] ?? '').toString();
    final reportTypeDisplay =
        _reportTypeNamesById[reportTypeId] ??
        (property['reportType'] ?? property['type'] ?? 'Property Valuation')
            .toString();

    final city = (property['city'] ?? property['district'] ?? '').toString();
    final address = (property['address'] ?? '').toString();
    final locationDisplay = city.isNotEmpty
        ? city
        : (address.isNotEmpty ? address : 'Site Location');

    final today = DateTime.now().toIso8601String().substring(0, 10);
    final isOverdue = status != 'Completed' &&
        rawVisitDate != null &&
        rawVisitDate.isNotEmpty &&
        rawVisitDate.compareTo(today) < 0;

    final rawDocs = property['documents'] is List
        ? property['documents'] as List
        : const [];
    final relatedDocs = rawDocs
        .whereType<Map>()
        .map((d) {
          final map = Map<String, dynamic>.from(d);
          if (map['url'] != null && map['url'].toString().isNotEmpty) {
            map['url'] = _client.resolveUrl(map['url'].toString());
          }
          return RelatedDocumentModel.fromJson(map);
        })
        .toList();

    final reworkRaw = asg['reworkNotes'] is List
        ? asg['reworkNotes'] as List
        : const [];
    final reworkNotes = reworkRaw
        .whereType<Map>()
        .where((n) => n['resolved'] != true)
        .map((n) {
          final reason = (n['reason'] ?? '').toString();
          final notes = (n['notes'] ?? '').toString();
          return [reason, notes].where((s) => s.isNotEmpty).join(' — ');
        })
        .where((s) => s.isNotEmpty)
        .toList();

    Map<String, dynamic>? effectiveFormState = draft;
    if (effectiveFormState == null && inspection != null) {
      effectiveFormState = {
        'form': inspection['form'] is Map
            ? Map<String, dynamic>.from(inspection['form'] as Map)
            : const <String, dynamic>{},
        'attachments': inspection['attachments'] is List
            ? List<dynamic>.from(inspection['attachments'] as List)
            : const <dynamic>[],
        'submittedAt': inspection['submittedAt'],
      };
    }

    final hasDrafter = report != null &&
        report['drafterId'] != null &&
        report['drafterId'].toString().isNotEmpty;

    return EmployeeModel(
      id: (asg['id'] ?? asg['_id'] ?? '').toString(),
      propertyId: (asg['propertyId'] ?? '').toString(),
      fileNo: (property['fileNo'] ?? 'VAL/—').toString(),
      propertyName: (property['name'] ?? 'Property').toString(),
      customerName:
          (client['name'] ?? property['ownerName'] ?? property['applicantName'] ?? 'Client')
              .toString(),
      customerPhone:
          (client['phone'] ?? property['phone'] ?? '').toString(),
      bankName: bankDisplay,
      location: locationDisplay,
      fullAddress: address,
      date: EmployeeModel.formatBackendDate(rawVisitDate),
      rawVisitDate: rawVisitDate,
      status: status,
      step: step,
      isDraft: draft != null,
      isOverdue: isOverdue,
      isServerLocked: status == 'Completed' && hasDrafter,
      loanType: (property['loanType'] ?? '—').toString(),
      reportType: reportTypeDisplay,
      propertyDescription: [
        if ((property['name'] ?? '').toString().isNotEmpty)
          property['name'].toString(),
        if ((property['type'] ?? '').toString().isNotEmpty)
          property['type'].toString(),
        if (property['area'] != null && property['area'].toString().isNotEmpty)
          '${property['area']} sq.ft',
      ].join(' — '),
      instructions: (asg['instructions'] ?? '').toString().isNotEmpty
          ? asg['instructions'].toString()
          : 'Capture road frontage and all four boundaries with photos.',
      currentStage: stage,
      completedAt: asg['completedAt'] != null
          ? DateTime.tryParse(asg['completedAt'].toString())
          : null,
      relatedDocuments: relatedDocs,
      reworkNotes: reworkNotes,
      rideInfo: asg['ride'] is Map
          ? Map<String, dynamic>.from(asg['ride'] as Map)
          : null,
      serverDraft: effectiveFormState,
      propertyLat: (property['lat'] as num?)?.toDouble(),
      propertyLng: (property['lng'] as num?)?.toDouble(),
    );
  }

  List<Map<String, dynamic>> _asMapList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Map<String, Map<String, dynamic>> _indexById(List<Map<String, dynamic>> items) {
    final map = <String, Map<String, dynamic>>{};
    for (final item in items) {
      final id = (item['id'] ?? item['_id'] ?? '').toString();
      if (id.isNotEmpty) map[id] = item;
    }
    return map;
  }

  // Fallback initial demo datasets (used in offline/widget tests when syncAll is not called)
  List<EmployeeModel> getInitialTasks() {
    return const [
      EmployeeModel(
        id: '1',
        fileNo: 'VAL/2026/0104',
        propertyName: 'Kumaran Nagar Plot 14',
        customerName: 'Deepa Krishnan',
        customerPhone: '9876500006',
        bankName: 'Canara Bank, Erode Main (CAN/TPR/1120)',
        location: 'Tiruppur',
        fullAddress: 'Plot 14, Kumaran Nagar Extn, Tiruppur 641601',
        propertyDescription: 'Kumaran Nagar Plot 14 — Vacant Land, 3600 sq.ft',
        reportType: 'Vacant Land Valuation',
        loanType: '—',
        instructions: 'Capture road frontage and all four boundaries with photos.',
        date: '02 Nov 2026',
        status: 'Accepted',
        isOverdue: true,
        currentStage: 1,
      ),
      EmployeeModel(
        id: '2',
        fileNo: 'VAL/2026/0103',
        propertyName: 'Prakash Rao Villa',
        customerName: 'Prakash Rao',
        customerPhone: '9840012345',
        bankName: 'ICICI Bank',
        location: 'Chennai',
        fullAddress: 'Plot 8, 4th Main Road, Velachery, Chennai 600042',
        propertyDescription: 'Prakash Rao Villa — Residential House, 2400 sq.ft',
        reportType: 'Residential Property Valuation',
        loanType: 'Home Loan',
        instructions: 'Verify interior finishing and electrical fixtures.',
        date: '03 Nov 2026',
        status: 'New',
        isOverdue: true,
        currentStage: 0,
      ),
      EmployeeModel(
        id: '3',
        fileNo: 'VAL/2026/0106',
        propertyName: 'Kavitha Sundar Residence',
        customerName: 'Kavitha Sundar',
        customerPhone: '9789012345',
        bankName: 'State Bank of India',
        location: 'Coimbatore',
        fullAddress: '12 Gandhipuram, Coimbatore 641012',
        propertyDescription: 'Kavitha Sundar Residence — 2BHK Apartment, 1250 sq.ft',
        reportType: 'Apartment Valuation',
        date: '19 Oct 2026',
        status: 'Completed',
        isOverdue: false,
        currentStage: 4,
      ),
      EmployeeModel(
        id: '4',
        fileNo: 'VAL/2026/0108',
        propertyName: 'Fathima Begum Residence',
        customerName: 'Fathima Begum',
        customerPhone: '9443012345',
        bankName: 'Indian Bank',
        location: 'Trichy',
        fullAddress: '45 Thillai Nagar, Trichy 620018',
        propertyDescription: 'Fathima Begum Residence — Individual Villa, 1800 sq.ft',
        reportType: 'Residential Valuation',
        date: '13 Oct 2026',
        status: 'Completed',
        isOverdue: false,
        currentStage: 4,
      ),
      EmployeeModel(
        id: '5',
        fileNo: 'VAL/2026/0109',
        propertyName: 'Vijay Anand Residence',
        customerName: 'Vijay Anand',
        customerPhone: '9894012345',
        bankName: 'State Bank of India',
        location: 'Salem',
        fullAddress: '78 Fairlands, Salem 636016',
        propertyDescription: 'Vijay Anand Residence — Independent House, 2100 sq.ft',
        reportType: 'Residential Valuation',
        date: '10 Oct 2026',
        status: 'Completed',
        isOverdue: false,
        currentStage: 4,
      ),
      EmployeeModel(
        id: '6',
        fileNo: 'VAL/2026/0111',
        propertyName: 'Ganesh Murthy Residence',
        customerName: 'Ganesh Murthy',
        customerPhone: '9842012345',
        bankName: 'HDFC Bank',
        location: 'Madurai',
        fullAddress: '15 KK Nagar, Madurai 625020',
        propertyDescription: 'Ganesh Murthy Residence — Commercial Shop, 800 sq.ft',
        reportType: 'Commercial Valuation',
        date: '05 Oct 2026',
        status: 'Completed',
        isOverdue: false,
        currentStage: 4,
      ),
      EmployeeModel(
        id: '7',
        fileNo: 'VAL/2026/0112',
        propertyName: 'Anitha Selvam Villa',
        customerName: 'Anitha Selvam',
        customerPhone: '9940012345',
        bankName: 'Canara Bank',
        location: 'Chennai',
        fullAddress: '22 Besant Nagar, Chennai 600090',
        propertyDescription: 'Anitha Selvam Villa — Luxury Bungalow, 4500 sq.ft',
        reportType: 'Residential Valuation',
        date: '28 Sep 2026',
        status: 'Completed',
        isOverdue: false,
        currentStage: 4,
      ),
    ];
  }

  List<ClaimModel> getInitialClaims() {
    return const [
      ClaimModel(
        id: '1',
        claimNo: 'CLM/2026/0042',
        title: 'Fuel conveyance for Tiruppur site inspection (VAL/2026/0104)',
        category: 'Travel / Fuel',
        amount: '₹ 850',
        amountValue: 850.0,
        date: '13 Nov 2026',
        status: 'Pending Approval',
        hasReceiptProof: true,
        receiptFileName: 'fuel_receipt_tiruppur.jpg',
        employeeName: 'Ravi Shankar',
      ),
      ClaimModel(
        id: '2',
        claimNo: 'CLM/2026/0038',
        title: 'Lunch and tea during outstation field visit at Kumaran Nagar',
        category: 'Food / Refreshments',
        amount: '₹ 350',
        amountValue: 350.0,
        date: '12 Nov 2026',
        status: 'Pending Approval',
        hasReceiptProof: false,
        employeeName: 'Ravi Shankar',
      ),
      ClaimModel(
        id: '3',
        claimNo: 'CLM/2026/0031',
        title: 'Toll charges & site printouts for OMR Green Meadows Villa',
        category: 'Site Prints / Misc',
        amount: '₹ 420',
        amountValue: 420.0,
        date: '05 Nov 2026',
        status: 'Approved & Paid',
        hasReceiptProof: true,
        receiptFileName: 'toll_receipt_omr.jpg',
        hasPaymentProof: true,
        paymentMethod: 'Bank Transfer (NEFT)',
        paymentDate: '07 Nov 2026',
        txnId: 'NEFT202611079023',
        employeeName: 'Ravi Shankar',
      ),
      ClaimModel(
        id: '4',
        claimNo: 'CLM/2026/0024',
        title: 'Cab fare from Railway Station to Trichy site inspection',
        category: 'Travel / Fuel',
        amount: '₹ 780',
        amountValue: 780.0,
        date: '28 Oct 2026',
        status: 'Approved & Paid',
        hasReceiptProof: true,
        receiptFileName: 'cab_bill_trichy.pdf',
        hasPaymentProof: true,
        paymentMethod: 'UPI Settlement',
        paymentDate: '30 Oct 2026',
        txnId: 'UPI630948129041',
        employeeName: 'Ravi Shankar',
      ),
    ];
  }

  List<AlertNotificationModel> getInitialAlerts() {
    return const [
      AlertNotificationModel(
        id: '1',
        title: 'New site assignment',
        description:
            'VAL/2026/0103 — Prakash Rao Villa, Velachery. Visit on 03 Nov.',
        timeAgo: '21 days ago',
        isRead: false,
        relatedFileNo: 'VAL/2026/0103',
      ),
      AlertNotificationModel(
        id: '2',
        title: 'Expense claim approved',
        description:
            'Your claim CLM/2026/0031 for ₹ 420 has been settled via NEFT.',
        timeAgo: '14 days ago',
        isRead: true,
      ),
    ];
  }
}
