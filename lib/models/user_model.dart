class UserModel {
  final String id;
  final String name;
  final String role;
  final String email;
  final String phone;
  final String initials;
  final int completedTasks;
  final int openTasks;
  final String? profileImagePath;

  const UserModel({
    required this.id,
    required this.name,
    required this.role,
    required this.email,
    required this.phone,
    required this.initials,
    required this.completedTasks,
    required this.openTasks,
    this.profileImagePath,
  });

  UserModel copyWith({
    String? id,
    String? name,
    String? role,
    String? email,
    String? phone,
    String? initials,
    int? completedTasks,
    int? openTasks,
    String? profileImagePath,
    bool clearProfileImage = false,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      initials: initials ?? this.initials,
      completedTasks: completedTasks ?? this.completedTasks,
      openTasks: openTasks ?? this.openTasks,
      profileImagePath: clearProfileImage
          ? null
          : (profileImagePath ?? this.profileImagePath),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'role': role,
      'email': email,
      'phone': phone,
      'initials': initials,
      'completedTasks': completedTasks,
      'openTasks': openTasks,
      'profileImagePath': profileImagePath,
    };
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      role: json['role'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      initials: json['initials'] ?? 'RS',
      completedTasks: json['completedTasks'] ?? 0,
      openTasks: json['openTasks'] ?? 0,
      profileImagePath: json['profileImagePath'],
    );
  }
}
