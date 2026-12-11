/// A LibraryHub user profile, stored in Firestore at users/{uid}.
/// The uid is the document id, so it is not saved inside the fields.
class AppUser {
  const AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.studentId,
    required this.phone,
  });

  final String uid;
  final String fullName;
  final String email;
  final String studentId;
  final String phone;

  /// Builds a user from a Firestore document. Missing fields fall back to
  /// empty text instead of crashing.
  factory AppUser.fromMap(Map<String, dynamic> map, {required String uid}) {
    return AppUser(
      uid: uid,
      fullName: (map['fullName'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      studentId: (map['studentId'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'fullName': fullName,
        'email': email,
        'studentId': studentId,
        'phone': phone,
      };

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) {
      return email.isNotEmpty ? email[0].toUpperCase() : '?';
    }
    final first = parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return (first + last).toUpperCase();
  }

  AppUser copyWith({
    String? fullName,
    String? email,
    String? studentId,
    String? phone,
  }) {
    return AppUser(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      studentId: studentId ?? this.studentId,
      phone: phone ?? this.phone,
    );
  }
}
