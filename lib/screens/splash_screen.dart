import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    // Artificial delay for splash screen animation
    await Future.delayed(const Duration(seconds: 3));
    
    if (!mounted) return;
    
    try {
      // Check Firebase Auth state
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists && doc.data()?['role'] == 'admin') {
          if (mounted) context.go('/admin-dashboard');
        } else {
          if (mounted) context.go('/dashboard');
        }
      } else {
        if (mounted) context.go('/login');
      }
    } catch (e) {
      debugPrint("Error checking auth (Firebase might not be initialized): $e");
      // Navigate to login anyway to prevent app from getting stuck
      if (mounted) context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'images/dsl.png',
              width: 150,
              height: 150,
              fit: BoxFit.contain,
            )
            .animate(onPlay: (controller) => controller.repeat())
            .shimmer(duration: 1200.ms, color: Colors.grey.shade200)
            .animate() // this makes the initial appear animated
            .fadeIn(duration: 500.ms)
            .scale(delay: 500.ms),
            
            const SizedBox(height: 20),
            
            Text(
              'DSL Network',
              style: GoogleFonts.poppins(
                color: const Color(0xFF004AC6),
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            )
            .animate()
            .fadeIn(delay: 800.ms, duration: 500.ms)
            .slideY(begin: 0.5, end: 0),
          ],
        ),
      ),
    );
  }
}
