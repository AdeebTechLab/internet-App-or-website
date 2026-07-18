import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import '../providers/auth_provider.dart';
import '../services/cloudinary_service.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreedToTerms = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final TextEditingController _cnicController = TextEditingController();

  final _phoneFormatter = MaskTextInputFormatter(
    mask: '+92 ### #######',
    filter: { "#": RegExp(r'[0-9]') },
    type: MaskAutoCompletionType.lazy,
  );

  final _cnicFormatter = MaskTextInputFormatter(
    mask: '#####-#######-#',
    filter: { "#": RegExp(r'[0-9]') },
    type: MaskAutoCompletionType.lazy,
  );

  XFile? _cnicFrontImage;
  XFile? _cnicBackImage;
  XFile? _profileImage;
  bool _isUploadingImages = false;

  Future<void> _pickImage(bool isFront) async {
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
                  'Select Image Source',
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

    if (source != null) {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: source);
      if (image != null) {
        setState(() {
          if (isFront) {
            _cnicFrontImage = image;
          } else {
            _cnicBackImage = image;
          }
        });
      }
    }
  }

  Future<void> _pickProfileImage() async {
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

    if (source != null) {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: source);
      if (image != null) {
        setState(() {
          _profileImage = image;
        });
      }
    }
  }

  Widget _buildProfilePicUpload() {
    return Center(
      child: GestureDetector(
        onTap: _pickProfileImage,
        child: Stack(
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: const Color(0xFFE5EEFF),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF004AC6).withOpacity(0.2), width: 2),
                image: _profileImage != null
                    ? DecorationImage(
                        image: kIsWeb ? NetworkImage(_profileImage!.path) : FileImage(File(_profileImage!.path)) as ImageProvider,
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: _profileImage == null
                  ? const Icon(Icons.person_outline, size: 40, color: Color(0xFF004AC6))
                  : null,
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF004AC6),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleSignup() async {
    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Passwords don't match"), backgroundColor: Colors.red));
      return;
    }
    
    if (_cnicController.text.trim().isEmpty || _cnicFrontImage == null || _cnicBackImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please provide CNIC number and both images"), backgroundColor: Colors.red));
      return;
    }
    
    setState(() {
      _isUploadingImages = true;
    });

    String? frontUrl;
    String? backUrl;
    String? profileUrl;

    try {
      if (_profileImage != null) {
        final profileBytes = await _profileImage!.readAsBytes();
        profileUrl = await CloudinaryService.uploadImage(profileBytes, _profileImage!.name);
      }

      final frontBytes = await _cnicFrontImage!.readAsBytes();
      frontUrl = await CloudinaryService.uploadImage(frontBytes, _cnicFrontImage!.name);
      
      final backBytes = await _cnicBackImage!.readAsBytes();
      backUrl = await CloudinaryService.uploadImage(backBytes, _cnicBackImage!.name);
    } catch (e) {
      setState(() {
        _isUploadingImages = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to upload CNIC images: $e"), backgroundColor: Colors.red));
      }
      return;
    }

    if (frontUrl == null || backUrl == null) {
      setState(() {
        _isUploadingImages = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Image upload returned null"), backgroundColor: Colors.red));
      }
      return;
    }

    setState(() {
      _isUploadingImages = false;
    });

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.signup(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      fullName: _nameController.text.trim(),
      mobileNumber: _mobileController.text.trim(),
      address: _addressController.text.trim(),
      cnic: _cnicController.text.trim(),
      cnicFrontUrl: frontUrl,
      cnicBackUrl: backUrl,
      profileUrl: profileUrl,
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Registration successful. Please login.'), backgroundColor: Colors.green),
      );
      context.go('/login');
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Signup Failed'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FF),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 32),
              _buildHeader().animate().fadeIn(duration: 600.ms).slideY(begin: -0.2, end: 0),
                const SizedBox(height: 32),
                _buildForm().animate().fadeIn(delay: 200.ms, duration: 600.ms).slideY(begin: 0.2, end: 0),
                const SizedBox(height: 32),
                _buildFooter(context).animate().fadeIn(delay: 400.ms, duration: 600.ms),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: const Color(0xFFDCE9FF),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset('images/dsl.png', fit: BoxFit.cover),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Create Account',
          style: GoogleFonts.poppins(
            fontSize: 28,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0B1C30),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Enter your details to register for new service.',
          style: GoogleFonts.inter(
            fontSize: 16,
            color: const Color(0xFF434655),
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildProfilePicUpload(),
        const SizedBox(height: 24),
        _buildTextField(
          label: 'Full Name',
          hint: 'Ali Raza',
          icon: Icons.person_outline,
          controller: _nameController,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'Mobile Number',
          hint: '+92 000 0000000',
          icon: Icons.phone_iphone,
          controller: _mobileController,
          keyboardType: TextInputType.phone,
          inputFormatters: [_phoneFormatter],
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'Email Address',
          hint: 'ali.raza@example.com',
          icon: Icons.mail_outline,
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'Service Address',
          hint: 'House 123, Street 4, Lahore',
          icon: Icons.home_outlined,
          maxLines: 2,
          controller: _addressController,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'CNIC Number',
          hint: '12345-1234567-1',
          icon: Icons.badge_outlined,
          controller: _cnicController,
          keyboardType: TextInputType.number,
          inputFormatters: [_cnicFormatter],
        ),
        const SizedBox(height: 16),
        Text(
          'CNIC Images',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF0B1C30),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _buildImagePickerTile(true)),
            const SizedBox(width: 16),
            Expanded(child: _buildImagePickerTile(false)),
          ],
        ),
        const SizedBox(height: 16),
        _buildPasswordField(
          label: 'Password',
          hint: '••••••••',
          obscureText: _obscurePassword,
          controller: _passwordController,
          onToggle: () {
            setState(() => _obscurePassword = !_obscurePassword);
          },
        ),
        const SizedBox(height: 16),
        _buildPasswordField(
          label: 'Confirm Password',
          hint: '••••••••',
          obscureText: _obscureConfirmPassword,
          controller: _confirmPasswordController,
          onToggle: () {
            setState(() => _obscureConfirmPassword = !_obscureConfirmPassword);
          },
        ),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: _agreedToTerms,
              onChanged: (val) {
                setState(() {
                  _agreedToTerms = val ?? false;
                });
              },
              activeColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              side: const BorderSide(color: Color(0xFFC3C6D7)),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: 'I agree to the ',
                  style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF434655)),
                  children: [
                    TextSpan(
                      text: 'Terms of Service',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w500, color: const Color(0xFF004AC6)),
                    ),
                    const TextSpan(text: ' and '),
                    TextSpan(
                      text: 'Privacy Policy',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w500, color: const Color(0xFF004AC6)),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: Consumer<AuthProvider>(
            builder: (context, auth, _) {
              return ElevatedButton(
                onPressed: (_agreedToTerms && !auth.isLoading && !_isUploadingImages) ? _handleSignup : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF004AC6),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: (auth.isLoading || _isUploadingImages)
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : Text(
                        'Register',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              );
            }
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    TextEditingController? controller,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF0B1C30),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: GoogleFonts.inter(color: const Color(0xFFC3C6D7), fontSize: 14),
              prefixIcon: Icon(icon, size: 20, color: const Color(0xFFC3C6D7)),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildImagePickerTile(bool isFront) {
    final image = isFront ? _cnicFrontImage : _cnicBackImage;
    return GestureDetector(
      onTap: () => _pickImage(isFront),
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: image != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: kIsWeb 
                    ? Image.network(image.path, fit: BoxFit.cover) 
                    : Image.file(File(image.path), fit: BoxFit.cover),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_a_photo, color: Color(0xFFC3C6D7), size: 32),
                  const SizedBox(height: 8),
                  Text(
                    isFront ? 'Front Side' : 'Back Side',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: const Color(0xFF737686),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildPasswordField({
    required String label,
    required String hint,
    required bool obscureText,
    required VoidCallback onToggle,
    TextEditingController? controller,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF0B1C30),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: TextField(
            controller: controller,
            obscureText: obscureText,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: GoogleFonts.inter(color: const Color(0xFFC3C6D7), fontSize: 14),
              prefixIcon: const Icon(Icons.lock_outline, size: 20, color: Color(0xFFC3C6D7)),
              suffixIcon: IconButton(
                icon: Icon(
                  obscureText ? Icons.visibility_off : Icons.visibility,
                  color: const Color(0xFFC3C6D7),
                  size: 20,
                ),
                onPressed: onToggle,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Already have an account? ',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: const Color(0xFF434655),
          ),
        ),
        TextButton(
          onPressed: () {
            context.go('/login');
          },
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            'Login',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF004AC6),
            ),
          ),
        ),
      ],
    );
  }
}
