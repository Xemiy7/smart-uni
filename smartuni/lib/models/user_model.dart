class UserModel {
  final int? id;
  final String username;
  final String email;
  final String role;
  final String status;
  final String? matricNumber;

  const UserModel({
    this.id,
    required this.username,
    required this.email,
    required this.role,
    this.status = 'active',
    this.matricNumber,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] != null ? int.tryParse(json['id'].toString()) : null,
      username: (json['username'] ?? json['name'] ?? '') as String,
      email: (json['email'] ?? '') as String,
      role: (json['role'] ?? 'student') as String,
      status: (json['status'] ?? 'active') as String,
      matricNumber: json['matric_no']?.toString() ?? json['matricNumber']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'username': username,
      'email': email,
      'role': role,
      'status': status,
      if (matricNumber != null) 'matric_no': matricNumber,
    };
  }
}
