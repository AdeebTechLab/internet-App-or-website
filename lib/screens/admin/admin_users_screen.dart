import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../services/firebase_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/custom_card.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  void _showApprovalDialog(BuildContext context, String userId, Map<String, dynamic> package) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Approve Package', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          content: Text('Are you sure you want to approve ${package['name']}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                final service = FirebaseService();
                await service.approvePackage(userId, package, 30);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Package Approved Successfully')),
                  );
                }
              },
              child: const Text('Approve'),
            ),
          ],
        );
      }
    );
  }

  void _showDeleteDialog(BuildContext context, String userId, String userName) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Delete User', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.red)),
          content: Text('Are you sure you want to delete $userName? This action cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                final service = FirebaseService();
                await service.deleteUser(userId);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('User deleted successfully')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              child: const Text('Delete'),
            ),
          ],
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    final firebaseService = FirebaseService();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FF),
      appBar: AppBar(
        title: Text('Manage Users', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
        backgroundColor: const Color(0xFF004AC6),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
              decoration: InputDecoration(
                hintText: 'Search users by name, email, or ID...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF004AC6)),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF004AC6), width: 2),
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: firebaseService.getAllUsersStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No users found.'));
                }

                var users = snapshot.data!.docs.where((d) => (d.data() as Map<String,dynamic>)['role'] != 'admin').toList();

                if (_searchQuery.isNotEmpty) {
                  users = users.where((d) {
                    final data = d.data() as Map<String, dynamic>;
                    final name = (data['fullName'] ?? '').toString().toLowerCase();
                    final email = (data['email'] ?? '').toString().toLowerCase();
                    final customerId = (data['customerId'] ?? '').toString().toLowerCase();
                    return name.contains(_searchQuery) || email.contains(_searchQuery) || customerId.contains(_searchQuery);
                  }).toList();
                }

                if (users.isEmpty) {
                  return const Center(child: Text('No matching users found.'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final userData = users[index].data() as Map<String, dynamic>;
              final userId = users[index].id;
              final isPending = userData['activePackageStatus'] == 'waiting_for_approval';
              final pendingPackage = userData['pendingInvoice'];

              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: InkWell(
                  onTap: () {
                    context.push('/admin-user-details', extra: {'userId': userId, 'userData': userData});
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: CustomCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(userData['fullName'] ?? 'Unknown User', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)),
                            ),
                            if (isPending)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                                child: const Text('Pending', style: TextStyle(color: Colors.orange, fontSize: 12)),
                              ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => _showDeleteDialog(context, userId, userData['fullName'] ?? 'Unknown User'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('User ID: ${userData['customerId'] ?? 'N/A'}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF004AC6))),
                        Text('Email: ${userData['email']}'),
                        Text('Mobile: ${userData['mobileNumber']}'),
                        if (isPending && pendingPackage != null) ...[
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () => _showApprovalDialog(context, userId, pendingPackage),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                            child: const Text('Approve Package'),
                          ),
                        ] else if (userData['activePackageStatus'] == 'active') ...[
                          const SizedBox(height: 8),
                          Text('Active Package: ${userData['activePackage']?['name']}'),
                        ]
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    ),
    ],
    ),
    );
  }
}
