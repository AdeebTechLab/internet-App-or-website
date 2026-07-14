import 'dart:async';
import '../models/user_model.dart';
import '../models/payment_model.dart';

class MockApiService {
  Future<UserModel?> login(String email, String password) async {
    await Future.delayed(const Duration(seconds: 2)); // Simulate network
    if (email.isNotEmpty && password.isNotEmpty) {
      return UserModel(
        id: 'u123',
        fullName: 'Muhammad Abdullah',
        email: email,
        mobile: '(555) 123-4567',
        packageTier: 'Premium Fiber',
        isActive: true,
        currentBill: 49.99,
      );
    }
    return null; // Login failed
  }

  Future<List<PaymentModel>> getPaymentHistory(String userId) async {
    await Future.delayed(const Duration(seconds: 1)); // Simulate network
    return [
      PaymentModel(id: 'p1', packageName: 'Gigabit Pro', date: DateTime.now().subtract(const Duration(days: 10)), amount: 89.99, status: 'Paid'),
      PaymentModel(id: 'p2', packageName: 'Gigabit Pro', date: DateTime.now().subtract(const Duration(days: 40)), amount: 89.99, status: 'Paid'),
      PaymentModel(id: 'p3', packageName: 'Fiber 500', date: DateTime.now().subtract(const Duration(days: 70)), amount: 59.99, status: 'Paid'),
    ];
  }
}
