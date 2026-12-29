class RelatedDocumentModel {
  final String id;
  final String name;
  final String category;
  final String url;

  const RelatedDocumentModel({
    required this.id,
    required this.name,
    this.category = 'property',
    this.url = '',
  });

  factory RelatedDocumentModel.fromJson(Map<String, dynamic> json) {
    return RelatedDocumentModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? 'document').toString(),
      category: (json['category'] ?? json['type'] ?? 'property').toString(),
      url: (json['url'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'url': url,
  };
}

class EmployeeModel {
  final String id;
  final String? propertyId;
  final String fileNo;
  final String propertyName;
  final String customerName;
  final String customerPhone;
  final String bankName;
  final String location;
  final String fullAddress;
  final String date;
  final String? rawVisitDate;
  final String
  status; // 'New', 'Accepted', 'In Progress', 'Completed', 'Rework'
  final String step; // 'not_started', 'started', 'ride', 'arrived', 'inspecting', 'submitted'
  final bool isDraft;
  final bool isOverdue;
  final bool isServerLocked;
  final String loanType;
  final String reportType;
  final String propertyDescription;
  final String instructions;
  final int currentStage; // 0: Accept, 1: Start Visit, 2: Arrived, 3: Inspection, 4: Submitted
  final DateTime? completedAt;
  final List<RelatedDocumentModel> relatedDocuments;
  final List<String> reworkNotes;
  final Map<String, dynamic>? rideInfo;
  final Map<String, dynamic>? serverDraft;
  final double? propertyLat;
  final double? propertyLng;

  const EmployeeModel({
    required this.id,
    this.propertyId,
    required this.fileNo,
    required this.propertyName,
    required this.customerName,
    this.customerPhone = '9876500006',
    required this.bankName,
    required this.location,
    this.fullAddress = '',
    required this.date,
    this.rawVisitDate,
    required this.status,
    this.step = 'not_started',
    this.isDraft = false,
    this.isOverdue = false,
    this.isServerLocked = false,
    this.loanType = '—',
    this.reportType = 'Vacant Land Valuation',
    this.propertyDescription = '',
    this.instructions =
        'Capture road frontage and all four boundaries with photos.',
    this.currentStage = 1,
    this.completedAt,
    this.relatedDocuments = const [],
    this.reworkNotes = const [],
    this.rideInfo,
    this.serverDraft,
    this.propertyLat,
    this.propertyLng,
  });

  static const Duration editGracePeriod = Duration(hours: 1);

  bool get isCompletedTask => status == 'Completed' || currentStage >= 4;

  Duration get remainingEditDuration {
    if (!isCompletedTask || isServerLocked) return Duration.zero;
    if (completedAt == null) return Duration.zero;
    final elapsed = DateTime.now().difference(completedAt!);
    final remaining = editGracePeriod - elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  bool get isEditWindowActive =>
      isCompletedTask && !isServerLocked && remainingEditDuration > Duration.zero;

  String get remainingEditShortLabel {
    final rem = remainingEditDuration;
    if (rem <= Duration.zero) return '0m left';
    final mins = rem.inMinutes;
    if (mins >= 1) return '${mins}m left';
    return '<1m left';
  }

  DateTime? get parsedDate {
    if (rawVisitDate != null && rawVisitDate!.isNotEmpty) {
      final iso = DateTime.tryParse(rawVisitDate!);
      if (iso != null) return iso;
    }
    final isoDirect = DateTime.tryParse(date.trim());
    if (isoDirect != null) return isoDirect;
    try {
      final parts = date.trim().split(' ');
      if (parts.length >= 3) {
        final day = int.parse(parts[0]);
        const monthMap = {
          'Jan': 1,
          'Feb': 2,
          'Mar': 3,
          'Apr': 4,
          'May': 5,
          'Jun': 6,
          'Jul': 7,
          'Aug': 8,
          'Sep': 9,
          'Oct': 10,
          'Nov': 11,
          'Dec': 12,
        };
        final month = monthMap[parts[1]] ?? 1;
        final year = int.parse(parts[2]);
        return DateTime(year, month, day);
      }
    } catch (_) {}
    return null;
  }

  static String formatBackendDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '—';
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return raw;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final local = parsed.toLocal();
    final dd = local.day.toString().padLeft(2, '0');
    return '$dd ${months[local.month - 1]} ${local.year}';
  }

  EmployeeModel copyWith({
    String? id,
    String? propertyId,
    String? fileNo,
    String? propertyName,
    String? customerName,
    String? customerPhone,
    String? bankName,
    String? location,
    String? fullAddress,
    String? date,
    String? rawVisitDate,
    String? status,
    String? step,
    bool? isDraft,
    bool? isOverdue,
    bool? isServerLocked,
    String? loanType,
    String? reportType,
    String? propertyDescription,
    String? instructions,
    int? currentStage,
    DateTime? completedAt,
    List<RelatedDocumentModel>? relatedDocuments,
    List<String>? reworkNotes,
    Map<String, dynamic>? rideInfo,
    Map<String, dynamic>? serverDraft,
    double? propertyLat,
    double? propertyLng,
  }) {
    return EmployeeModel(
      id: id ?? this.id,
      propertyId: propertyId ?? this.propertyId,
      fileNo: fileNo ?? this.fileNo,
      propertyName: propertyName ?? this.propertyName,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      bankName: bankName ?? this.bankName,
      location: location ?? this.location,
      fullAddress: fullAddress ?? this.fullAddress,
      date: date ?? this.date,
      rawVisitDate: rawVisitDate ?? this.rawVisitDate,
      status: status ?? this.status,
      step: step ?? this.step,
      isDraft: isDraft ?? this.isDraft,
      isOverdue: isOverdue ?? this.isOverdue,
      isServerLocked: isServerLocked ?? this.isServerLocked,
      loanType: loanType ?? this.loanType,
      reportType: reportType ?? this.reportType,
      propertyDescription: propertyDescription ?? this.propertyDescription,
      instructions: instructions ?? this.instructions,
      currentStage: currentStage ?? this.currentStage,
      completedAt: completedAt ?? this.completedAt,
      relatedDocuments: relatedDocuments ?? this.relatedDocuments,
      reworkNotes: reworkNotes ?? this.reworkNotes,
      rideInfo: rideInfo ?? this.rideInfo,
      serverDraft: serverDraft ?? this.serverDraft,
      propertyLat: propertyLat ?? this.propertyLat,
      propertyLng: propertyLng ?? this.propertyLng,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'propertyId': propertyId,
      'fileNo': fileNo,
      'propertyName': propertyName,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'bankName': bankName,
      'location': location,
      'fullAddress': fullAddress,
      'date': date,
      'rawVisitDate': rawVisitDate,
      'status': status,
      'step': step,
      'isDraft': isDraft,
      'isOverdue': isOverdue,
      'isServerLocked': isServerLocked,
      'loanType': loanType,
      'reportType': reportType,
      'propertyDescription': propertyDescription,
      'instructions': instructions,
      'currentStage': currentStage,
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  factory EmployeeModel.fromJson(Map<String, dynamic> json) {
    return EmployeeModel(
      id: (json['id'] ?? '').toString(),
      propertyId: json['propertyId']?.toString(),
      fileNo: (json['fileNo'] ?? '').toString(),
      propertyName: (json['propertyName'] ?? '').toString(),
      customerName: (json['customerName'] ?? '').toString(),
      customerPhone: (json['customerPhone'] ?? '9876500006').toString(),
      bankName: (json['bankName'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      fullAddress: (json['fullAddress'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      rawVisitDate: json['rawVisitDate']?.toString(),
      status: (json['status'] ?? 'New').toString(),
      step: (json['step'] ?? 'not_started').toString(),
      isDraft: json['isDraft'] == true,
      isOverdue: json['isOverdue'] == true,
      isServerLocked: json['isServerLocked'] == true,
      loanType: (json['loanType'] ?? '—').toString(),
      reportType: (json['reportType'] ?? 'Vacant Land Valuation').toString(),
      propertyDescription: (json['propertyDescription'] ?? '').toString(),
      instructions:
          (json['instructions'] ??
                  'Capture road frontage and all four boundaries with photos.')
              .toString(),
      currentStage: (json['currentStage'] as num?)?.toInt() ?? 0,
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'].toString())
          : null,
    );
  }
}

class ClaimModel {
  final String id;
  final String claimNo;
  final String title;
  final String category;
  final String amount;
  final double amountValue;
  final String date;
  final String status; // 'Pending Approval', 'Approved & Paid', 'Rejected'
  final String? rejectionReason;
  final bool hasReceiptProof;
  final String? receiptFileName;
  final String? receiptFilePath;
  final String? receiptFileUrl;
  final String? receiptFileSize;
  final bool hasPaymentProof;
  final String? paymentMethod;
  final String? paymentDate;
  final String? txnId;
  final String employeeName;

  const ClaimModel({
    required this.id,
    required this.claimNo,
    required this.title,
    required this.category,
    required this.amount,
    this.amountValue = 0.0,
    required this.date,
    required this.status,
    this.rejectionReason,
    this.hasReceiptProof = false,
    this.receiptFileName,
    this.receiptFilePath,
    this.receiptFileUrl,
    this.receiptFileSize,
    this.hasPaymentProof = false,
    this.paymentMethod,
    this.paymentDate,
    this.txnId,
    required this.employeeName,
  });

  factory ClaimModel.fromBackendJson(
    Map<String, dynamic> json, {
    String Function(String url)? resolveUrl,
  }) {
    final amountNum = (json['amount'] as num?)?.toDouble() ?? 0.0;
    final rawStatus = (json['status'] ?? 'Pending').toString();
    final uiStatus = switch (rawStatus) {
      'Approved' => 'Approved & Paid',
      'Rejected' => 'Rejected',
      _ => 'Pending Approval',
    };
    final proof = json['proof'] is Map
        ? Map<String, dynamic>.from(json['proof'] as Map)
        : null;
    final payment = json['paymentDetails'] is Map
        ? Map<String, dynamic>.from(json['paymentDetails'] as Map)
        : null;
    final rawProofUrl = proof?['url']?.toString();
    final resolvedProofUrl =
        rawProofUrl != null && rawProofUrl.isNotEmpty && resolveUrl != null
        ? resolveUrl(rawProofUrl)
        : rawProofUrl;
    final id = (json['id'] ?? json['_id'] ?? '').toString();
    final type = (json['type'] ?? 'Other').toString();
    final description = (json['description'] ?? '').toString();
    final expenseDate =
        (json['expenseDate'] ?? json['createdAt'] ?? '').toString();

    return ClaimModel(
      id: id,
      claimNo: id.toUpperCase(),
      title: description.isNotEmpty ? description : type,
      category: type,
      amount: '₹ ${amountNum.round()}',
      amountValue: amountNum,
      date: EmployeeModel.formatBackendDate(expenseDate),
      status: uiStatus,
      rejectionReason: json['rejectionReason']?.toString(),
      hasReceiptProof: proof != null,
      receiptFileName: proof?['name']?.toString(),
      receiptFileUrl: resolvedProofUrl,
      hasPaymentProof: payment?['proof'] != null,
      paymentMethod: payment?['paymentMethod']?.toString(),
      paymentDate: payment?['paymentDate']?.toString(),
      txnId: (payment?['reference'] ?? payment?['transactionId'])?.toString(),
      employeeName: (json['userName'] ?? '').toString(),
    );
  }

  ClaimModel copyWith({
    String? id,
    String? claimNo,
    String? title,
    String? category,
    String? amount,
    double? amountValue,
    String? date,
    String? status,
    String? rejectionReason,
    bool? hasReceiptProof,
    String? receiptFileName,
    String? receiptFilePath,
    String? receiptFileUrl,
    String? receiptFileSize,
    bool? hasPaymentProof,
    String? paymentMethod,
    String? paymentDate,
    String? txnId,
    String? employeeName,
  }) {
    return ClaimModel(
      id: id ?? this.id,
      claimNo: claimNo ?? this.claimNo,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      amountValue: amountValue ?? this.amountValue,
      date: date ?? this.date,
      status: status ?? this.status,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      hasReceiptProof: hasReceiptProof ?? this.hasReceiptProof,
      receiptFileName: receiptFileName ?? this.receiptFileName,
      receiptFilePath: receiptFilePath ?? this.receiptFilePath,
      receiptFileUrl: receiptFileUrl ?? this.receiptFileUrl,
      receiptFileSize: receiptFileSize ?? this.receiptFileSize,
      hasPaymentProof: hasPaymentProof ?? this.hasPaymentProof,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentDate: paymentDate ?? this.paymentDate,
      txnId: txnId ?? this.txnId,
      employeeName: employeeName ?? this.employeeName,
    );
  }
}

class AlertNotificationModel {
  final String id;
  final String title;
  final String description;
  final String timeAgo;
  final bool isRead;
  final String? relatedFileNo;
  final String? assignmentId;

  const AlertNotificationModel({
    required this.id,
    required this.title,
    required this.description,
    required this.timeAgo,
    this.isRead = false,
    this.relatedFileNo,
    this.assignmentId,
  });

  factory AlertNotificationModel.fromBackendJson(
    Map<String, dynamic> json, {
    String? currentUserId,
  }) {
    final message = (json['message'] ?? '').toString();
    final link = (json['link'] ?? '').toString();
    final readBy = (json['readBy'] is List)
        ? (json['readBy'] as List).map((e) => e.toString()).toSet()
        : const <String>{};
    final isRead =
        currentUserId != null &&
        currentUserId.isNotEmpty &&
        readBy.contains(currentUserId);
    final fileMatch = RegExp(r'VAL/\d{4}/\d+').firstMatch(message);
    String? assignmentId;
    final taskLinkMatch = RegExp(r'/engineer/tasks/([^/\s]+)').firstMatch(link);
    if (taskLinkMatch != null) {
      assignmentId = taskLinkMatch.group(1);
    }

    return AlertNotificationModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      title: (json['title'] ?? 'Notification').toString(),
      description: message,
      timeAgo: _formatRelativeTime(json['at']?.toString()),
      isRead: isRead,
      relatedFileNo: fileMatch?.group(0),
      assignmentId: assignmentId,
    );
  }

  static String _formatRelativeTime(String? iso) {
    if (iso == null || iso.isEmpty) return 'Just now';
    final at = DateTime.tryParse(iso);
    if (at == null) return iso;
    final diff = DateTime.now().difference(at.toLocal());
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  AlertNotificationModel copyWith({
    String? id,
    String? title,
    String? description,
    String? timeAgo,
    bool? isRead,
    String? relatedFileNo,
    String? assignmentId,
  }) {
    return AlertNotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      timeAgo: timeAgo ?? this.timeAgo,
      isRead: isRead ?? this.isRead,
      relatedFileNo: relatedFileNo ?? this.relatedFileNo,
      assignmentId: assignmentId ?? this.assignmentId,
    );
  }
}
