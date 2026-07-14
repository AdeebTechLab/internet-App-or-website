import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/firebase_service.dart';

class NotificationBell extends StatelessWidget {
  final String target; // 'admin' or userId
  final Color iconColor;

  const NotificationBell({
    super.key,
    required this.target,
    this.iconColor = const Color(0xFF004AC6),
  });

  @override
  Widget build(BuildContext context) {
    final firebaseService = FirebaseService();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: firebaseService.getNotificationsStream(target),
      builder: (context, snapshot) {
        int unreadCount = 0;
        if (snapshot.hasData) {
          unreadCount = snapshot.data!.docs
              .where((doc) => doc.data()['isRead'] == false)
              .length;
        }

        return Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: Icon(Icons.notifications_outlined, color: iconColor),
              onPressed: () {
                context.push('/notifications', extra: target);
              },
            ),
            if (unreadCount > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: Text(
                    unreadCount > 9 ? '9+' : unreadCount.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      height: 1,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ).animate().scale(duration: 300.ms, curve: Curves.elasticOut),
              ),
          ],
        );
      },
    );
  }
}
