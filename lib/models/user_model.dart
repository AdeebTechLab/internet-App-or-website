class UserModel {
  final String id;
  final String fullName;
  final String email;
  final String mobile;
  final String packageTier;
  final bool isActive;
  final double currentBill;
  final String role;

  UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.mobile,
    required this.packageTier,
    required this.isActive,
    required this.currentBill,
    this.role = 'user',
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['uid'] ?? json['id'] ?? '',
      fullName: json['fullName'] ?? '',
      email: json['email'] ?? '',
      mobile: json['mobileNumber'] ?? json['mobile'] ?? '',
      packageTier: json['activePackage']?['name'] ?? 'None',
      isActive: json['activePackageStatus'] == 'active',
      currentBill: (json['activePackage']?['price'] ?? 0.0).toDouble(),
      role: json['role'] ?? 'user',
    );
  }
}
