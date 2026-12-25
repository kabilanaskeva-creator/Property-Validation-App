class UserModel {
  final String id;
  final String name;
  final String role;
  final String rawRole;
  final String email;
  final String phone;
  final String initials;
  final int completedTasks;
  final int openTasks;
  final String? profileImagePath;
  final String? teamId;
  final String? adminId;
  final String? signature;

  const UserModel({
    required this.id,
    required this.name,
    required this.role,
    this.rawRole = 'site_engineer',
    required this.email,
    required this.phone,
    required this.initials,
    required this.completedTasks,
    required this.openTasks,
    this.profileImagePath,
    this.teamId,
    this.adminId,
    this.signature,
  });

  static String formatRoleLabel(String role) {
    switch (role) {
      case 'site_engineer':
        return 'Site Engineer';
      case 'admin':
        return 'Admin';
      case 'super_admin':
        return 'Super Admin';
      case 'report_drafter':
        return 'Report Drafter';
      case 'draft_verifier':
        return 'Document Verifier';
      case 'report_checker':
        return 'Report Checker';
      default:
        return role.isEmpty ? 'Site Engineer' : role;
    }
  }

  static String computeInitials(String name, {String fallback = 'RS'}) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return fallback;
    if (parts.length == 1) {
      final word = parts.first;
      return word.length >= 2
          ? word.substring(0, 2).toUpperCase()
          : word.toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? role,
    String? rawRole,
    String? email,
    String? phone,
    String? initials,
    int? completedTasks,
    int? openTasks,
    String? profileImagePath,
    String? teamId,
    String? adminId,
    String? signature,
    bool clearProfileImage = false,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      rawRole: rawRole ?? this.rawRole,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      initials: initials ?? this.initials,
      completedTasks: completedTasks ?? this.completedTasks,
      openTasks: openTasks ?? this.openTasks,
      profileImagePath: clearProfileImage
          ? null
          : (profileImagePath ?? this.profileImagePath),
      teamId: teamId ?? this.teamId,
      adminId: adminId ?? this.adminId,
      signature: signature ?? this.signature,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'role': rawRole,
      'roleLabel': role,
      'email': email,
      'phone': phone,
      'initials': initials,
      'completedTasks': completedTasks,
      'openTasks': openTasks,
      'profileImagePath': profileImagePath,
      'teamId': teamId,
      'adminId': adminId,
      'signature': signature,
    };
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? '').toString();
    final rawRole = (json['role'] ?? 'site_engineer').toString();
    final roleLabel = json['roleLabel'] != null
        ? json['roleLabel'].toString()
        : formatRoleLabel(rawRole);
    final initials = (json['initials'] ?? '').toString().isNotEmpty
        ? json['initials'].toString()
        : computeInitials(name);

    return UserModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: name,
      role: roleLabel,
      rawRole: rawRole,
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      initials: initials,
      completedTasks: (json['completedTasks'] as num?)?.toInt() ?? 0,
      openTasks: (json['openTasks'] as num?)?.toInt() ?? 0,
      profileImagePath: json['profileImagePath']?.toString(),
      teamId: (json['teamId'] ?? json['adminId'])?.toString(),
      adminId: json['adminId']?.toString(),
      signature: json['signature']?.toString(),
    );
  }
}
