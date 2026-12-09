class EmployeeModel {
  final String id;
  final String fileNo;
  final String propertyName;
  final String customerName;
  final String customerPhone;
  final String bankName;
  final String location;
  final String fullAddress;
  final String date;
  final String
  status; // 'New', 'Accepted', 'In Progress', 'Completed', 'Rework'
  final bool isDraft;
  final bool isOverdue;
  final String loanType;
  final String reportType;
  final String propertyDescription;
  final String instructions;
  final int currentStage; // 0: Accept, 1: Start Visit, 2: Arrived, 3: Inspection, 4: Submitted
  final DateTime? completedAt;

  const EmployeeModel({
    required this.id,
    required this.fileNo,
    required this.propertyName,
    required this.customerName,
    this.customerPhone = '9876500006',
    required this.bankName,
    required this.location,
    this.fullAddress = '',
    required this.date,
    required this.status,
    this.isDraft = false,
    this.isOverdue = false,
    this.loanType = '—',
    this.reportType = 'Vacant Land Valuation',
    this.propertyDescription = '',
    this.instructions =
        'Capture road frontage and all four boundaries with photos.',
    this.currentStage = 1,
    this.completedAt,
  });

  static const Duration editGracePeriod = Duration(hours: 1);

  bool get isCompletedTask => status == 'Completed' || currentStage >= 4;

  Duration get remainingEditDuration {
    if (!isCompletedTask || completedAt == null) return Duration.zero;
    final elapsed = DateTime.now().difference(completedAt!);
    final remaining = editGracePeriod - elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  bool get isEditWindowActive =>
      isCompletedTask && remainingEditDuration > Duration.zero;

  String get remainingEditShortLabel {
    final rem = remainingEditDuration;
    if (rem <= Duration.zero) return '0m left';
    final mins = rem.inMinutes;
    if (mins >= 1) return '${mins}m left';
    return '<1m left';
  }

  DateTime? get parsedDate {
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

  EmployeeModel copyWith({
    String? id,
    String? fileNo,
    String? propertyName,
    String? customerName,
    String? customerPhone,
    String? bankName,
    String? location,
    String? fullAddress,
    String? date,
    String? status,
    bool? isDraft,
    bool? isOverdue,
    String? loanType,
    String? reportType,
    String? propertyDescription,
    String? instructions,
    int? currentStage,
    DateTime? completedAt,
  }) {
    return EmployeeModel(
      id: id ?? this.id,
      fileNo: fileNo ?? this.fileNo,
      propertyName: propertyName ?? this.propertyName,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      bankName: bankName ?? this.bankName,
      location: location ?? this.location,
      fullAddress: fullAddress ?? this.fullAddress,
      date: date ?? this.date,
      status: status ?? this.status,
      isDraft: isDraft ?? this.isDraft,
      isOverdue: isOverdue ?? this.isOverdue,
      loanType: loanType ?? this.loanType,
      reportType: reportType ?? this.reportType,
      propertyDescription: propertyDescription ?? this.propertyDescription,
      instructions: instructions ?? this.instructions,
      currentStage: currentStage ?? this.currentStage,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fileNo': fileNo,
      'propertyName': propertyName,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'bankName': bankName,
      'location': location,
      'fullAddress': fullAddress,
      'date': date,
      'status': status,
      'isDraft': isDraft,
      'isOverdue': isOverdue,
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
      id: json['id'] ?? '',
      fileNo: json['fileNo'] ?? '',
      propertyName: json['propertyName'] ?? '',
      customerName: json['customerName'] ?? '',
      customerPhone: json['customerPhone'] ?? '9876500006',
      bankName: json['bankName'] ?? '',
      location: json['location'] ?? '',
      fullAddress: json['fullAddress'] ?? '',
      date: json['date'] ?? '',
      status: json['status'] ?? 'New',
      isDraft: json['isDraft'] ?? false,
      isOverdue: json['isOverdue'] ?? false,
      loanType: json['loanType'] ?? '—',
      reportType: json['reportType'] ?? 'Vacant Land Valuation',
      propertyDescription: json['propertyDescription'] ?? '',
      instructions:
          json['instructions'] ??
          'Capture road frontage and all four boundaries with photos.',
      currentStage: json['currentStage'] ?? 0,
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
  final bool hasReceiptProof;
  final String? receiptFileName;
  final String? receiptFilePath;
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
    this.hasReceiptProof = false,
    this.receiptFileName,
    this.receiptFilePath,
    this.receiptFileSize,
    this.hasPaymentProof = false,
    this.paymentMethod,
    this.paymentDate,
    this.txnId,
    required this.employeeName,
  });

  ClaimModel copyWith({
    String? id,
    String? claimNo,
    String? title,
    String? category,
    String? amount,
    double? amountValue,
    String? date,
    String? status,
    bool? hasReceiptProof,
    String? receiptFileName,
    String? receiptFilePath,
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
      hasReceiptProof: hasReceiptProof ?? this.hasReceiptProof,
      receiptFileName: receiptFileName ?? this.receiptFileName,
      receiptFilePath: receiptFilePath ?? this.receiptFilePath,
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

  const AlertNotificationModel({
    required this.id,
    required this.title,
    required this.description,
    required this.timeAgo,
    this.isRead = false,
    this.relatedFileNo,
  });

  AlertNotificationModel copyWith({
    String? id,
    String? title,
    String? description,
    String? timeAgo,
    bool? isRead,
    String? relatedFileNo,
  }) {
    return AlertNotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      timeAgo: timeAgo ?? this.timeAgo,
      isRead: isRead ?? this.isRead,
      relatedFileNo: relatedFileNo ?? this.relatedFileNo,
    );
  }
}
