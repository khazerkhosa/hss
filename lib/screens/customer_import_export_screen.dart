// lib/screens/customer_import_export_screen.dart
import 'package:flutter/material.dart';
import 'package:hss/models/customer.dart';
import 'package:hss/services/database_helper.dart';
import 'package:hss/services/excel_service.dart'; // Import ExcelService
import 'package:google_fonts/google_fonts.dart';

class CustomerImportExportScreen extends StatefulWidget {
  const CustomerImportExportScreen({super.key});

  @override
  State<CustomerImportExportScreen> createState() => _CustomerImportExportScreenState();
}

class _CustomerImportExportScreenState extends State<CustomerImportExportScreen> {
  bool _isLoading = false;

  Future<void> _exportCustomers() async {
    setState(() {
      _isLoading = true;
    });
    try {
      List<Customer> customers = await DatabaseHelper().getCustomers();
      String? filePath = await ExcelService.exportCustomersToExcel(customers);
      if (filePath != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Customers exported to: $filePath'),
            action: SnackBarAction(
              label: 'Open',
              onPressed: () {
                ExcelService.openFile(filePath);
              },
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to export customers.')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error exporting customers: ${e.toString()}')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _importCustomers() async {
    setState(() {
      _isLoading = true;
    });
    try {
      List<Customer> importedCustomers = await ExcelService.importCustomersFromExcel();
      if (importedCustomers.isNotEmpty) {
        for (var customer in importedCustomers) {
          await DatabaseHelper().insertCustomer(customer);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${importedCustomers.length} customers imported successfully!')),
        );
        Navigator.pop(context, true); // Pop with true to indicate data change
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No customers imported or file was empty.')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error importing customers: ${e.toString()}')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Import/Export Customers', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Manage your customer data by importing from or exporting to Excel files.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 16, color: Colors.white70),
              ),
              const SizedBox(height: 40),
              _isLoading
                  ? const CircularProgressIndicator()
                  : Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _exportCustomers,
                            icon: const Icon(Icons.download),
                            label: Text('Export Customers to Excel', style: GoogleFonts.inter()),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _importCustomers,
                            icon: const Icon(Icons.upload),
                            label: Text('Import Customers from Excel', style: GoogleFonts.inter()),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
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
}