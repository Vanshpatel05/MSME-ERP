class UserModel {
  final String id;
  final String employeeCode;
  final String name;
  final String phone;
  final String? email;
  final String role;
  final String status;

  UserModel({
    required this.id,
    required this.employeeCode,
    required this.name,
    required this.phone,
    this.email,
    required this.role,
    required this.status,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      employeeCode: json['employeeCode']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString(),
      role: json['role']?.toString() ?? 'staff',
      status: json['status']?.toString() ?? 'active',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employeeCode': employeeCode,
      'name': name,
      'phone': phone,
      'email': email,
      'role': role,
      'status': status,
    };
  }

  bool get isAdmin => role == 'admin';
}
