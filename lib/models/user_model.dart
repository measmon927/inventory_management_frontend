class UserProfile {
  final String name;
  final String email;
  final String role;
  final String workspaceName;
  final String? avatarPath;

  const UserProfile({
    required this.name,
    required this.email,
    required this.role,
    this.workspaceName = 'Stock Manager',
    this.avatarPath,
  });

  UserProfile copyWith({
    String? name,
    String? email,
    String? role,
    String? workspaceName,
    String? avatarPath,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      workspaceName: workspaceName ?? this.workspaceName,
      avatarPath: avatarPath ?? this.avatarPath,
    );
  }

  factory UserProfile.fromEmail(String email) {
    final localPart = email.split('@').first;
    final words = localPart
        .split(RegExp(r'[._-]+'))
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .toList();
    final displayName = words.isEmpty ? 'Workspace User' : words.join(' ');
    return UserProfile(
      name: displayName,
      email: email,
      role: 'Owner',
    );
  }

  

  factory UserProfile.fromJson(Map<String, dynamic> json, {String? fallbackEmail}) {
    final email = (json['email']?.toString().trim().isNotEmpty == true)
        ? json['email'].toString().trim()
        : (fallbackEmail ?? 'user@stockmanager.app');
    final rawName = (json['name'] ?? json['username'])?.toString().trim();
    final name = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : UserProfile.fromEmail(email).name;
    final rawRole = json['role']?.toString().trim();
    final role = (rawRole != null && rawRole.isNotEmpty)
        ? '${rawRole[0].toUpperCase()}${rawRole.substring(1)}'
        : 'Owner';
    final workspace = json['workspace']?.toString().trim();

    return UserProfile(
      name: name,
      email: email,
      role: role,
      workspaceName:
          (workspace != null && workspace.isNotEmpty) ? workspace : 'Stock Manager',
      avatarPath: json['avatarPath']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'role': role,
        'workspace': workspaceName,
        if (avatarPath != null) 'avatarPath': avatarPath,
      };
}
