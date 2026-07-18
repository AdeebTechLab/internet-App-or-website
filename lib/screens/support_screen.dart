import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/custom_card.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firebase_service.dart';
import '../widgets/custom_text_field.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final FirebaseService _firebaseService = FirebaseService();


  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FF),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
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
                _buildHeader(context),
                const SizedBox(height: 24),
                _buildSearchBar(),
                const SizedBox(height: 32),
                _buildCategoriesGrid(context),
                const SizedBox(height: 32),
                _buildQuickContact(context),
                const SizedBox(height: 32),
                _buildPastTickets(context),
                const SizedBox(height: 32),
                _buildFAQ(context),
              ],
            ),
          ),
          
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _buildTopAppBar(context, user?.photoURL),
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
                  if (photoUrl != null && photoUrl.isNotEmpty)
                    CircleAvatar(
                      radius: 16,
                      backgroundImage: NetworkImage(photoUrl),
                    )
                  else
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB).withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.person, color: Color(0xFF004AC6), size: 18),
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
          'How can we help?',
          style: GoogleFonts.poppins(
            fontSize: 28,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0B1C30),
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Find answers, manage your account, or contact our support team.',
          style: GoogleFonts.inter(
            fontSize: 16,
            color: const Color(0xFF434655),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Search for help...',
          hintStyle: GoogleFonts.inter(color: const Color(0xFFC3C6D7)),
          prefixIcon: const Icon(Icons.search, color: Color(0xFF737686)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }

  Widget _buildCategoriesGrid(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final int crossAxisCount = screenWidth > 600 ? 4 : 2;
    final double aspectRatio = screenWidth > 600 ? 1.2 : 1.0;

    return GridView.count(
      crossAxisCount: crossAxisCount,
      childAspectRatio: aspectRatio,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _buildCategoryCard(Icons.router, 'Network Issues', () => _showCreateTicketDialog(context, initialCategory: 'Network Issues')),
        _buildCategoryCard(Icons.receipt_long, 'Billing & Payments', () => _showCreateTicketDialog(context, initialCategory: 'Billing & Payments')),
        _buildCategoryCard(Icons.manage_accounts, 'Account Settings', () => _showCreateTicketDialog(context, initialCategory: 'Account Settings')),
        _buildCategoryCard(Icons.cell_tower, 'New Connection', () => _showCreateTicketDialog(context, initialCategory: 'New Connection')),
      ],
    );
  }

  Widget _buildCategoryCard(IconData icon, String title, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: CustomCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: const Color(0xFF2563EB)),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF0B1C30),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickContact(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Contact',
          style: GoogleFonts.poppins(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0B1C30),
          ),
        ),
        const SizedBox(height: 16),
        _buildContactCard(
          Icons.call,
          'Call Support',
          '24/7',
          'Speak directly with a customer service agent.',
          '03184960461',
          true,
        ),
        const SizedBox(height: 16),
        _buildContactCard(
          Icons.confirmation_number,
          'Submit Ticket',
          '',
          'For non-urgent inquiries and detailed requests.',
          'Create Ticket',
          false,
        ),
      ],
    );
  }

  Widget _buildContactCard(IconData icon, String title, String badge, String desc, String btnText, bool isPrimary) {
    return CustomCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, color: const Color(0xFF2563EB)),
                  const SizedBox(width: 12),
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF0B1C30),
                    ),
                  ),
                ],
              ),
              if (badge.isNotEmpty)
                Text(
                  badge,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: const Color(0xFF737686),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            desc,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: const Color(0xFF434655),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () async {
                if (btnText == 'Create Ticket') {
                  _showCreateTicketDialog(context);
                } else if (btnText == '03184960461') {
                  final Uri url = Uri.parse('tel:03184960461');
                  if (await canLaunchUrl(url)) {
                    await launchUrl(url);
                  } else {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Could not launch phone dialer')),
                      );
                    }
                  }
                }
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: isPrimary ? const Color(0xFF2563EB) : const Color(0xFF0B1C30),
                side: BorderSide(
                  color: isPrimary ? const Color(0xFF2563EB).withOpacity(0.3) : const Color(0xFFC3C6D7),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: Text(
                btnText,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFAQ(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Frequently Asked Questions',
          style: GoogleFonts.poppins(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0B1C30),
          ),
        ),
        const SizedBox(height: 16),
        CustomCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _buildFaqItem('How to reset my router?', 'To reset your router, locate the small reset button on the back of the device. Use a paperclip to press and hold the button for 10 seconds until the lights flash. Wait 2 minutes for it to fully restart.'),
              Divider(color: const Color(0xFFC3C6D7).withOpacity(0.3), height: 1),
              _buildFaqItem('What is my billing cycle?', 'Your billing cycle begins on the 1st of every month. Invoices are generated on the 3rd, and automatic payments (if enrolled) are processed on the 7th. You can view your detailed billing history in the Account Settings tab.'),
              Divider(color: const Color(0xFFC3C6D7).withOpacity(0.3), height: 1),
              _buildFaqItem('Why is my internet slow?', 'Slow speeds can be caused by Wi-Fi interference, multiple connected devices, or temporary network congestion. Try restarting your router first. If the issue persists, run a speed test from the Dashboard.'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFaqItem(String question, String answer) {
    return Theme(
      data: ThemeData(dividerColor: Colors.transparent),
      child: ExpansionTile(
        title: Text(
          question,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0B1C30),
          ),
        ),
        iconColor: const Color(0xFF737686),
        collapsedIconColor: const Color(0xFF737686),
        childrenPadding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
        children: [
          Text(
            answer,
            style: GoogleFonts.inter(
              fontSize: 16,
              color: const Color(0xFF434655),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPastTickets(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your Support Tickets',
          style: GoogleFonts.poppins(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0B1C30),
          ),
        ),
        const SizedBox(height: 16),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firebaseService.getSupportTicketsStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Color(0xFF004AC6)));
            }
            if (snapshot.hasError) {
              return Text("Error: ${snapshot.error}");
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Text(
                'No tickets found.',
                style: GoogleFonts.inter(color: const Color(0xFF434655)),
              );
            }

            final docs = snapshot.data!.docs.toList();
            docs.sort((a, b) {
              final aTime = (a.data()['createdAt'] as Timestamp?)?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0);
              final bTime = (b.data()['createdAt'] as Timestamp?)?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0);
              return bTime.compareTo(aTime); // descending
            });

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: docs.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final ticket = docs[index].data();
                final subject = ticket['subject'] ?? 'No Subject';
                final status = ticket['status'] ?? 'Open';
                return CustomCard(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(subject, style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: status == 'Open' ? Colors.orange.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          status,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: status == 'Open' ? Colors.orange : Colors.green,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  void _showCreateTicketDialog(BuildContext context, {String? initialCategory}) {
    final TextEditingController subjectController = TextEditingController();
    final TextEditingController descController = TextEditingController();
    String selectedCategory = initialCategory ?? 'Network Issues';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text('Create Support Ticket', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      items: ['Network Issues', 'Billing & Payments', 'Account Settings', 'New Connection', 'Other']
                          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                      onChanged: (val) {
                        setStateDialog(() {
                          selectedCategory = val!;
                        });
                      },
                      decoration: const InputDecoration(labelText: 'Category'),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: 'Subject',
                      controller: subjectController,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: 'Description',
                      controller: descController,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (subjectController.text.isNotEmpty && descController.text.isNotEmpty) {
                      final scaffoldMessenger = ScaffoldMessenger.of(context);
                      final auth = Provider.of<AuthProvider>(context, listen: false);
                      final user = auth.currentUser;
                      if (user == null) return;
                      
                      Navigator.pop(context); // Close dialog early
                      try {
                        // Fetch real user data from Firestore
                        final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
                        final userData = userDoc.data() as Map<String, dynamic>? ?? {};
                        final userName = userData['fullName'] ?? user.displayName ?? 'Valued Customer';
                        final customerId = userData['customerId'] ?? 'N/A';
                        final userEmail = user.email ?? 'No Email';

                        await _firebaseService.createSupportTicket(
                          subject: subjectController.text,
                          description: descController.text,
                          category: selectedCategory,
                          userName: userName,
                          customerId: customerId,
                        );

                        // Send WhatsApp message
                        String message = '''*New Support Ticket* 🎫
-------------------------------
*Customer Name:* $userName
*Customer ID:* $customerId
*Email:* $userEmail
*Category:* $selectedCategory
*Subject:* ${subjectController.text}

*Description:*
${descController.text}
-------------------------------
_Sent via DSL Network App_''';
                        
                        final Uri whatsappUri = Uri.parse('https://wa.me/923184960461?text=${Uri.encodeComponent(message)}');
                        if (await canLaunchUrl(whatsappUri)) {
                          await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
                        } else {
                          // Fallback to whatsapp scheme
                          final Uri whatsappScheme = Uri.parse('whatsapp://send?phone=923184960461&text=${Uri.encodeComponent(message)}');
                          if (await canLaunchUrl(whatsappScheme)) {
                            await launchUrl(whatsappScheme);
                          }
                        }

                        scaffoldMessenger.showSnackBar(
                          const SnackBar(content: Text('Ticket created successfully!'), backgroundColor: Colors.green),
                        );
                      } catch (e) {
                        scaffoldMessenger.showSnackBar(
                          SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF004AC6)),
                  child: const Text('Submit', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
