import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../widgets/custom_card.dart';
import '../services/cloudinary_service.dart';
import '../services/firebase_service.dart';

class UploadReceiptScreen extends StatefulWidget {
  final Map<String, dynamic>? packageData;

  const UploadReceiptScreen({super.key, this.packageData});

  @override
  State<UploadReceiptScreen> createState() => _UploadReceiptScreenState();
}

class _UploadReceiptScreenState extends State<UploadReceiptScreen> {
  XFile? _image;
  bool _isUploading = false;
  final ImagePicker _picker = ImagePicker();
  final FirebaseService _firebaseService = FirebaseService();

  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        _image = pickedFile;
      });
    }
  }

  Future<void> _uploadAndReactivate() async {
    if (_image == null) return;

    setState(() {
      _isUploading = true;
    });

    final package = widget.packageData ?? {'name': 'Default Plan', 'price': 49.99, 'durationDays': 30};
    final String packageName = package['name'];
    final dynamic p = package['price'];
    final double price = p is String ? (double.tryParse(p) ?? 0.0) : (p is num ? p.toDouble() : 0.0);
    final int durationDays = package['durationDays'] ?? 30;

    try {
      // 1. Upload to Cloudinary
      final imageBytes = await _image!.readAsBytes();
      final String? receiptUrl = await CloudinaryService.uploadImage(imageBytes, _image!.name);
      
      if (receiptUrl != null) {
        // 2. Submit Invoice for Approval in Firestore
        await _firebaseService.submitInvoiceForApproval(packageName, price, durationDays, receiptUrl: receiptUrl);
        
        // 3. Record transaction with receipt URL
        await _firebaseService.recordTransaction(
          packageName: packageName,
          amount: price,
          status: 'Paid (Pending Verification)',
          receiptUrl: receiptUrl,
        );

        // 4. Notify admin
        await _firebaseService.sendNotification(
          target: 'admin',
          title: 'New Payment Received',
          body: 'A user has uploaded a receipt for $packageName.',
          type: 'payment',
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Payment receipt submitted for $packageName!'),
              backgroundColor: Colors.green,
            ),
          );
          context.go('/dashboard');
        }
      } else {
        throw Exception("Failed to upload receipt.");
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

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
          'Upload Receipt',
          style: GoogleFonts.poppins(
            color: const Color(0xFF0B1C30),
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: CustomCard(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_image == null)
                            Column(
                              children: [
                                Icon(
                                  Icons.cloud_upload_outlined,
                                  size: 80,
                                  color: const Color(0xFF004AC6).withOpacity(0.5),
                                ).animate(onPlay: (controller) => controller.repeat(reverse: true))
                                 .slideY(begin: -0.1, end: 0.1, duration: 1500.ms),
                                const SizedBox(height: 16),
                                Text(
                                  'Upload Payment Receipt',
                                  style: GoogleFonts.poppins(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF0B1C30),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Take a photo of your receipt or select it from the gallery.',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: const Color(0xFF434655),
                                  ),
                                ),
                              ],
                            )
                          else
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: kIsWeb 
                                ? Image.network(
                                    _image!.path,
                                    height: 250,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  )
                                : Image.file(
                                    File(_image!.path),
                                    height: 250,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                            ).animate().fadeIn().scale(),
                          const SizedBox(height: 32),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _isUploading ? null : () => _pickImage(ImageSource.camera),
                                  icon: const Icon(Icons.camera_alt),
                                  label: const Text('Camera'),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _isUploading ? null : () => _pickImage(ImageSource.gallery),
                                  icon: const Icon(Icons.photo_library),
                                  label: const Text('Gallery'),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.1, end: 0),
                  ),
                ),
              ),
              if (_image != null)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isUploading ? null : _uploadAndReactivate,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF004AC6),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: _isUploading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : Text(
                            'Submit & Reactivate',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.5),
            ],
          ),
        ),
      ),
    );
  }
}
