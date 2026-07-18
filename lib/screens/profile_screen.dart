import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/custom_card.dart';
import '../widgets/custom_text_field.dart';
import '../providers/auth_provider.dart';
import '../providers/data_provider.dart';
import '../services/firebase_service.dart';
import 'package:image_picker/image_picker.dart';
import '../services/cloudinary_service.dart';
import '../services/biometric_service.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  final BiometricService _biometricService = BiometricService();
  bool _isUploadingPic = false;
  bool _isBiometricEnabled = false;

  @override
  void initState() {
    super.initState();
    _checkBiometricStatus();
  }

  Future<void> _checkBiometricStatus() async {
    final isEnabled = await _biometricService.isBiometricEnabled();
    if (mounted) {
      setState(() {
        _isBiometricEnabled = isEnabled;
      });
    }
  }

  Future<void> _handleBiometricToggle(bool val, String email) async {
    if (val) {
      try {
        final canCheck = await _biometricService.canCheckBiometrics();
        if (!canCheck) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Biometric authentication is not available on this device')),
            );
          }
          return;
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e. Did you restart the app?')),
          );
        }
        return;
      }

      final password = await _showPasswordPromptDialog(email);
      if (password != null && password.isNotEmpty) {
        final authenticated = await _biometricService.authenticate();
        if (authenticated) {
          await _biometricService.saveCredentials(email, password);
          setState(() {
            _isBiometricEnabled = true;
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Biometric login enabled!'), backgroundColor: Colors.green),
            );
          }
        }
      }
    } else {
      await _biometricService.removeCredentials();
      setState(() {
        _isBiometricEnabled = false;
      });
    }
  }

  Future<String?> _showPasswordPromptDialog(String email) {
    final TextEditingController pwdController = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Enable Biometric Login', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Please enter your password for $email to securely enable biometric login.', style: GoogleFonts.inter(fontSize: 14)),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Password',
                controller: pwdController,
                isPassword: true,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, pwdController.text),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF004AC6)),
              child: const Text('Confirm', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _pickAndUploadImage(BuildContext context) async {
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Select Profile Picture',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0B1C30),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: Color(0xFF004AC6)),
                title: Text('Camera', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w500)),
                onTap: () => Navigator.of(context).pop(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: Color(0xFF004AC6)),
                title: Text('Gallery', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w500)),
                onTap: () => Navigator.of(context).pop(ImageSource.gallery),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );

    if (source == null) return;

    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source);
    
    if (pickedFile != null) {
      setState(() {
        _isUploadingPic = true;
      });
      
      try {
        final imageBytes = await pickedFile.readAsBytes();
        final url = await CloudinaryService.uploadImage(imageBytes, pickedFile.name);
        if (url != null) {
          await _firebaseService.updateProfilePicture(url);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Profile picture updated!'), backgroundColor: Colors.green),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Failed to upload image'), backgroundColor: Colors.red),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isUploadingPic = false;
          });
        }
      }
    }
  }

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
      body: Stack(
        children: [
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: dataProvider.userProfileStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: Color(0xFF004AC6)));
              }

              final userData = snapshot.data?.data();
              final fullName = userData?['fullName'] ?? 'Unknown User';
              final activePackage = userData?['activePackage'];
              final packageTier = activePackage?['name'] ?? 'No Active Plan';

              return SingleChildScrollView(
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 80,
                  bottom: 120, // Space for bottom nav
                  left: 24,
                  right: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildProfileHeader(context, fullName, packageTier, userData, user.photoURL),
                    const SizedBox(height: 32),
                    _buildSettingsSection(
                      'ACCOUNT DETAILS',
                      [
                        _buildSettingsItem(
                          Icons.badge,
                          'Account Information',
                          onTap: () => _showEditProfileDialog(context, userData),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildSettingsSection(
                      'APP SETTINGS',
                      [
                        _buildSettingsItem(
                          Icons.notifications_active, 
                          'Notifications',
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Notifications settings coming soon!')),
                            );
                          },
                        ),
                        if (!kIsWeb)
                          _buildSettingsItem(
                            Icons.fingerprint, 
                            'Biometric Login', 
                            isToggle: true,
                            toggleValue: _isBiometricEnabled,
                            onToggle: (val) {
                              if (user.email != null) {
                                _handleBiometricToggle(val, user.email!);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Cannot enable biometrics without an email')),
                                );
                              }
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildSettingsSection(
                      'SUPPORT',
                      [
                        _buildSettingsItem(
                          Icons.help, 
                          'Help Center',
                          onTap: () => context.go('/support'),
                        ),
                        _buildSettingsItem(
                          Icons.policy, 
                          'Privacy Policy',
                          onTap: () => _showPrivacyPolicyDialog(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildSocialMediaSection(context),
                    const SizedBox(height: 32),
                    _buildLogoutButton(context, auth),
                  ],
                ),
              );
            }
          ),
          
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _buildTopAppBar(context, user.photoURL),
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
                    const Icon(Icons.account_circle, color: Color(0xFF004AC6), size: 32),
                  const SizedBox(width: 12),
                  Text(
                    'Profile',
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF004AC6),
                      letterSpacing: -0.5,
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

  Widget _buildProfileHeader(BuildContext context, String fullName, String packageTier, Map<String, dynamic>? userData, String? photoUrl) {
    return Column(
      children: [
        Stack(
          children: [
            GestureDetector(
              onTap: _isUploadingPic ? null : () => _pickAndUploadImage(context),
              child: Container(
                width: 128,
                height: 128,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF4FF),
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                  image: DecorationImage(
                    image: photoUrl != null && photoUrl.isNotEmpty
                        ? NetworkImage(photoUrl)
                        : const NetworkImage('https://ui-avatars.com/api/?name=User&background=0D8ABC&color=fff') as ImageProvider,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -4,
              right: -4,
              child: GestureDetector(
                onTap: _isUploadingPic ? null : () => _pickAndUploadImage(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF004AC6),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFF8F9FF), width: 2),
                  ),
                  child: _isUploadingPic 
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          fullName,
          style: GoogleFonts.poppins(
            fontSize: 28,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0B1C30),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFDCE9FF),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.verified, color: Color(0xFF004AC6), size: 18),
              const SizedBox(width: 8),
              Text(
                packageTier,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF004AC6),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsSection(String title, List<Widget> items) {
    return CustomCard(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 12, bottom: 8),
            child: Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF737686),
                letterSpacing: 1.2,
              ),
            ),
          ),
          ...items.asMap().entries.map((entry) {
            final idx = entry.key;
            final isLast = idx == items.length - 1;
            return Column(
              children: [
                entry.value,
                if (!isLast)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Divider(color: const Color(0xFFC3C6D7).withOpacity(0.3), height: 1),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSettingsItem(IconData icon, String title, {bool isToggle = false, bool toggleValue = false, ValueChanged<bool>? onToggle, VoidCallback? onTap}) {
    return InkWell(
      onTap: isToggle ? (onToggle != null ? () => onToggle(!toggleValue) : null) : onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: Color(0xFFE5EEFF),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: const Color(0xFF004AC6), size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  color: const Color(0xFF0B1C30),
                ),
              ),
            ),
            if (isToggle)
              CupertinoSwitch(
                value: toggleValue,
                onChanged: onToggle,
                activeColor: const Color(0xFF004AC6),
              )
            else
              const Icon(Icons.chevron_right, color: Color(0xFFC3C6D7)),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context, AuthProvider auth) {
    return SizedBox(
      width: double.infinity,
      child: TextButton(
        onPressed: () {
          auth.logout();
          context.go('/login');
        },
        style: TextButton.styleFrom(
          backgroundColor: const Color(0xFFFFDAD6).withOpacity(0.3),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFFFDAD6)),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.logout, color: Color(0xFFBA1A1A)),
            const SizedBox(width: 8),
            Text(
              'Log Out',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFFBA1A1A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPrivacyPolicyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Privacy Policy', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          content: SingleChildScrollView(
            child: Text(
              'Your privacy is important to us. This privacy statement explains the personal data we process, how we process it, and for what purposes.\n\n'
              '1. Information we collect\n'
              'We collect data to provide you with the best experience from our services.\n\n'
              '2. How we use your data\n'
              'We use the data we collect to operate our business and provide the services we offer.\n\n'
              '3. Reasons we share your data\n'
              'We share your personal data with your consent or to complete any transaction you have requested or authorized.',
              style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF4B4E5C), height: 1.5),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        );
      },
    );
  }

  void _showEditProfileDialog(BuildContext context, Map<String, dynamic>? userData) {
    if (userData == null) return;
    
    final TextEditingController nameController = TextEditingController(text: userData['fullName']);
    final TextEditingController phoneController = TextEditingController(text: userData['mobileNumber']);
    final TextEditingController addressController = TextEditingController(text: userData['address']);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text('Edit Profile', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 24, color: const Color(0xFF0B1C30))),
          content: SizedBox(
            width: MediaQuery.of(context).size.width > 600 ? 500 : MediaQuery.of(context).size.width * 0.9,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomTextField(
                    label: 'Full Name',
                    controller: nameController,
                  ),
                  const SizedBox(height: 20),
                  CustomTextField(
                    label: 'Mobile Number',
                    controller: phoneController,
                  ),
                  const SizedBox(height: 20),
                  CustomTextField(
                    label: 'Address',
                    controller: addressController,
                  ),
                ],
              ),
            ),
          ),
          actionsPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: Text('Cancel', style: GoogleFonts.inter(fontWeight: FontWeight.w500, color: const Color(0xFF737686))),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                try {
                  await _firebaseService.updateUserProfile(
                    fullName: nameController.text,
                    mobileNumber: phoneController.text,
                    address: addressController.text,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Profile updated successfully!'), backgroundColor: Colors.green),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF004AC6),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Save', style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSocialMediaSection(BuildContext context) {
    return CustomCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Connect with Us',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF0B1C30),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Follow us on social media for the latest updates and offers.',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: const Color(0xFF434655),
            ),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: () async {
              final uri = Uri.parse('https://www.tiktok.com/@raja.arbab.fazi?_r=1&_t=ZS-981XTZjpFcD');
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              } else {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Could not open TikTok link')),
                  );
                }
              }
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: Colors.black,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.music_note, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Follow us on TikTok',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                        Text(
                          '@raja.arbab.fazi',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.black54),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
