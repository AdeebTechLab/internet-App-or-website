 import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_card.dart';
import '../services/firebase_service.dart';

class PackagesScreen extends StatefulWidget {
  const PackagesScreen({super.key});

  @override
  State<PackagesScreen> createState() => _PackagesScreenState();
}

class _PackagesScreenState extends State<PackagesScreen> {
  int _loadingIndex = -1;
  final FirebaseService _firebaseService = FirebaseService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF0B1C30)),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Select a Package',
          style: GoogleFonts.poppins(
            color: const Color(0xFF0B1C30),
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('packages').orderBy('price').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Color(0xFF004AC6)));
            }

            final docs = snapshot.data?.docs ?? [];
            List<Map<String, dynamic>> packages = [];

            if (docs.isEmpty) {
              packages = [
                {'name': 'Starter Plan', 'speed': '9 Mbps', 'price': 1500.00, 'durationDays': 30},
                {'name': 'Basic Plan', 'speed': '12 Mbps', 'price': 2000.00, 'durationDays': 30},
                {'name': 'Standard Plan', 'speed': '18 Mbps', 'price': 3000.00, 'durationDays': 30},
                {'name': 'Advance Plan', 'speed': '24 Mbps', 'price': 3500.00, 'durationDays': 30},
                {'name': 'Pro Plan', 'speed': '30 Mbps', 'price': 4000.00, 'durationDays': 30},
                {'name': 'Ultra Plan', 'speed': '50 Mbps', 'price': 7000.00, 'durationDays': 30},
              ];
            } else {
              packages = docs.map((doc) => doc.data() as Map<String, dynamic>).toList();
            }

            return ListView.separated(
              padding: const EdgeInsets.all(24),
              itemCount: packages.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final package = packages[index];
                return _buildPackageCard(context, package, index);
              },
            );
          }
        ),
      ),
    );
  }

  Widget _buildPackageCard(BuildContext context, Map<String, dynamic> package, int index) {
    final String name = package['name'] ?? 'Custom Package';
    final String speed = package['speed'] ?? '10 Mbps';
    final dynamic p = package['price'];
    final double price = p is String ? (double.tryParse(p) ?? 0.0) : (p is num ? p.toDouble() : 0.0);
    final int duration = package['durationDays'] ?? 30;

    return CustomCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE5EEFF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  name,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF004AC6),
                  ),
                ),
              ),
              const Icon(Icons.speed, color: Color(0xFF40C2FD)),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                 speed.split(' ')[0], 
                style: GoogleFonts.poppins(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0B1C30),
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                speed.contains(' ') ? speed.split(' ')[1] : 'Mbps',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF434655),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                'Rs. $price',
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF004AC6),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                ' / $duration days',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF737686),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: CustomButton(
              text: 'Select Package',
              onPressed: () {
                _firebaseService.setPendingInvoice(package).catchError((e) {
                  debugPrint("Failed to save pending invoice: $e");
                });
                context.push('/challan', extra: package);
              },
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 100 * index)).slideY(begin: 0.1);
  }
}
