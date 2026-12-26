class UserRoleBrief {
  final int id;
  final String name;
  final String displayNameAr;
  final String displayNameEn;

  const UserRoleBrief({
    required this.id,
    required this.name,
    required this.displayNameAr,
    required this.displayNameEn,
  });

  factory UserRoleBrief.fromJson(Map<String, dynamic> json) {
    return UserRoleBrief(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      displayNameAr: (json['display_name_ar'] ?? '').toString(),
      displayNameEn: (json['display_name_en'] ?? '').toString(),
    );
  }
}

class AuthUser {
  final int id;
  final String fullName;
  final String username;
  final String phone;
  final String avatarUrl;
  final bool isActive;
  final bool isProtected;
  final List<UserRoleBrief> roles;

  const AuthUser({
    required this.id,
    required this.fullName,
    required this.username,
    required this.phone,
    required this.avatarUrl,
    required this.isActive,
    required this.isProtected,
    required this.roles,
  });

  String get displayName => fullName.trim().isNotEmpty ? fullName.trim() : username;

  String get primaryRoleAr =>
      roles.isNotEmpty && roles.first.displayNameAr.trim().isNotEmpty
          ? roles.first.displayNameAr
          : (isProtected ? 'المطور الرئيسي' : 'مستخدم');

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    final rolesList = rawRoles is List
        ? rawRoles
            .whereType<Map<String, dynamic>>()
            .map(UserRoleBrief.fromJson)
            .toList()
        : <UserRoleBrief>[];
    return AuthUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fullName: (json['full_name'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      avatarUrl: (json['avatar_url'] ?? '').toString(),
      isActive: json['is_active'] != false,
      isProtected: json['is_protected'] == true,
      roles: rolesList,
    );
  }
}

class AuthCapabilities {
  final bool isSuperAdmin;
  final Set<String> permissions;
  final Set<String> modules;

  const AuthCapabilities({
    required this.isSuperAdmin,
    required this.permissions,
    required this.modules,
  });

  factory AuthCapabilities.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const AuthCapabilities(
        isSuperAdmin: false,
        permissions: {},
        modules: {},
      );
    }
    final perms = (json['permissions'] is List)
        ? (json['permissions'] as List).map((e) => e.toString()).toSet()
        : <String>{};
    final mods = (json['modules'] is List)
        ? (json['modules'] as List).map((e) => e.toString()).toSet()
        : <String>{};
    return AuthCapabilities(
      isSuperAdmin: json['is_super_admin'] == true,
      permissions: perms,
      modules: mods,
    );
  }
}
