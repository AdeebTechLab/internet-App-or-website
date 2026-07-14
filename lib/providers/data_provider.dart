import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firebase_service.dart';

class DataProvider with ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  
  Stream<DocumentSnapshot<Map<String, dynamic>>> get userProfileStream {
    return _firebaseService.getUserProfileStream();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> get transactionsStream {
    return _firebaseService.getTransactionsStream();
  }
}

