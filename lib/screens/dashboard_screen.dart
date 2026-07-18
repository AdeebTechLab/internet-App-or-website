import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/custom_card.dart';
import '../widgets/custom_button.dart';
import '../providers/auth_provider.dart';
import '../providers/data_provider.dart';
import '../services/firebase_service.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/notification_bell.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: Text("Please login")));
    }

    final dataProvider = Provider.of<DataProvider>(context, listen: false);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FF),
      extendBodyBehindAppBar: true,
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: dataProvider.userProfileStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF004AC6)));
          }

          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          final userData = snapshot.data?.data();
          if (userData == null) {
            return const Center(child: Text("User data not found"));
          }

          // Check for expiry and generate local in-app notification if needed
          Future.microtask(() => FirebaseService().checkAndSendExpiryNotification(userData));

          final fullName = userData['fullName'] ?? 'User';
          final activePackage = userData['activePackage'];
          final activePackageStatus = userData['activePackageStatus'];
          final pendingInvoice = userData['pendingInvoice'];
          final Timestamp? deadlineTimestamp = userData['packageDeadline'];
          
          bool isExpired = true;
          DateTime? deadline;
          if (deadlineTimestamp != null) {
            deadline = deadlineTimestamp.toDate();
            isExpired = deadline.isBefore(DateTime.now());
          }

          return Stack(
            children: [
              SingleChildScrollView(
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 80,
                  bottom: 120,
                  left: 24,
                  right: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildGreeting(context, fullName)
                        .animate().fadeIn(duration: 500.ms).slideY(begin: -0.2, end: 0),
                    const SizedBox(height: 32),
                    if (pendingInvoice != null && activePackageStatus != 'waiting_for_approval')
                      Padding(
                        padding: const EdgeInsets.only(bottom: 24.0),
                        child: _buildPendingInvoiceBanner(context, pendingInvoice).animate().fadeIn(delay: 100.ms).slideY(begin: -0.1),
                      ),
                    if (activePackageStatus == 'waiting_for_approval')
                      _buildWaitingForApprovalCard(context, userData['lastReceiptUrl'] as String?).animate().fadeIn(delay: 200.ms).scale()
                    else if (activePackageStatus == 'rejected')
                      _buildRejectedInvoiceCard(context, activePackage, userData['rejectionRemarks'] ?? 'No remarks provided').animate().fadeIn(delay: 200.ms).scale()
                    else if ((isExpired || activePackage == null) && pendingInvoice != null)
                      _buildPendingPaymentCard(context, pendingInvoice).animate().fadeIn(delay: 200.ms).scale()
                    else if (isExpired || activePackage == null) 
                      _buildExpiredPackageCard(context).animate().fadeIn(delay: 200.ms).scale()
                    else 
                      _buildActivePackageDashboard(context, activePackage, deadline!),
                    const SizedBox(height: 24),
                    _buildQuickActions(context)
                        .animate().fadeIn(delay: 400.ms).slideY(begin: 0.2),
                    const SizedBox(height: 24),
                    _buildDailyUpdatesBanner(context)
                        .animate()
                        .fadeIn(delay: 500.ms)
                        .slideY(begin: 0.2),
                  ],
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _buildTopAppBar(context, user?.photoURL).animate().fadeIn(duration: 400.ms),
              ),
            ],
          );
        },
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
                    radius: 20,
                    backgroundColor: Colors.grey.shade300,
                    backgroundImage: photoUrl != null && photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                    child: (photoUrl == null || photoUrl.isEmpty) ? const Icon(Icons.person, color: Colors.grey) : null,
                  ),
                  const SizedBox(width: 16),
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
              NotificationBell(target: Provider.of<AuthProvider>(context, listen: false).currentUser!.uid),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGreeting(BuildContext context, String fullName) {
    final firstName = fullName.split(' ').first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hello, $firstName',
          style: GoogleFonts.poppins(
            fontSize: 28,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0B1C30),
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Here is your account overview.',
          style: GoogleFonts.inter(
            fontSize: 16,
            color: const Color(0xFF434655),
          ),
        ),
      ],
    );
  }

  Widget _buildExpiredPackageCard(BuildContext context) {
    return CustomCard(
      padding: const EdgeInsets.all(24),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
          const Icon(Icons.warning_amber_rounded, size: 64, color: Colors.orange)
              .animate(onPlay: (controller) => controller.repeat(reverse: true))
              .scaleXY(begin: 1.0, end: 1.1, duration: 1000.ms),
          const SizedBox(height: 16),
          Text(
            'No Active Connection',
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0B1C30),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your internet package has expired or you haven\'t subscribed to one yet. Reactivate to get back online.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: const Color(0xFF434655),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: CustomButton(
              text: 'Reactivate Package',
              onPressed: () {
                context.push('/packages');
              },
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildActivePackageDashboard(BuildContext context, Map<String, dynamic> activePackage, DateTime deadline) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildConnectionStatusCard(context, activePackage['speed'] ?? '100 Mbps')
            .animate().fadeIn(delay: 200.ms).slideX(begin: -0.2),
        const SizedBox(height: 16),
        _buildCurrentPackageCard(context, activePackage, deadline)
            .animate().fadeIn(delay: 300.ms).slideX(begin: 0.2),
      ],
    );
  }

  Widget _buildConnectionStatusCard(BuildContext context, String speed) {
    return CustomCard(
      padding: const EdgeInsets.all(24),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -20,
            top: -20,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: const Color(0xFF004AC6).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
            ).wrapWithBlur(),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: const Color(0xFF40C2FD),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF40C2FD).withOpacity(0.5),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                  )
                  .animate(onPlay: (controller) => controller.repeat(reverse: true))
                  .fade(begin: 0.5, end: 1),
                  const SizedBox(width: 12),
                  Text(
                    'Active Connection',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF0B1C30),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Fiber Connection',
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF004AC6),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    speed.split(' ')[0], // just the number
                    style: GoogleFonts.poppins(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0B1C30),
                      letterSpacing: -0.02,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Mbps',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF434655),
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

  Widget _buildCurrentPackageCard(BuildContext context, Map<String, dynamic> activePackage, DateTime deadline) {
    final formattedDeadline = DateFormat('MMM dd, yyyy').format(deadline);
    final daysRemaining = deadline.difference(DateTime.now()).inDays;
    
    return CustomCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CURRENT PLAN',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF434655),
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    activePackage['name'] ?? 'Custom Plan',
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF0B1C30),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF22C55E).withOpacity(0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF22C55E),
                        shape: BoxShape.circle,
                      ),
                    ).animate(onPlay: (controller) => controller.repeat(reverse: true)).fade(begin: 0.3, end: 1),
                    const SizedBox(width: 6),
                    Text(
                      'Active',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF16A34A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly Bill',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          'Rs. ${activePackage['price']}',
                          style: GoogleFonts.poppins(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          '/mo',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Container(width: 1, height: 40, color: const Color(0xFFE2E8F0)),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Valid Till',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formattedDeadline,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: daysRemaining <= 3 ? const Color(0xFFDC2626) : const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return CustomCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick Actions',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF0B1C30),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildActionItem(context, Icons.autorenew, 'Renew', () => context.push('/packages'))),
              Expanded(child: _buildActionItem(context, Icons.inventory_2_outlined, 'Packages', () => context.push('/packages'))),
              Expanded(child: _buildActionItem(context, Icons.history_outlined, 'History', () => context.push('/history'))),
              Expanded(child: _buildActionItem(context, Icons.support_agent_outlined, 'Support', () => context.push('/support'))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionItem(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    final isDesktop = MediaQuery.of(context).size.width > 600;
    final double size = isDesktop ? 64 : 48;
    final double iconSize = isDesktop ? 28 : 24;
    final double fontSize = isDesktop ? 14 : 12;

    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: const Color(0xFFE5EEFF),
              borderRadius: BorderRadius.circular(isDesktop ? 16 : 12),
            ),
            child: Icon(icon, color: const Color(0xFF004AC6), size: iconSize),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF434655),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyUpdatesBanner(BuildContext context) {
    return CustomCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF25D366).withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.mark_chat_unread_outlined, color: Color(0xFF25D366), size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily Updates',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0B1C30),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Join our WhatsApp channel to stay updated!',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: const Color(0xFF434655),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton(
            onPressed: () async {
              // Replace with your actual WhatsApp channel link
              final url = Uri.parse('https://whatsapp.com/channel/0029VbDTfCN2975Gm5mJ9A1H');
              if (await canLaunchUrl(url)) {
                await launchUrl(url, mode: LaunchMode.externalApplication);
              } else {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Could not launch WhatsApp')),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            child: Text(
              'Join',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildPendingInvoiceBanner(BuildContext context, dynamic invoice) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3CD),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFE69C)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Color(0xFF997404), size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pending Amount: Rs. ${invoice['price']}',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF664D03),
                  ),
                ),
                Text(
                  'Pay now to reactivate ${invoice['name']}.',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: const Color(0xFF664D03),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () {
              context.push('/challan', extra: invoice);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFC107),
              foregroundColor: Colors.black87,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Pay Now',
              style: GoogleFonts.inter(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWaitingForApprovalCard(BuildContext context, String? receiptUrl) {
    return CustomCard(
      padding: const EdgeInsets.all(24),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
          const Icon(Icons.hourglass_top_rounded, size: 64, color: Color(0xFF004AC6))
              .animate(onPlay: (controller) => controller.repeat(reverse: true))
              .scaleXY(begin: 1.0, end: 1.1, duration: 1000.ms),
          const SizedBox(height: 16),
          Text(
            'Waiting for Approval',
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0B1C30),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your payment receipt has been submitted and is currently under review by our team. Your package will be activated shortly.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: const Color(0xFF434655),
            ),
          ),
          if (receiptUrl != null && receiptUrl.isNotEmpty) ...[
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () => _showReceiptDialog(context, receiptUrl),
              icon: const Icon(Icons.receipt_long, color: Color(0xFF004AC6)),
              label: Text(
                'View Receipt',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF004AC6),
                ),
              ),
            ),
          ],
        ],
      ),
      ),
    );
  }

  void _showReceiptDialog(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.9,
            maxHeight: MediaQuery.of(context).size.height * 0.8,
            minWidth: 300,
            minHeight: 300,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(color: Colors.white),
              InteractiveViewer(
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const Center(child: CircularProgressIndicator());
                  },
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.broken_image, size: 64, color: Colors.grey),
                        SizedBox(height: 8),
                        Text('Failed to load image', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white70,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Colors.black),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRejectedInvoiceCard(BuildContext context, Map<String, dynamic>? package, String remarks) {
    return CustomCard(
      padding: const EdgeInsets.all(24),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
          const Icon(Icons.cancel_outlined, size: 64, color: Colors.red)
              .animate(onPlay: (controller) => controller.repeat(reverse: true))
              .scaleXY(begin: 1.0, end: 1.1, duration: 1000.ms),
          const SizedBox(height: 16),
          Text(
            'Payment Rejected',
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0B1C30),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your previous payment receipt was rejected. Reason: $remarks',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: const Color(0xFF434655),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: CustomButton(
              text: 'Upload Receipt Again',
              onPressed: () {
                context.push('/upload_receipt', extra: package);
              },
            ),
          ),
        ],
      ),
      ),
    );
  }
  Widget _buildPendingPaymentCard(BuildContext context, dynamic invoice) {
    return CustomCard(
      padding: const EdgeInsets.all(24),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
          const Icon(Icons.payment_rounded, size: 64, color: Colors.orange)
              .animate(onPlay: (controller) => controller.repeat(reverse: true))
              .scaleXY(begin: 1.0, end: 1.1, duration: 1000.ms),
          const SizedBox(height: 16),
          Text(
            'Pending Payment',
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0B1C30),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You have generated an invoice for ${invoice['name']}. Please complete the payment to reactivate your internet.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: const Color(0xFF434655),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Amount to Pay: Rs. ${invoice['price']}',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF004AC6),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: CustomButton(
                  text: 'Cancel',
                  isPrimary: false,
                  onPressed: () async {
                    // Optional: Provide a way to cancel the pending invoice and select a new package
                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(Provider.of<AuthProvider>(context, listen: false).currentUser!.uid)
                        .update({'pendingInvoice': FieldValue.delete()});
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: CustomButton(
                  text: 'Pay Now',
                  onPressed: () {
                    context.push('/challan', extra: invoice);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
      ),
    );
  }
}

extension BlurExtension on Widget {
  Widget wrapWithBlur() {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: this,
      ),
    );
  }
}
