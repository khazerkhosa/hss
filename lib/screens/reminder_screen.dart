// lib/screens/reminder_screen.dart
import 'package:flutter/material.dart';
import 'package:hss/models/customer.dart';
import 'package:hss/services/database_helper.dart';
import 'package:hss/services/whatsapp_service.dart';
import 'package:hss/utils/helpers.dart';
import 'package:hss/utils/app_constants.dart'; // For shifts
import 'package:google_fonts/google_fonts.dart';

class ReminderScreen extends StatefulWidget {
  const ReminderScreen({super.key});

  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen> {
  List<Customer> _customersNeedingReminders = [];
  bool _isLoading = true;
  TextEditingController _searchController = TextEditingController();
  bool _isSearching = false; // State to control search bar visibility

  @override
  void initState() {
    super.initState();
    _loadCustomersForReminders();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  _onSearchChanged() {
    _loadCustomersForReminders(searchQuery: _searchController.text);
  }

  Future<void> _loadCustomersForReminders({String? searchQuery}) async {
    setState(() {
      _isLoading = true;
    });
    List<Customer> allCustomers = await DatabaseHelper().getCustomersForReminders();

    if (searchQuery != null && searchQuery.isNotEmpty) {
      allCustomers = allCustomers.where((customer) {
        final nameLower = customer.name.toLowerCase();
        final phoneLower = customer.phone.toLowerCase();
        final searchLower = searchQuery.toLowerCase();
        return nameLower.contains(searchLower) || phoneLower.contains(searchLower);
      }).toList();
    }

    setState(() {
      _customersNeedingReminders = allCustomers;
      _isLoading = false;
    });
  }

  void _sendReminder(Customer customer) async {
    String lastCleanedDate = customer.lastCleanedDate ?? "N/A"; // Fallback if null
    final String message =
        'Assalamualaikum!\n\n'
        'Aap ne ($lastCleanedDate) ko apne solar panels ki cleaning Hassan Solar Service se karwai thi.\n'
        'Agar ab dobara cleaning ki zarurat mehsoos kar rahe hain to barah-e-karam hamein inform kar dein, taake hum aap ke liye new visit date schedule kar saken.\n\n'
        'Stay bright with Hassan Solar Service.\n'
        'Thank you for trusting us!';

    try {
      await WhatsAppService.sendMessage(customer.phone, message);
      // Update customer status to 'Reminded' and set lastRemindedDate
      // Customer remains in reminder list until a new visit is scheduled
      customer.lastRemindedDate = Helpers.formatDate(DateTime.now());
      customer.status = 'Reminded'; // Mark as reminded
      await DatabaseHelper().updateCustomer(customer);
      _loadCustomersForReminders(searchQuery: _searchController.text); // Refresh the list after sending reminder
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reminder sent to ${customer.name} via WhatsApp!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send WhatsApp reminder: ${e.toString()}')),
      );
    }
  }

  Future<void> _scheduleNewVisit(Customer customer) async {
    DateTime initialDate = DateTime.tryParse(customer.visitDate) ?? DateTime.now();
    String? selectedShift = customer.shift;

    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Schedule New Visit'),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    title: Text("New Visit Date: ${Helpers.formatDate(initialDate)}", style: GoogleFonts.inter(color: Colors.white)),
                    trailing: const Icon(Icons.calendar_today, color: Colors.white70),
                    onTap: () async {
                      final DateTime? picked = await showDatePicker(
                        context: context,
                        initialDate: initialDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2101),
                      );
                      if (picked != null && picked != initialDate) {
                        setState(() {
                          initialDate = picked;
                        });
                      }
                    },
                  ),
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'Shift',
                      labelStyle: GoogleFonts.inter(color: Colors.white70),
                    ),
                    value: selectedShift,
                    hint: Text('Select Shift', style: GoogleFonts.inter(color: Colors.white54)),
                    onChanged: (String? newValue) {
                      setState(() {
                        selectedShift = newValue;
                      });
                    },
                    items: AppConstants.shifts.map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value, style: GoogleFonts.inter(color: Colors.white)),
                      );
                    }).toList(),
                    dropdownColor: const Color(0xFF2E2E2E), // Dark background for dropdown
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text('Cancel', style: GoogleFonts.inter(color: Colors.red)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedShift != null) {
                  customer.visitDate = Helpers.formatDate(initialDate);
                  customer.shift = selectedShift!;
                  customer.status = 'Scheduled'; // Set status to Scheduled
                  // Clear lastRemindedDate as a new visit is scheduled
                  customer.lastRemindedDate = null;
                  await DatabaseHelper().updateCustomer(customer);
                  _loadCustomersForReminders(searchQuery: _searchController.text); // Refresh the list
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('New visit scheduled for ${customer.name} on ${customer.visitDate} (${customer.shift})')),
                  );
                  Navigator.of(context).pop();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please select a shift.')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
              child: const Text('Schedule'),
            ),
          ],
        );
      },
    );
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
            : Text('Reminders', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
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
          : _customersNeedingReminders.isEmpty
              ? Center(
                  child: Text(
                    'No customers need reminders at the moment.',
                    style: GoogleFonts.inter(fontSize: 16, color: Colors.white70),
                  ),
                )
              : ListView.builder(
                  itemCount: _customersNeedingReminders.length,
                  itemBuilder: (context, index) {
                    final customer = _customersNeedingReminders[index];
                    return Card(
                      margin: const EdgeInsets.all(8.0),
                      elevation: 3,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      color: const Color(0xFF2E2E2E), // Match dashboard tile background
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              customer.name,
                              style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                            const SizedBox(height: 5),
                            Text('Phone: ${customer.phone}', style: GoogleFonts.inter(color: Colors.white70)),
                            Text('Last Cleaned: ${customer.lastCleanedDate ?? "N/A"}', style: GoogleFonts.inter(color: Colors.white70)),
                            Text('Current Status: ${customer.status}', style: GoogleFonts.inter(color: Colors.white70)),
                            if (customer.lastRemindedDate != null && customer.lastRemindedDate!.isNotEmpty)
                              Text('Last Reminded: ${customer.lastRemindedDate}', style: GoogleFonts.inter(fontSize: 12, color: Colors.blueGrey)),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: () => _sendReminder(customer),
                                  icon: const Icon(Icons.send, size: 18), // Smaller icon
                                  label: Text('WhatsApp Reminder', style: GoogleFonts.inter(fontSize: 14)), // Smaller font
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), // Smaller padding
                                  ),
                                ),
                                const SizedBox(width: 10),
                                ElevatedButton.icon(
                                  onPressed: () => _scheduleNewVisit(customer),
                                  icon: const Icon(Icons.calendar_month, size: 18), // Smaller icon
                                  label: Text('Schedule New Visit', style: GoogleFonts.inter(fontSize: 14)), // Smaller font
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blue,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), // Smaller padding
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}