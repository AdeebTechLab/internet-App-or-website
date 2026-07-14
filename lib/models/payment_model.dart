class PaymentModel {
  final String id;
  final String packageName;
  final DateTime date;
  final double amount;
  final String status;

  PaymentModel({
    required this.id,
    required this.packageName,
    required this.date,
    required this.amount,
    required this.status,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: json['id'],
      packageName: json['packageName'],
      date: DateTime.parse(json['date']),
      amount: json['amount'],
      status: json['status'],
    );
  }
}
