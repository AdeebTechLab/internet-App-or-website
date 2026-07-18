import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/firebase_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/custom_card.dart';

class AdminTicketsScreen extends StatefulWidget {
  const AdminTicketsScreen({super.key});

  @override
  State<AdminTicketsScreen> createState() => _AdminTicketsScreenState();
}

class _AdminTicketsScreenState extends State<AdminTicketsScreen> {
  String _searchQuery = '';
  String _selectedFilter = 'All';
  final TextEditingController _searchController = TextEditingController();
  
  Set<String> _selectedTickets = {};
  bool _isSelectionMode = false;
  List<QueryDocumentSnapshot> _currentFilteredDocs = [];

  void _toggleSelection(String ticketId) {
    setState(() {
      if (_selectedTickets.contains(ticketId)) {
        _selectedTickets.remove(ticketId);
        if (_selectedTickets.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedTickets.add(ticketId);
      }
    });
  }

  void _selectAll() {
    setState(() {
      if (_selectedTickets.length == _currentFilteredDocs.length) {
        _selectedTickets.clear();
        _isSelectionMode = false;
      } else {
        _selectedTickets.addAll(_currentFilteredDocs.map((doc) => doc.id));
      }
    });
  }

  Future<void> _deleteSelectedTickets() async {
    if (_selectedTickets.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Tickets'),
        content: Text('Are you sure you want to delete ${_selectedTickets.length} selected tickets?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await FirebaseService().deleteSupportTickets(_selectedTickets.toList());
        setState(() {
          _selectedTickets.clear();
          _isSelectionMode = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tickets deleted successfully')));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final firebaseService = FirebaseService();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FF),
      appBar: AppBar(
        title: Text('Support Tickets', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
        backgroundColor: const Color(0xFF004AC6),
        actions: _isSelectionMode
            ? [
                Row(
                  children: [
                    Text('Select All', style: GoogleFonts.inter(color: Colors.white, fontSize: 14)),
                    Checkbox(
                      value: _selectedTickets.length == _currentFilteredDocs.length && _currentFilteredDocs.isNotEmpty,
                      onChanged: (value) => _selectAll(),
                      activeColor: Colors.white,
                      checkColor: const Color(0xFF004AC6),
                      side: const BorderSide(color: Colors.white),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.white),
                  onPressed: _deleteSelectedTickets,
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
                hintText: 'Search by subject or description...',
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
              children: ['All', 'Open', 'Resolved'].map((filter) {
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
              stream: firebaseService.getAllSupportTicketsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No tickets found.'));
                }

                var tickets = snapshot.data!.docs;

                // Apply Filters
                if (_selectedFilter != 'All') {
                  tickets = tickets.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return (data['status'] ?? 'Open') == _selectedFilter;
                  }).toList();
                }

                // Apply Search
                if (_searchQuery.isNotEmpty) {
                  tickets = tickets.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final subject = (data['subject'] ?? '').toString().toLowerCase();
                    final description = (data['description'] ?? '').toString().toLowerCase();
                    return subject.contains(_searchQuery) || description.contains(_searchQuery);
                  }).toList();
                }

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && _currentFilteredDocs.length != tickets.length) {
                    setState(() {
                      _currentFilteredDocs = tickets;
                    });
                  }
                });

                if (tickets.isEmpty) {
                  return const Center(child: Text('No matching tickets found.'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: tickets.length,
                  itemBuilder: (context, index) {
                    final ticket = tickets[index].data() as Map<String, dynamic>;
                    final ticketId = tickets[index].id;
                    final isOpen = ticket['status'] == 'Open';
                    final isSelected = _selectedTickets.contains(ticketId);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        onLongPress: () {
                          setState(() {
                            _isSelectionMode = true;
                            _toggleSelection(ticketId);
                          });
                        },
                        onTap: () {
                          if (_isSelectionMode) {
                            _toggleSelection(ticketId);
                          } else {
                            _showTicketDetailsDialog(context, ticket, ticketId, firebaseService);
                          }
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: CustomCard(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_isSelectionMode)
                                Padding(
                                  padding: const EdgeInsets.only(right: 12.0),
                                  child: Checkbox(
                                    value: isSelected,
                                    onChanged: (value) => _toggleSelection(ticketId),
                                    activeColor: const Color(0xFF004AC6),
                                  ),
                                ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            ticket['subject'] ?? 'No Subject', 
                                            style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          )
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: isOpen ? Colors.red.withValues(alpha: 0.1) : Colors.green.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            ticket['status'] ?? 'Unknown',
                                            style: TextStyle(color: isOpen ? Colors.red : Colors.green, fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text('${ticket['userName'] ?? 'Unknown User'} (ID: ${ticket['customerId'] ?? 'N/A'})', style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[700])),
                                    const SizedBox(height: 8),
                                    Text(
                                      ticket['description'] ?? 'No Description', 
                                      style: GoogleFonts.inter(fontSize: 14),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showTicketDetailsDialog(BuildContext context, Map<String, dynamic> ticket, String ticketId, FirebaseService firebaseService) {
    final isOpen = ticket['status'] == 'Open';
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Ticket Details', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('User Info', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: const Color(0xFF004AC6))),
                const SizedBox(height: 4),
                Text('Name: ${ticket['userName'] ?? 'Unknown User'}', style: GoogleFonts.inter()),
                Text('ID: ${ticket['customerId'] ?? 'N/A'}', style: GoogleFonts.inter()),
                Text('Category: ${ticket['category'] ?? 'N/A'}', style: GoogleFonts.inter()),
                const Divider(height: 24),
                Text('Subject', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: const Color(0xFF004AC6))),
                const SizedBox(height: 4),
                Text(ticket['subject'] ?? 'No Subject', style: GoogleFonts.inter()),
                const Divider(height: 24),
                Text('Issue Description', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: const Color(0xFF004AC6))),
                const SizedBox(height: 4),
                Text(ticket['description'] ?? 'No Description', style: GoogleFonts.inter()),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            if (isOpen)
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await firebaseService.resolveTicket(ticketId);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ticket marked as resolved')));
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF004AC6), foregroundColor: Colors.white),
                child: const Text('Resolve Ticket'),
              ),
          ],
        );
      },
    );
  }
}
