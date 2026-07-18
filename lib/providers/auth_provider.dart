import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firebase_service.dart';

class AuthProvider with ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  
  bool _isLoading = false;
  String? _error;
  String _role = 'user';

  User? get currentUser => FirebaseAuth.instance.currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => currentUser != null;
  String get role => _role;
  bool get isAdmin => _role == 'admin';

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final cred = await _firebaseService.signIn(email: email, password: password);
      
      // Fetch role
      if (cred.user != null) {
        final doc = await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).get();
        if (doc.exists) {
          _role = doc.data()?['role'] ?? 'user';
        }
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = e.message ?? "Invalid email or password";
    } catch (e) {
      _error = "An error occurred";
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> signup({
    required String email,
    required String password,
    required String fullName,
    required String mobileNumber,
    required String address,
    required String cnic,
    required String cnicFrontUrl,
    required String cnicBackUrl,
    String? profileUrl,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _firebaseService.signUp(
        email: email,
        password: password,
        fullName: fullName,
        mobileNumber: mobileNumber,
        address: address,
        cnic: cnic,
        cnicFrontUrl: cnicFrontUrl,
        cnicBackUrl: cnicBackUrl,
        profileUrl: profileUrl,
      );

      // Sign out immediately so user is forced to login manually
      await _firebaseService.signOut();

      _role = 'user';
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = e.message ?? "Registration failed";
    } catch (e) {
      _error = "An error occurred: $e";
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  void logout() {
    _firebaseService.signOut();
    _role = 'user';
    notifyListeners();
  }

  Future<bool> resetPassword(String email) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _firebaseService.resetPassword(email: email);
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = e.message ?? "Password reset failed";
    } catch (e) {
      _error = "An error occurred";
    }
    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> changePassword(String newPassword) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _firebaseService.changePassword(newPassword);
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = e.message ?? "Failed to change password (requires recent login)";
    } catch (e) {
      _error = "An error occurred: $e";
    }
    _isLoading = false;
    notifyListeners();
    return false;
  }
}

