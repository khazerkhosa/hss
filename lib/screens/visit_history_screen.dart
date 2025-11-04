// lib/screens/visit_history_screen.dart
import 'package:flutter/material.dart';
import 'package:hss/models/customer.dart';
import 'package:hss/services/database_helper.dart';
import 'package:hss/utils/helpers.dart';
import 'package:hss/screens/daily_visits_screen.dart'; // Renamed from today_visits_screen.dart
import 'package:hss/screens/customer_import_export_screen.dart'; // Import CustomerImportExportScreen
import 'package:hss/services/whatsapp_service.dart'; // Import WhatsAppService
import 'package:google_fonts/google_fonts.dart'; // Google Fonts import karein

class VisitHistoryScreen extends StatefulWidget {
  final String? selectedCity;

  const VisitHistoryScreen({super.key, this.selectedCity});

  @override
  State<VisitHistoryScreen> createState() => _VisitHistoryScreenState();
}

class _VisitHistoryScreenState extends State<VisitHistoryScreen> {
  // Map to store customers grouped by visit date
  Map<String, List<Customer>> _visitsByDate = {};
  bool _isLoading = true;
  TextEditingController _searchController = TextEditingController();
  bool _isSearching = false; // State to control search bar visibility

  @override
  void initState() {
    super.initState();
    _loadCustomersGroupedByDate();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  _onSearchChanged() {
    _loadCustomersGroupedByDate(searchQuery: _searchController.text);
  }

  @override
  void didUpdateWidget(covariant VisitHistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedCity != oldWidget.selectedCity) {
      _loadCustomersGroupedByDate(searchQuery: _searchController.text);
    }
  }

  Future<void> _loadCustomersGroupedByDate({String? searchQuery}) async {
    setState(() {
      _isLoading = true;
    });

    List<Customer> allCustomers = await DatabaseHelper().getCustomers(
      city: widget.selectedCity,
    );

    if (searchQuery != null && searchQuery.isNotEmpty) {
      allCustomers = allCustomers.where((customer) {
        final nameLower = customer.name.toLowerCase();
        final phoneLower = customer.phone.toLowerCase();
        final searchLower = searchQuery.toLowerCase();
        return nameLower.contains(searchLower) || phoneLower.contains(searchLower);
      }).toList();
    }

    // Group customers by visitDate
    Map<String, List<Customer>> groupedVisits = {};
    for (var customer in allCustomers) {
      if (!groupedVisits.containsKey(customer.visitDate)) {
        groupedVisits[customer.visitDate] = [];
      }
      groupedVisits[customer.visitDate]!.add(customer);
    }

    // Sort dates in descending order
    final sortedDates = groupedVisits.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    // Create a new map to store sorted visits
    Map<String, List<Customer>> sortedGroupedVisits = {};
    for (var date in sortedDates) {
      sortedGroupedVisits[date] = groupedVisits[date]!;
    }

    setState(() {
      _visitsByDate = sortedGroupedVisits;
      _isLoading = false;
    });
  }

  Future<void> _navigateToImportExport() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CustomerImportExportScreen()),
    );
    // If result is true, it means import/export was successful, so refresh data
    if (result == true) {
      _loadCustomersGroupedByDate(searchQuery: _searchController.text);
    }
  }

  void _showWhatsAppOptions(Customer customer) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.notifications),
              title: const Text('Send Reminder Message'),
              onTap: () {
                Navigator.pop(context);
                _sendReminderMessage(customer);
              },
            ),
            ListTile(
              leading: const Icon(Icons.message),
              title: const Text('Send Visit Details Message'),
              onTap: () {
                Navigator.pop(context);
                _sendVisitDetailsToWhatsApp(customer);
              },
            ),
            ListTile(
              leading: const Icon(Icons.call),
              title: const Text('Make Phone Call'),
              onTap: () {
                Navigator.pop(context);
                WhatsAppService.makePhoneCall(customer.phone).catchError((e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error making call: $e')),
                  );
                });
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _sendReminderMessage(Customer customer) async {
    String lastCleanedDate = customer.lastCleanedDate ?? "N/A"; // Fallback if null
    final String message =
        'Assalamualaikum!\n\n'
        'Aap ne ($lastCleanedDate) ko apne solar panels ki cleaning Hassan Solar Service se karwai thi.\n'
        'Agar ab dobara cleaning ki zarurat mehsoos kar rahe hain to barah-e-karam hamein inform kar dein, taake hum aap ke liye new visit date schedule kar saken.\n\n'
        'Stay bright with Hassan Solar Service.\n'
        'Thank you for trusting us!';

    try {
      await WhatsAppService.sendMessage(customer.phone, message);
      // Update customer's lastRemindedDate in the database
      customer.lastRemindedDate = Helpers.formatDate(DateTime.now());
      await DatabaseHelper().updateCustomer(customer);
      _loadCustomersGroupedByDate(searchQuery: _searchController.text); // Refresh the list to show updated reminder date
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reminder sent to ${customer.name} via WhatsApp!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send WhatsApp reminder: ${e.toString()}')),
      );
    }
  }

  void _sendVisitDetailsToWhatsApp(Customer customer) {
    String message = "Hello ${customer.name},\n\n";
    message += "Here are your visit details:\n";
    message += "Service Date: ${customer.visitDate}\n";
    message += "Address: ${customer.address}, ${customer.city}\n";
    message += "Panels: ${customer.panels}\n";
    message += "Charges: Rs. ${customer.charges.toStringAsFixed(0)}\n";
    if (customer.supervisorName.isNotEmpty) {
      message += "Supervisor: ${customer.supervisorName} (${customer.supervisorPhone})\n";
    }
    if (customer.laborName != null && customer.laborName!.isNotEmpty) {
      message += "Labor: ${customer.laborName}\n";
    }
    message += "Status: ${customer.status}\n";
    if (customer.comment != null && customer.comment!.isNotEmpty) {
      message += "Comment: ${customer.comment}\n";
    }

    WhatsAppService.sendMessage(customer.phone, message).catchError((e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error launching WhatsApp: $e')),
      );
    });
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search customers...',
                  hintStyle: GoogleFonts.inter(color: Colors.white70),
                  border: InputBorder.none,
                ),
                style: GoogleFonts.inter(color: Colors.white, fontSize: 18),
                onChanged: (value) {
                  // _onSearchChanged is already listening, so no need to call here
                },
              )
            : const Text('Visit History'),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                }
              });
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _visitsByDate.isEmpty
              ? Center(
                  child: Text(
                    widget.selectedCity != null && widget.selectedCity != 'All Cities'
                        ? 'No visit history found for ${widget.selectedCity}.'
                        : 'No visit history found.',
                    style: GoogleFonts.inter(fontSize: 16, color: Colors.white70),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: _visitsByDate.length,
                  itemBuilder: (context, index) {
                    final date = _visitsByDate.keys.elementAt(index);
                    final customersForDate = _visitsByDate[date]!;
                    final totalPanels = customersForDate.fold<int>(0, (sum, customer) => sum + customer.panels);
                    final totalVisits = customersForDate.length;

                    return GestureDetector(
                      onTap: () async {
                        // Navigate to DailyVisitsScreen with the selected date and city
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => DailyVisitsScreen(
                              selectedDate: date,
                              selectedCity: widget.selectedCity,
                              onVisitsStatusChanged: () => _loadCustomersGroupedByDate(searchQuery: _searchController.text), // Refresh when status changes
                            ),
                          ),
                        );
                        if (result == true) {
                          _loadCustomersGroupedByDate(searchQuery: _searchController.text); // Refresh if changes were made on daily screen
                        }
                      },
                      child: Card(
                        margin: const EdgeInsets.symmetric(vertical: 8.0),
                        elevation: 3,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                Helpers.formatDate(DateTime.parse(date)),
                                style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white), // Changed to Colors.white
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Total Visits:',
                                    style: GoogleFonts.inter(fontSize: 16, color: Colors.white70),
                                  ),
                                  Text(
                                    totalVisits.toString(),
                                    style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Total Panels:',
                                    style: GoogleFonts.inter(fontSize: 16, color: Colors.white70),
                                  ),
                                  Text(
                                    totalPanels.toString(),
                                    style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                                ],
                              ),
                              // Display individual customers for this date
                              const Divider(height: 20),
                              ...customersForDate.map((customer) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        customer.name,
                                        style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold),
                                      ),
                                      Text('Phone: ${customer.phone}', style: GoogleFonts.inter(fontSize: 14, color: Colors.white70)),
                                      Text('Panels: ${customer.panels}', style: GoogleFonts.inter(fontSize: 14, color: Colors.white70)),
                                      Text('Status: ${customer.status}', style: GoogleFonts.inter(fontSize: 14, color: Colors.white70)),
                                      if (customer.lastRemindedDate != null && customer.lastRemindedDate!.isNotEmpty)
                                        Text('Last Reminded: ${customer.lastRemindedDate}', style: GoogleFonts.inter(fontSize: 12, color: Colors.blueGrey)),
                                      Align(
                                        alignment: Alignment.bottomRight,
                                        child: IconButton(
                                          icon: const Icon(Icons.message, color: Colors.green),
                                          onPressed: () => _showWhatsAppOptions(customer),
                                        ),
                                      ),
                                      const Divider(height: 10),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToImportExport,
        child: const Icon(Icons.import_export),
        tooltip: 'Import/Export Customer Data',
      ),
    );
  }
}