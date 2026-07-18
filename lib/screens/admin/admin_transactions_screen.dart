import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/firebase_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/custom_card.dart';

class AdminTransactionsScreen extends StatefulWidget {
  const AdminTransactionsScreen({super.key});

  @override
  State<AdminTransactionsScreen> createState() => _AdminTransactionsScreenState();
}

class _AdminTransactionsScreenState extends State<AdminTransactionsScreen> {
  String _searchQuery = '';
  String _selectedFilter = 'All';
  final Set<String> _selectedTxIds = {};
  bool _isSelectionMode = false;
  final TextEditingController _searchController = TextEditingController();

  void _toggleSelection(String txId) {
    setState(() {
      if (_selectedTxIds.contains(txId)) {
        _selectedTxIds.remove(txId);
        if (_selectedTxIds.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedTxIds.add(txId);
        _isSelectionMode = true;
      }
    });
  }

  void _selectAll(List<QueryDocumentSnapshot> docs) {
    setState(() {
      if (_selectedTxIds.length == docs.length) {
        _selectedTxIds.clear();
        _isSelectionMode = false;
      } else {
        _selectedTxIds.addAll(docs.map((d) => d.id));
        _isSelectionMode = true;
      }
    });
  }

  Future<void> _deleteSelectedTransactions() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Transactions', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.red)),
        content: Text('Are you sure you want to delete ${_selectedTxIds.length} transactions? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final idsToDelete = _selectedTxIds.toList();
      setState(() {
        _selectedTxIds.clear();
        _isSelectionMode = false;
      });
      await FirebaseService().deleteTransactions(idsToDelete);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transactions deleted successfully.')));
      }
    }
  }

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
        title: _isSelectionMode
            ? Text('${_selectedTxIds.length} Selected', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600))
            : Text('Transactions', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
        backgroundColor: _isSelectionMode ? Colors.blueGrey : const Color(0xFF004AC6),
        iconTheme: const IconThemeData(color: Colors.white),
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    _isSelectionMode = false;
                    _selectedTxIds.clear();
                  });
                },
              )
            : null,
        actions: _isSelectionMode
            ? [
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: _selectedTxIds.isEmpty ? null : _deleteSelectedTransactions,
                ),
              ]
            : null,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search by package or amount...',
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
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: ['All', 'Pending', 'Approved', 'Rejected'].map((filter) {
                final isSelected = _selectedFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter, style: TextStyle(color: isSelected ? Colors.white : Colors.black87)),
                    selected: isSelected,
                    selectedColor: const Color(0xFF004AC6),
                    onSelected: (selected) {
                      if (selected) setState(() => _selectedFilter = filter);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: firebaseService.getAllTransactionsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No transactions found.'));
                }

                var transactions = snapshot.data!.docs;

                // Apply Filters
                if (_selectedFilter != 'All') {
                  transactions = transactions.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final status = (data['status'] ?? 'Pending').toString();
                    if (_selectedFilter == 'Pending') {
                      return status.toLowerCase().contains('pending');
                    }
                    return status == _selectedFilter;
                  }).toList();
                }

                // Apply Search
                if (_searchQuery.isNotEmpty) {
                  transactions = transactions.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final package = (data['packageName'] ?? '').toString().toLowerCase();
                    final amount = (data['amount'] ?? '').toString().toLowerCase();
                    return package.contains(_searchQuery) || amount.contains(_searchQuery);
                  }).toList();
                }

                if (transactions.isEmpty) {
                  return const Center(child: Text('No matching transactions found.'));
                }

                return Column(
                  children: [
                    if (_isSelectionMode)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Row(
                          children: [
                            Checkbox(
                              value: _selectedTxIds.length == transactions.length,
                              onChanged: (_) => _selectAll(transactions),
                            ),
                            Text('Select All', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: transactions.length,
                        itemBuilder: (context, index) {
                          final txDoc = transactions[index];
                          final tx = txDoc.data() as Map<String, dynamic>;
                          final txId = txDoc.id;
                          final date = (tx['date'] as Timestamp?)?.toDate() ?? DateTime.now();
                          final isSelected = _selectedTxIds.contains(txId);

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: GestureDetector(
                              onLongPress: () {
                                if (!_isSelectionMode) {
                                  _toggleSelection(txId);
                                }
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  border: isSelected ? Border.all(color: const Color(0xFF004AC6), width: 2) : null,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: CustomCard(
                                  padding: const EdgeInsets.all(16),
                                  onTap: () {
                                    if (_isSelectionMode) {
                                      _toggleSelection(txId);
                                    } else {
                                      _showTransactionDetails(context, txId, tx);
                                    }
                                  },
                                  child: Row(
                                    children: [
                                      if (_isSelectionMode)
                                        Checkbox(
                                          value: isSelected,
                                          onChanged: (_) => _toggleSelection(txId),
                                        ),
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(color: const Color(0xFFDCE9FF), borderRadius: BorderRadius.circular(12)),
                                        child: const Icon(Icons.receipt_long, color: Color(0xFF2563EB)),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        flex: 3,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(tx['packageName'] ?? 'Unknown', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                                            const SizedBox(height: 4),
                                            Text('${date.day}/${date.month}/${date.year}', style: GoogleFonts.inter(fontSize: 12, color: Colors.grey)),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        flex: 2,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text('Rs. ${tx['amount']}', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: const Color(0xFF004AC6))),
                                            Text(
                                              tx['status'] ?? 'Pending',
                                              textAlign: TextAlign.right,
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                color: tx['status'] == 'Approved' ? Colors.green : (tx['status'] == 'Rejected' ? Colors.red : Colors.orange)
                                              )
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
