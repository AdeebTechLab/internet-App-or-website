import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/firebase_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/custom_card.dart';

class AdminTransactionsScreen extends StatelessWidget {
  const AdminTransactionsScreen({super.key});

  void _showTransactionDetails(BuildContext context, String txId, Map<String, dynamic> txData) {
    final firebaseService = FirebaseService();
    final userId = txData['userId'];

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: FutureBuilder<DocumentSnapshot>(
            future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator()]),
                );
              }
              if (!snapshot.hasData || !snapshot.data!.exists) {
                return const Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Text('User data not found'),
                );
              }

              final userData = snapshot.data!.data() as Map<String, dynamic>;
              final isPending = txData['status']?.toString().toLowerCase().contains('pending') ?? false;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Transaction Details', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
                    const Divider(),
                    Text('User Info', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text('Name: ${userData['fullName'] ?? 'N/A'}'),
                    Text('Email: ${userData['email'] ?? 'N/A'}'),
                    Text('Mobile: ${userData['mobileNumber'] ?? 'N/A'}'),
                    const SizedBox(height: 16),
                    Text('Receipt', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    if (txData['receiptUrl'] != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          txData['receiptUrl'],
                          width: double.infinity,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) => Container(
                            padding: const EdgeInsets.all(48),
                            color: Colors.grey.shade100,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.receipt_long, size: 64, color: Colors.grey),
                                const SizedBox(height: 16),
                                Text(
                                  'Mock Receipt Image',
                                  style: GoogleFonts.inter(color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      const Text('No receipt attached.'),
                    
                    if (txData['remarks'] != null) ...[
                      const SizedBox(height: 16),
                      Text('Remarks:', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.red)),
                      Text('${txData['remarks']}'),
                    ],

                    const SizedBox(height: 24),
                    if (isPending)
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _showRejectDialog(context, txId, userId),
                              style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                              child: const Text('Reject'),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton(
                                onPressed: () async {
                                  await firebaseService.updateTransactionStatus(txId, 'Approved');
                                  
                                  // Approve the user's package
                                  final pendingInvoice = userData['pendingInvoice'] as Map<String, dynamic>?;
                                  final activePackage = userData['activePackage'] as Map<String, dynamic>?;
                                  
                                  if (pendingInvoice != null) {
                                    await firebaseService.approvePackage(
                                      userId, 
                                      pendingInvoice, 
                                      pendingInvoice['durationDays'] ?? 30
                                    );
                                  } else if (activePackage != null) {
                                    await firebaseService.approvePackage(
                                      userId, 
                                      activePackage, 
                                      activePackage['durationDays'] ?? 30
                                    );
                                  } else {
                                    // Fallback if both are missing for some reason
                                    await firebaseService.approvePackage(
                                      userId, 
                                      {
                                        'name': txData['packageName'] ?? 'Unknown',
                                        'price': txData['amount'] ?? 0.0,
                                        'speed': '100 Mbps',
                                        'durationDays': 30,
                                      },
                                      30
                                    );
                                  }

                                  if (context.mounted) {
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transaction & Package Approved')));
                                  }
                                },
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                              child: const Text('Approve'),
                            ),
                          ),
                        ],
                      )
                    else 
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Close'),
                        ),
                      )
                  ],
                ),
              );
            },
          ),
        );
      }
    );
  }

  void _showRejectDialog(BuildContext parentContext, String txId, String userId) {
    final remarksController = TextEditingController();
    showDialog(
      context: parentContext,
      builder: (context) {
        return AlertDialog(
          title: Text('Reject Transaction', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.red)),
          content: TextField(
            controller: remarksController,
            decoration: const InputDecoration(
              labelText: 'Rejection Remarks',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final remarks = remarksController.text.trim();
                if (remarks.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter remarks')));
                  return;
                }
                Navigator.pop(context); // close reject dialog
                Navigator.pop(parentContext); // close details dialog
                await FirebaseService().updateTransactionStatus(txId, 'Rejected', remarks: remarks);
                await FirebaseService().rejectUserInvoice(userId, remarks);
                if (parentContext.mounted) {
                  ScaffoldMessenger.of(parentContext).showSnackBar(const SnackBar(content: Text('Transaction Rejected')));
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              child: const Text('Reject'),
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
        title: Text('Transactions', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
        backgroundColor: const Color(0xFF004AC6),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: firebaseService.getAllTransactionsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No transactions found.'));
          }

          final transactions = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: transactions.length,
            itemBuilder: (context, index) {
              final tx = transactions[index].data() as Map<String, dynamic>;
              final txId = transactions[index].id;
              final date = (tx['date'] as Timestamp?)?.toDate() ?? DateTime.now();
              
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: CustomCard(
                  padding: const EdgeInsets.all(16),
                  onTap: () => _showTransactionDetails(context, txId, tx),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: const Color(0xFFDCE9FF), borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.receipt_long, color: Color(0xFF2563EB)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tx['packageName'] ?? 'Unknown', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text('${date.day}/${date.month}/${date.year}', style: GoogleFonts.inter(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Rs. ${tx['amount']}', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: const Color(0xFF004AC6))),
                          Text(
                            tx['status'] ?? 'Pending', 
                            style: GoogleFonts.inter(
                              fontSize: 12, 
                              color: tx['status'] == 'Approved' ? Colors.green : (tx['status'] == 'Rejected' ? Colors.red : Colors.orange)
                            )
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
