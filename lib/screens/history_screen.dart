import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../widgets/custom_card.dart';
import '../providers/data_provider.dart';

import '../providers/auth_provider.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.currentUser;
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FF),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Background content
          SingleChildScrollView(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 80,
              bottom: 120, // Space for bottom nav
              left: 24,
              right: 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context).animate().fadeIn(duration: 500.ms).slideY(begin: -0.2),
                const SizedBox(height: 24),
                _buildTabs().animate().fadeIn(delay: 200.ms),
                const SizedBox(height: 32),
                if (_selectedIndex == 0)
                  _buildPaymentsList(context)
                else if (_selectedIndex == 1)
                  _buildPackagesList(context)
                else
                  _buildEmptyState('No usage data available.'),
              ],
            ),
          ),
          
          // Top App Bar (Glassmorphism)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _buildTopAppBar(context, user?.photoURL).animate().fadeIn(),
          ),
        ],
      ),
    );
  }

  Widget _buildTopAppBar(BuildContext context, String? photoUrl) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 16,
            bottom: 16,
            left: 24,
            right: 24,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F9FF).withOpacity(0.8),
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withOpacity(0.1),
                width: 1,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: const Color(0xFF2563EB).withOpacity(0.2),
                    backgroundImage: photoUrl != null && photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                    child: (photoUrl == null || photoUrl.isEmpty) 
                        ? const Icon(Icons.person, color: Color(0xFF004AC6), size: 18) 
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'DSL Network',
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF004AC6),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'History',
          style: GoogleFonts.poppins(
            fontSize: 28,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0B1C30),
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'View your past transactions and usage details.',
          style: GoogleFonts.inter(
            fontSize: 16,
            color: const Color(0xFF434655),
          ),
        ),
      ],
    );
  }

  Widget _buildTabs() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFFC3C6D7), width: 1),
        ),
      ),
      child: Row(
        children: [
          _buildTabItem(0, 'Payments'),
          const SizedBox(width: 24),
          _buildTabItem(1, 'Packages'),
          const SizedBox(width: 24),
          _buildTabItem(2, 'Usage'),
        ],
      ),
    );
  }

  Widget _buildTabItem(int index, String title) {
    final isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedIndex = index;
        });
      },
      child: Container(
        padding: const EdgeInsets.only(bottom: 8, left: 4, right: 4),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? const Color(0xFF004AC6) : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: isSelected ? const Color(0xFF004AC6) : const Color(0xFF434655),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Text(
        message,
        style: GoogleFonts.inter(color: const Color(0xFF737686)),
      ),
    ).animate().fadeIn(duration: 500.ms);
  }

  Widget _buildPaymentsList(BuildContext context) {
    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: dataProvider.transactionsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF004AC6)));
        }
        
        if (snapshot.hasError) {
          return Center(
            child: Text(
              "Error fetching history.",
              style: GoogleFonts.inter(color: Colors.red),
            ),
          );
        }

        final docs = snapshot.data?.docs.toList() ?? [];
        docs.sort((a, b) {
          final tA = a.data()['date'] as Timestamp?;
          final tB = b.data()['date'] as Timestamp?;
          if (tA == null && tB == null) return 0;
          if (tA == null) return 1;
          if (tB == null) return -1;
          return tB.compareTo(tA);
        });

        if (docs.isEmpty) {
          return Center(
            child: Text(
              "No payment history found.",
              style: GoogleFonts.inter(color: const Color(0xFF737686)),
            ),
          ).animate().fadeIn(duration: 500.ms);
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: docs.length,
          separatorBuilder: (context, index) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final data = docs[index].data();
            final Timestamp? timestamp = data['date'];
            final String dateStr = timestamp != null ? DateFormat('MMM dd, yyyy').format(timestamp.toDate()) : 'Unknown date';
            final amount = data['amount']?.toString() ?? '0.00';
            
            return _buildPaymentItem(
              data['packageName'] ?? 'Unknown Package',
              dateStr,
              amount,
              data['status'] ?? 'Unknown',
            ).animate().fadeIn(delay: Duration(milliseconds: 100 * index)).slideX(begin: 0.1);
          },
        );
      }
    );
  }

  Widget _buildPackagesList(BuildContext context) {
    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: dataProvider.transactionsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF004AC6)));
        }
        
        if (snapshot.hasError) {
          return Center(
            child: Text(
              "Error fetching history.",
              style: GoogleFonts.inter(color: Colors.red),
            ),
          );
        }

        final allDocs = snapshot.data?.docs.toList() ?? [];
        final docs = allDocs.where((doc) => doc.data()['status'] == 'Approved').toList();
        
        docs.sort((a, b) {
          final tA = a.data()['date'] as Timestamp?;
          final tB = b.data()['date'] as Timestamp?;
          if (tA == null && tB == null) return 0;
          if (tA == null) return 1;
          if (tB == null) return -1;
          return tB.compareTo(tA);
        });

        if (docs.isEmpty) {
          return Center(
            child: Text(
              "No package history found.",
              style: GoogleFonts.inter(color: const Color(0xFF737686)),
            ),
          ).animate().fadeIn(duration: 500.ms);
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: docs.length,
          separatorBuilder: (context, index) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final data = docs[index].data();
            final Timestamp? timestamp = data['date'];
            final String dateStr = timestamp != null ? DateFormat('MMM dd, yyyy').format(timestamp.toDate()) : 'Unknown date';
            // Approximate expiry date as +30 days from activation
            final String expiryDateStr = timestamp != null 
              ? DateFormat('MMM dd, yyyy').format(timestamp.toDate().add(const Duration(days: 30))) 
              : 'Unknown date';
            
            return _buildPackageHistoryItem(
              data['packageName'] ?? 'Unknown Package',
              dateStr,
              expiryDateStr,
            ).animate().fadeIn(delay: Duration(milliseconds: 100 * index)).slideX(begin: 0.1);
          },
        );
      }
    );
  }

  Widget _buildPackageHistoryItem(String title, String activationDate, String expiryDate) {
    return CustomCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF004AC6),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Activated',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.green,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Activated On', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF737686))),
                    const SizedBox(height: 4),
                    Text(activationDate, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: const Color(0xFF0B1C30))),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Expires On', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF737686))),
                    const SizedBox(height: 4),
                    Text(expiryDate, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: const Color(0xFF0B1C30))),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentItem(String title, String date, String amount, String status) {
    return CustomCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 18, // Restored original size since it has full width
              fontWeight: FontWeight.w600,
              color: const Color(0xFF0B1C30),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF4FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.receipt_long, color: Color(0xFF004AC6)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        date,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: const Color(0xFF434655),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Rs. $amount',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF0B1C30),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      status,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF004AC6),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
