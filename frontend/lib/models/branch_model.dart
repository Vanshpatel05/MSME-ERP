class BranchModel {
  final String id;
  final String name;
  final String code;
  final String? address;
  final String status;

  BranchModel({
    required this.id,
    required this.name,
    required this.code,
    this.address,
    required this.status,
  });

  factory BranchModel.fromJson(Map<String, dynamic> json) {
    return BranchModel(
      id: json['_id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Dipika Cement Depo',
      code: json['code']?.toString() ?? '',
      address: json['address']?.toString(),
      status: json['status']?.toString() ?? 'active',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'code': code,
      'address': address,
      'status': status,
    };
  }

  bool get isDcd01 => code == 'DCD-01';
  bool get isDcd02 => code == 'DCD-02';

  String get displayName => '$code • $name ${address != null ? '($address)' : ''}';
}
