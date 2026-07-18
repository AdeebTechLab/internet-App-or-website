import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  // Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Get Current User ID
  String? get currentUserId => _auth.currentUser?.uid;

  // Sign Up
  Future<UserCredential> signUp({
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
    try {
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final String customerId = (Random().nextInt(900000) + 100000).toString();

      // Create initial user document in Firestore
      await _firestore.collection('users').doc(userCredential.user!.uid).set({
        'uid': userCredential.user!.uid,
        'customerId': customerId,
        'email': email,
        'fullName': fullName,
        'mobileNumber': mobileNumber,
        'address': address,
        'cnic': cnic,
        'cnicFrontUrl': cnicFrontUrl,
        'cnicBackUrl': cnicBackUrl,
        if (profileUrl != null) 'profilePic': profileUrl,
        'createdAt': FieldValue.serverTimestamp(),
        // Initial package state - user will not have an active package until they purchase one
        'activePackage': null, 
        'packageDeadline': null,
        'activePackageStatus': null,
        'pendingInvoice': null,
        'role': 'user',
      });

      return userCredential;
    } catch (e) {
      rethrow;
    }
  }

  // Sign In
  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      rethrow;
    }
  }

  // Sign Out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Reset Password
  Future<void> resetPassword({required String email}) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // Get User Profile Data Stream
  Stream<DocumentSnapshot<Map<String, dynamic>>> getUserProfileStream() {
    if (currentUserId == null) throw Exception('User not logged in');
    return _firestore.collection('users').doc(currentUserId).snapshots();
  }

  // Set Pending Invoice
  Future<void> setPendingInvoice(Map<String, dynamic> package) async {
    if (currentUserId == null) throw Exception('User not logged in');

    await _firestore.collection('users').doc(currentUserId).set({
      'pendingInvoice': package,
    }, SetOptions(merge: true));
  }

  // Submit Invoice for Approval
  Future<void> submitInvoiceForApproval(String packageName, double price, int durationDays, {String? receiptUrl}) async {
    if (currentUserId == null) throw Exception('User not logged in');

    await _firestore.collection('users').doc(currentUserId).update({
      'activePackageStatus': 'waiting_for_approval',
      'pendingInvoice': FieldValue.delete(),
      'rejectionRemarks': FieldValue.delete(),
      'activePackage': {
        'name': packageName,
        'price': price,
        'speed': '100 Mbps', // Example speed
      },
      if (receiptUrl != null) 'lastReceiptUrl': receiptUrl,
    });
  }

  // Reactivate/Upgrade Package
  Future<void> activatePackage(String packageName, double price, int durationDays) async {
    if (currentUserId == null) throw Exception('User not logged in');
    
    final deadline = DateTime.now().add(Duration(days: durationDays));

    await _firestore.collection('users').doc(currentUserId).update({
      'activePackage': {
        'name': packageName,
        'price': price,
        'speed': '100 Mbps', // Example speed
      },
      'packageDeadline': Timestamp.fromDate(deadline),
    });
  }

  // Record Transaction with optional receipt URL
  Future<void> recordTransaction({
    required String packageName,
    required double amount,
    required String status,
    String? receiptUrl,
  }) async {
    if (currentUserId == null) throw Exception('User not logged in');

    await _firestore.collection('transactions').add({
      'userId': currentUserId,
      'packageName': packageName,
      'amount': amount,
      'status': status,
      'date': FieldValue.serverTimestamp(),
      if (receiptUrl != null) 'receiptUrl': receiptUrl,
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getTransactionsStream() {
    if (currentUserId == null) throw Exception('User not logged in');
    
    return _firestore
        .collection('transactions')
        .where('userId', isEqualTo: currentUserId)
        .snapshots();
  }
  // Create Support Ticket
  Future<void> createSupportTicket({
    required String subject,
    required String description,
    required String category,
    required String userName,
    required String customerId,
  }) async {
    if (currentUserId == null) throw Exception('User not logged in');
    
    await _firestore.collection('support_tickets').add({
      'userId': currentUserId,
      'userName': userName,
      'customerId': customerId,
      'subject': subject,
      'description': description,
      'category': category,
      'status': 'Open',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Get Support Tickets Stream
  Stream<QuerySnapshot<Map<String, dynamic>>> getSupportTicketsStream() {
    if (currentUserId == null) throw Exception('User not logged in');
    
    return _firestore
        .collection('support_tickets')
        .where('userId', isEqualTo: currentUserId)
        .snapshots();
  }
  // Update User Profile
  Future<void> updateUserProfile({
    required String fullName,
    required String mobileNumber,
    required String address,
  }) async {
    if (currentUserId == null) throw Exception('User not logged in');
    
    await _firestore.collection('users').doc(currentUserId).update({
      'fullName': fullName,
      'mobileNumber': mobileNumber,
      'address': address,
    });
  }

  // Update Profile Picture
  Future<void> updateProfilePicture(String photoUrl) async {
    if (currentUserId == null) throw Exception('User not logged in');
    
    await _auth.currentUser?.updatePhotoURL(photoUrl);
    
    await _firestore.collection('users').doc(currentUserId).update({
      'profilePic': photoUrl,
    });
  }

  // --- Admin Functions ---

  Stream<QuerySnapshot<Map<String, dynamic>>> getAllUsersStream() {
    return _firestore.collection('users').snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getAllTransactionsStream() {
    return _firestore.collection('transactions').orderBy('date', descending: true).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getAllSupportTicketsStream() {
    return _firestore.collection('support_tickets').orderBy('createdAt', descending: true).snapshots();
  }

  Future<void> approvePackage(String userId, Map<String, dynamic> package, int durationDays) async {
    final deadline = DateTime.now().add(Duration(days: durationDays));
    await _firestore.collection('users').doc(userId).update({
      'activePackage': package,
      'packageDeadline': Timestamp.fromDate(deadline),
      'activePackageStatus': 'active',
      'pendingInvoice': FieldValue.delete(),
    });
  }

  Future<void> updateUserStatus(String userId, String status) async {
    await _firestore.collection('users').doc(userId).update({
      'activePackageStatus': status,
    });
  }

  Future<void> rejectUserInvoice(String userId, String remarks) async {
    await _firestore.collection('users').doc(userId).update({
      'activePackageStatus': 'rejected',
      'rejectionRemarks': remarks,
    });
  }

  Future<void> updateTransactionStatus(String txId, String status, {String? remarks}) async {
    await _firestore.collection('transactions').doc(txId).update({
      'status': status,
      if (remarks != null) 'remarks': remarks,
    });
  }

  Future<void> deleteTransactions(List<String> txIds) async {
    final batch = _firestore.batch();
    for (var id in txIds) {
      batch.delete(_firestore.collection('transactions').doc(id));
    }
    await batch.commit();
  }

  Future<void> deleteSupportTickets(List<String> ticketIds) async {
    final batch = _firestore.batch();
    for (var id in ticketIds) {
      batch.delete(_firestore.collection('support_tickets').doc(id));
    }
    await batch.commit();
  }

  Future<void> resolveTicket(String ticketId) async {
    await _firestore.collection('support_tickets').doc(ticketId).update({
      'status': 'Resolved',
    });
  }

  Future<void> changePassword(String newPassword) async {
    if (_auth.currentUser == null) throw Exception('User not logged in');
    await _auth.currentUser!.updatePassword(newPassword);
  }

  Future<void> deleteUser(String userId) async {
    // In a real production app, this would also need a Cloud Function to delete the Auth record.
    // Here we delete their Firestore document to remove them from the app system.
    await _firestore.collection('users').doc(userId).delete();
  }

  Future<void> updateUserAdminDetails(String userId, Map<String, dynamic> data) async {
    await _firestore.collection('users').doc(userId).update(data);
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> getUserStream(String userId) {
    return _firestore.collection('users').doc(userId).snapshots();
  }

  // --- Notifications ---

  Future<void> sendNotification({
    required String target, // 'admin' or userId
    required String title,
    required String body,
    String type = 'general',
  }) async {
    await _firestore.collection('notifications').add({
      'target': target,
      'title': title,
      'body': body,
      'type': type,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getNotificationsStream(String target) {
    return _firestore
        .collection('notifications')
        .where('target', isEqualTo: target)
        .snapshots(); // Order locally to avoid requiring Firestore composite indexes
  }

  Future<void> markNotificationAsRead(String docId) async {
    await _firestore.collection('notifications').doc(docId).update({
      'isRead': true,
    });
  }

  Future<void> checkAndSendExpiryNotification(Map<String, dynamic> userData) async {
    if (currentUserId == null) return;
    
    final Timestamp? deadlineTimestamp = userData['packageDeadline'];
    final Timestamp? lastNotifiedTimestamp = userData['lastExpiryNotificationDate'];
    
    if (deadlineTimestamp != null) {
      final deadline = deadlineTimestamp.toDate();
      final now = DateTime.now();
      final difference = deadline.difference(now).inDays;
      
      if (difference <= 7 && difference >= 0 && userData['activePackageStatus'] == 'active') {
        bool shouldNotify = false;
        if (lastNotifiedTimestamp == null) {
          shouldNotify = true;
        } else {
          final lastNotified = lastNotifiedTimestamp.toDate();
          // If we haven't notified them recently about this upcoming expiry
          if (now.difference(lastNotified).inDays > 7) {
            shouldNotify = true;
          }
        }

        if (shouldNotify) {
          await sendNotification(
            target: currentUserId!,
            title: 'Package Expiring Soon',
            body: 'Your internet package will expire in $difference days. Please renew to avoid interruption.',
            type: 'expiry',
          );
          
          await _firestore.collection('users').doc(currentUserId).update({
            'lastExpiryNotificationDate': FieldValue.serverTimestamp(),
          });
        }
      }
    }
  }
}
