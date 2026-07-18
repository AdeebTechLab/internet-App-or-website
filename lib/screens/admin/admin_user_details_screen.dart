import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import '../../services/firebase_service.dart';
import '../../widgets/custom_card.dart';

class AdminUserDetailsScreen extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> initialUserData;

  const AdminUserDetailsScreen({super.key, required this.userId, required this.initialUserData});

  @override
  State<AdminUserDetailsScreen> createState() => _AdminUserDetailsScreenState();
}

class _AdminUserDetailsScreenState extends State<AdminUserDetailsScreen> {
  final FirebaseService _firebaseService = FirebaseService();

  void _editFieldDialog(String title, String fieldKey, String currentValue) {
    final controller = TextEditingController(text: currentValue);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Edit $title', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: 'Enter new $title',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newValue = controller.text.trim();
                if (newValue.isNotEmpty && newValue != currentValue) {
                  await _firebaseService.updateUserAdminDetails(widget.userId, {fieldKey: newValue});
                }
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _editPackagePriceDialog(Map<String, dynamic> package, String packageType) {
    final currentPrice = package['price'].toString();
    final controller = TextEditingController(text: currentPrice);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Edit Package Price', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              hintText: 'Enter new price',
              prefixText: 'Rs. ',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newPrice = double.tryParse(controller.text.trim());
                if (newPrice != null && newPrice.toString() != currentPrice) {
                  Map<String, dynamic> updatedPackage = Map<String, dynamic>.from(package);
                  updatedPackage['price'] = newPrice;
                  await _firebaseService.updateUserAdminDetails(widget.userId, {packageType: updatedPackage});
                }
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _addCustomFieldDialog(Map<String, dynamic> currentFields) {
    final keyController = TextEditingController();
    final valueController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Add Custom Field', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: keyController,
                decoration: InputDecoration(
                  hintText: 'Field Name (e.g., Discount)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: valueController,
                decoration: InputDecoration(
                  hintText: 'Field Value (e.g., 10%)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final key = keyController.text.trim();
                final value = valueController.text.trim();
                if (key.isNotEmpty && value.isNotEmpty) {
                  Map<String, dynamic> updatedFields = Map<String, dynamic>.from(currentFields);
                  updatedFields[key] = value;
                  await _firebaseService.updateUserAdminDetails(widget.userId, {'customFields': updatedFields});
                }
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  void _removeCustomField(String key, Map<String, dynamic> currentFields) async {
    Map<String, dynamic> updatedFields = Map<String, dynamic>.from(currentFields);
    updatedFields.remove(key);
    await _firebaseService.updateUserAdminDetails(widget.userId, {'customFields': updatedFields});
  }

  void _showFullScreenImage(String imageUrl) {
    int quarterTurns = 0;
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              backgroundColor: Colors.black.withOpacity(0.9),
              insetPadding: EdgeInsets.zero,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  InteractiveViewer(
                    panEnabled: true,
                    minScale: 0.5,
                    maxScale: 4.0,
                    child: Center(
                      child: RotatedBox(
                        quarterTurns: quarterTurns,
                        child: Image.network(imageUrl, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 40,
                    right: 20,
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.rotate_right, color: Colors.white, size: 32),
                          onPressed: () {
                            setState(() {
                              quarterTurns = (quarterTurns + 1) % 4;
                            });
                          },
                        ),
                        const SizedBox(width: 16),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white, size: 32),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FF),
      appBar: AppBar(
        title: Text('User Details', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
        backgroundColor: const Color(0xFF004AC6),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _firebaseService.getUserStream(widget.userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Error loading user data'));
          }

          final userData = snapshot.data?.data();
          if (userData == null) {
            return const Center(child: Text('User not found'));
          }

          final customFields = userData['customFields'] as Map<String, dynamic>? ?? {};

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionHeader('General Information'),
                const SizedBox(height: 16),
                _buildInfoCard(
                  title: 'User ID',
                  value: userData['customerId'] ?? 'N/A',
                  onEdit: () => _editFieldDialog('User ID', 'customerId', userData['customerId'] ?? ''),
                ),
                _buildInfoCard(
                  title: 'Full Name',
                  value: userData['fullName'] ?? 'N/A',
                  onEdit: () => _editFieldDialog('Full Name', 'fullName', userData['fullName'] ?? ''),
                ),
                _buildInfoCard(
                  title: 'Email',
                  value: userData['email'] ?? 'N/A',
                  onEdit: () => _editFieldDialog('Email', 'email', userData['email'] ?? ''),
                ),
                _buildInfoCard(
                  title: 'Mobile',
                  value: userData['mobileNumber'] ?? 'N/A',
                  onEdit: () => _editFieldDialog('Mobile Number', 'mobileNumber', userData['mobileNumber'] ?? ''),
                ),
                _buildInfoCard(
                  title: 'Address',
                  value: userData['address'] ?? 'N/A',
                  onEdit: () => _editFieldDialog('Address', 'address', userData['address'] ?? ''),
                ),
                if (userData['cnic'] != null)
                  _buildInfoCard(
                    title: 'CNIC Number',
                    value: userData['cnic'],
                    onEdit: () => _editFieldDialog('CNIC Number', 'cnic', userData['cnic'] ?? ''),
                  ),

                const SizedBox(height: 32),
                if (userData['cnicFrontUrl'] != null || userData['cnicBackUrl'] != null) ...[
                  _buildSectionHeader('Identity Verification'),
                  const SizedBox(height: 16),
                  _buildCnicImages(userData['cnicFrontUrl'], userData['cnicBackUrl']),
                  const SizedBox(height: 32),
                ],
                _buildSectionHeader('Package Management'),
                const SizedBox(height: 16),
                if (userData['activePackage'] != null)
                  _buildPackageCard('Active Package', userData['activePackage'], 'activePackage'),
                if (userData['pendingInvoice'] != null) ...[
                  if (userData['activePackage'] != null) const SizedBox(height: 16),
                  _buildPackageCard('Pending Package', userData['pendingInvoice'], 'pendingInvoice'),
                ],
                if (userData['activePackage'] == null && userData['pendingInvoice'] == null)
                  const Text('No packages found for this user.'),

                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildSectionHeader('Dynamic Custom Fields'),
                    IconButton(
                      icon: const Icon(Icons.add_circle, color: Color(0xFF004AC6)),
                      onPressed: () => _addCustomFieldDialog(customFields),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (customFields.isEmpty)
                  const Text('No custom fields added yet. Click + to add.')
                else
                  CustomCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: customFields.entries.map((entry) {
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(entry.key, style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14)),
                          subtitle: Text(entry.value.toString(), style: GoogleFonts.inter(fontSize: 16, color: Colors.black87)),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () => _removeCustomField(entry.key, customFields),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                const SizedBox(height: 48),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF0B1C30),
      ),
    );
  }

  Widget _buildCnicImages(String? frontUrl, String? backUrl) {
    return CustomCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (frontUrl != null) ...[
            Text('Front Side', style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => _showFullScreenImage(frontUrl),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(frontUrl, fit: BoxFit.cover, width: double.infinity, height: 200),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (backUrl != null) ...[
            Text('Back Side', style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => _showFullScreenImage(backUrl),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(backUrl, fit: BoxFit.cover, width: double.infinity, height: 200),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoCard({required String title, required String value, required VoidCallback onEdit}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CustomCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GoogleFonts.inter(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 4),
                  Text(value, style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.black87)),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.edit, color: Color(0xFF004AC6)),
              onPressed: onEdit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPackageCard(String title, Map<String, dynamic> package, String packageTypeKey) {
    return CustomCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF004AC6))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFFE5EEFF), borderRadius: BorderRadius.circular(8)),
                child: Text(package['name'] ?? 'N/A', style: const TextStyle(color: Color(0xFF004AC6), fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Price', style: GoogleFonts.inter(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 4),
                  Text('Rs. ${package['price']}', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _editPackagePriceDialog(package, packageTypeKey),
                icon: const Icon(Icons.edit, size: 16),
                label: const Text('Edit Price'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF004AC6),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
