/// The two roles of BH Hub.
enum UserRole {
  landlord('landlord', 'Landlord'),
  tenant('tenant', 'Tenant');

  const UserRole(this.value, this.label);

  /// Value stored in Firestore.
  final String value;

  /// Text shown to the user.
  final String label;

  static UserRole fromValue(String? value) {
    return UserRole.values.firstWhere(
      (role) => role.value == value,
      orElse: () => UserRole.tenant,
    );
  }
}

/// Profile stored in the `users` collection (document id = Firebase Auth uid).
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
  });

  final String uid;
  final String email;
  final String name;
  final UserRole role;

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    return AppUser(
      uid: uid,
      email: (data['email'] ?? '') as String,
      name: (data['name'] ?? '') as String,
      role: UserRole.fromValue(data['role'] as String?),
    );
  }
}
