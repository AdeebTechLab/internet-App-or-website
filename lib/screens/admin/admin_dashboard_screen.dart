import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/firebase_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/custom_card.dart';
import '../../widgets/notification_bell.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firebaseService = FirebaseService();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FF),
      appBar: AppBar(
        title: Text('Admin Dashboard', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
        backgroundColor: const Color(0xFF004AC6),
        actions: const [
          NotificationBell(target: 'admin', iconColor: Colors.white),
          SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Overview', style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF0B1C30))),
              const SizedBox(height: 16),
              StreamBuilder<QuerySnapshot>(
                stream: firebaseService.getAllUsersStream(),
                builder: (context, userSnapshot) {
                  final totalUsers = userSnapshot.data?.docs.where((d) => (d.data() as Map<String,dynamic>)['role'] != 'admin').length ?? 0;
                  final pendingUsers = userSnapshot.data?.docs.where((d) {
                    final data = d.data() as Map<String, dynamic>;
                    return data['activePackageStatus'] == 'waiting_for_approval';
                  }).length ?? 0;

                  return Row(
                    children: [
                      Expanded(
                        child: _buildStatCard('Total Users', totalUsers.toString(), Icons.people, Colors.blue),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildStatCard('Pending Approvals', pendingUsers.toString(), Icons.pending_actions, Colors.orange),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              StreamBuilder<QuerySnapshot>(
                stream: firebaseService.getAllSupportTicketsStream(),
                builder: (context, ticketSnapshot) {
                  final openTickets = ticketSnapshot.data?.docs.where((d) => (d.data() as Map<String,dynamic>)['status'] == 'Open').length ?? 0;
                  return _buildStatCard('Open Support Tickets', openTickets.toString(), Icons.support_agent, Colors.red);
                }
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return CustomCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 12),
          Text(value, style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF0B1C30))),
          const SizedBox(height: 4),
          Text(title, style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF434655))),
        ],
      ),
    );
  }
}
