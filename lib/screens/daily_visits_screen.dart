// lib/screens/daily_visits_screen.dart
import 'package:flutter/material.dart';
import 'package:hss/models/customer.dart';
import 'package:hss/services/database_helper.dart';
import 'package:hss/services/whatsapp_service.dart';
import 'package:hss/utils/helpers.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:open_app_file/open_app_file.dart'; // open_app_file package import kiya gaya hai
import 'package:hss/screens/customer_screen.dart'; // Import CustomerScreen
import 'package:hss/utils/app_constants.dart'; // Import AppConstants for statuses
import 'package:provider/provider.dart'; // Provider import kiya gaya hai
import 'package:hss/providers/app_settings_provider.dart'; // AppSettingsProvider import kiya gaya hai

class DailyVisitsScreen extends StatefulWidget {
  final Function? onVisitsStatusChanged;
  final String? selectedCity;
  final String selectedDate;

  const DailyVisitsScreen({
    super.key,
    this.onVisitsStatusChanged,
    this.selectedCity,
    required this.selectedDate,
  });

  @override
  State<DailyVisitsScreen> createState() => _DailyVisitsScreenState();
}

class _DailyVisitsScreenState extends State<DailyVisitsScreen> {
  List<Customer> _todayCustomers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTodayVisits();
  }

  @override
  void didUpdateWidget(covariant DailyVisitsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedDate != oldWidget.selectedDate || widget.selectedCity != oldWidget.selectedCity) {
      _loadTodayVisits();
    }
  }

  Future<void> _loadTodayVisits() async {
    setState(() {
      _isLoading = true;
    });
    _todayCustomers = await DatabaseHelper().getTodayVisits(widget.selectedDate, city: widget.selectedCity);
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _updateCustomerStatus(Customer customer, String newStatus) async {
    customer.status = newStatus;
    if (newStatus == 'Completed') {
      customer.lastCleanedDate = Helpers.formatDate(DateTime.now());
    }
    await DatabaseHelper().updateCustomer(customer);
    _loadTodayVisits();
    if (widget.onVisitsStatusChanged != null) {
      widget.onVisitsStatusChanged!();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Status updated to $newStatus for ${customer.name}')),
    );
  }

  Future<void> _deleteCustomer(int id) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Delete'),
          content: const Text('Are you sure you want to delete this customer?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await DatabaseHelper().deleteCustomer(id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Customer deleted!')),
      );
      _loadTodayVisits();
      if (widget.onVisitsStatusChanged != null) {
        widget.onVisitsStatusChanged!();
      }
    }
  }

  void _showWhatsAppOption(Customer customer) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.message),
                title: const Text('Send Visit Details (WhatsApp)'),
                onTap: () {
                  Navigator.pop(context);
                  WhatsAppService.sendVisitDetails(context, customer); // Use WhatsAppService
                },
              ),
              ListTile(
                leading: const Icon(Icons.phone),
                title: const Text('Make Phone Call'),
                onTap: () {
                  Navigator.pop(context);
                  WhatsAppService.makePhoneCall(customer.phone); // Use WhatsAppService
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // PDF Generation Function
  Future<void> _generatePdfReport() async {
    final pdf = pw.Document();
    final today = Helpers.formatDate(DateTime.parse(widget.selectedDate));
    final appSettings = Provider.of<AppSettingsProvider>(context, listen: false);
    final companyName = appSettings.companyName ?? 'Hassan Solar Service';
    final selectedCityName = widget.selectedCity ?? 'All Cities';

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center, // Center align everything
            children: [
              pw.Text(
                companyName,
                style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
                textAlign: pw.TextAlign.center,
              ),
              pw.Text(
                'Shine your solar panels – Increase your electricity output',
                style: const pw.TextStyle(fontSize: 12),
                textAlign: pw.TextAlign.center,
              ),
              pw.Divider(height: 25, borderStyle: pw.BorderStyle.dashed),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.center, // Center align this row
                children: [
                  pw.Text('City: $selectedCityName', style: pw.TextStyle(fontSize: 10)),
                  pw.SizedBox(width: 20),
                  pw.Text('Date: $today', style: pw.TextStyle(fontSize: 10)),
                ],
              ),
              pw.Divider(height: 25, borderStyle: pw.BorderStyle.dashed),
              pw.SizedBox(height: 10),
              pw.Text(
                'Customer Visit Details',
                style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
                textAlign: pw.TextAlign.center,
              ),
              pw.SizedBox(height: 10),
              pw.Table.fromTextArray(
                headers: ['Phone + Address', 'Labor Name', 'Panels', 'Charges', 'Signature'],
                data: _todayCustomers.map((customer) => [
                  '${customer.phone}\n${customer.address}',
                  customer.laborName ?? 'N/A',
                  customer.panels.toString(),
                  'Rs. ${customer.charges.toStringAsFixed(0)}',
                  '', // Signature column
                ]).toList(),
                border: pw.TableBorder.all(color: PdfColors.grey),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                cellStyle: const pw.TextStyle(fontSize: 9),
                columnWidths: {
                  0: const pw.FlexColumnWidth(3), // Phone + Address
                  1: const pw.FlexColumnWidth(1.5), // Labor Name
                  2: const pw.FlexColumnWidth(1), // Panels
                  3: const pw.FlexColumnWidth(1.5), // Charges
                  4: const pw.FlexColumnWidth(2), // Signature
                },
                cellAlignment: pw.Alignment.center, // Center align cells
                headerAlignment: pw.Alignment.center, // Center align headers
              ),
              pw.SizedBox(height: 30),
              pw.Text(
                'Thank you for trusting $companyName with your solar panel cleaning. If you have any feedback or issues, feel free to contact us.',
                style: const pw.TextStyle(fontSize: 10),
                textAlign: pw.TextAlign.center,
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                '"Bright Future Starts With Clean Panels"',
                style: pw.TextStyle(fontSize: 12, fontStyle: pw.FontStyle.italic),
                textAlign: pw.TextAlign.center,
              ),
              pw.Spacer(), // Push content to top
              pw.Align(
                alignment: pw.Alignment.bottomCenter,
                child: pw.Text(
                  'Generated on ${DateFormat('dd-MM-yyyy HH:mm').format(DateTime.now())}',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
                ),
              ),
            ],
          );
        },
      ),
    );

    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/daily_visits_report_$today.pdf');
    await file.writeAsBytes(await pdf.save());

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('PDF report saved to ${file.path}'),
        action: SnackBarAction(
          label: 'Open',
          onPressed: () async {
            try {
              await OpenAppFile.open(file.path);
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Could not open file: $e')),
              );
            }
          },
        ),
      ),
    );
  }

  // Function to show reschedule dialog
  Future<void> _rescheduleVisit(Customer customer) async {
    DateTime initialDate = DateTime.tryParse(customer.visitDate) ?? DateTime.now();
    String? selectedShift = customer.shift;

    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Reschedule Visit'),
          content: StatefulBuilder( // Use StatefulBuilder to update dialog content
            builder: (BuildContext context, StateSetter setState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    title: Text("New Visit Date: ${Helpers.formatDate(initialDate)}"),
                    trailing: const Icon(Icons.calendar_today),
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
                    decoration: const InputDecoration(labelText: 'Shift'),
                    value: selectedShift,
                    onChanged: (String? newValue) {
                      setState(() {
                        selectedShift = newValue;
                      });
                    },
                    items: AppConstants.shifts.map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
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
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedShift != null) {
                  customer.visitDate = Helpers.formatDate(initialDate);
                  customer.shift = selectedShift!;
                  customer.status = 'Rescheduled'; // Set status to Rescheduled
                  await DatabaseHelper().updateCustomer(customer);
                  _loadTodayVisits(); // Refresh the list
                  if (widget.onVisitsStatusChanged != null) {
                    widget.onVisitsStatusChanged!(); // Notify parent to refresh dashboard/history
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Visit rescheduled for ${customer.name} to ${customer.visitDate} (${customer.shift})')),
                  );
                  Navigator.of(context).pop();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please select a shift.')),
                  );
                }
              },
              child: const Text('Reschedule'),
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
        title: Text('Visits on ${Helpers.formatDate(DateTime.parse(widget.selectedDate))}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: _generatePdfReport,
            tooltip: 'Generate PDF Report',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _todayCustomers.isEmpty
              ? Center(
                  child: Text(
                    widget.selectedCity != null && widget.selectedCity != 'All Cities'
                        ? 'No visit history found for ${widget.selectedCity}.'
                        : 'No visit history found.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white70),
                  ),
                )
              : ListView.builder(
                  itemCount: _todayCustomers.length,
                  itemBuilder: (context, index) {
                    final customer = _todayCustomers[index];
                    return Card(
                      margin: const EdgeInsets.all(8.0),
                      elevation: 3,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              customer.name,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 5),
                            Text('Phone: ${customer.phone}'),
                            Text('Address: ${customer.address}'),
                            Text('Panels: ${customer.panels}'),
                            Text('Charges: Rs. ${customer.charges.toStringAsFixed(0)}'),
                            Text('City: ${customer.city}'),
                            Text('Shift: ${customer.shift}'),
                            Text('Supervisor: ${customer.supervisorName} (${customer.supervisorPhone})'),
                            Text('Labor Charges: Rs. ${customer.supervisorCharges.toStringAsFixed(0)}'), // Changed text
                            Text('Labor: ${customer.laborName ?? 'N/A'}'),
                            Text('Status: ${customer.status}'),
                            if (customer.comment != null && customer.comment!.isNotEmpty)
                              Text('Comment: ${customer.comment}'),
                            if (customer.lastCleanedDate != null && customer.lastCleanedDate!.isNotEmpty)
                              Text('Last Cleaned: ${customer.lastCleanedDate}'),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.bottomRight,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Direct action icons
                                  IconButton(
                                    icon: const Icon(Icons.edit, color: Colors.blue),
                                    onPressed: () async {
                                      final result = await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => CustomerScreen(customerToEdit: customer),
                                        ),
                                      );
                                      if (result == true) {
                                        _loadTodayVisits();
                                      }
                                    },
                                    tooltip: 'Edit Customer',
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () => _deleteCustomer(customer.id!),
                                    tooltip: 'Delete Customer',
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.message, color: Colors.green),
                                    onPressed: () => _showWhatsAppOption(customer),
                                    tooltip: 'WhatsApp Options',
                                  ),
                                  // Status update and Reschedule in a 3-dot menu
                                  PopupMenuButton<String>(
                                    icon: const Icon(Icons.more_vert), // 3-dot icon
                                    onSelected: (value) async {
                                      if (value == 'complete') {
                                        _updateCustomerStatus(customer, 'Completed');
                                      } else if (value == 'pending') {
                                        _updateCustomerStatus(customer, 'Pending');
                                      } else if (value == 'reschedule') {
                                        _rescheduleVisit(customer); // Call reschedule function
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      const PopupMenuItem(
                                        value: 'complete',
                                        child: Text('Mark as Completed'),
                                      ),
                                      const PopupMenuItem(
                                        value: 'pending',
                                        child: Text('Mark as Pending'),
                                      ),
                                      const PopupMenuItem(
                                        value: 'reschedule',
                                        child: Text('Reschedule Visit'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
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