// lib/screens/customer_screen.dart
import 'package:flutter/material.dart';
import 'package:hss/models/customer.dart';
import 'package:hss/models/supervisor.dart';
import 'package:hss/services/database_helper.dart';
import 'package:hss/services/whatsapp_service.dart';
import 'package:hss/utils/app_constants.dart';
import 'package:hss/utils/helpers.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart'; // Google Fonts import karein
import 'package:hss/screens/customer_import_export_screen.dart'; // Import the import/export screen

class CustomerScreen extends StatefulWidget {
  final Customer? customerToEdit; // Optional parameter for editing

  const CustomerScreen({super.key, this.customerToEdit}); // Constructor updated

  @override
  State<CustomerScreen> createState() => _CustomerScreenState();
}

class _CustomerScreenState extends State<CustomerScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _panelsController = TextEditingController();
  final TextEditingController _chargesController = TextEditingController();
  final TextEditingController _supervisorChargesController = TextEditingController(); // Supervisor charges input
  final TextEditingController _laborNameController = TextEditingController();
  final TextEditingController _commentController = TextEditingController(); // Comment input

  String? _selectedCity;
  DateTime _selectedVisitDate = DateTime.now();
  String? _selectedShift;
  Supervisor? _selectedSupervisor; // For dropdown
  List<Supervisor> _supervisors = [];
  List<String> _cities = [];
  String? _selectedStatus; // For customer status

  Customer? _editingCustomer; // To hold the customer being edited

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    if (widget.customerToEdit != null) {
      _editingCustomer = widget.customerToEdit;
      _populateFields(_editingCustomer!);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _panelsController.dispose();
    _chargesController.dispose();
    _supervisorChargesController.dispose();
    _laborNameController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    _supervisors = await DatabaseHelper().getSupervisors();
    _cities = await DatabaseHelper().getCities();

    setState(() {
      // Set initial values for dropdowns if editing
      if (_editingCustomer != null) {
        _selectedCity = _editingCustomer!.city;
        _selectedShift = _editingCustomer!.shift;
        _selectedStatus = _editingCustomer!.status;
        _selectedSupervisor = _supervisors.firstWhereOrNull(
          (s) => s.name == _editingCustomer!.supervisorName && s.phone == _editingCustomer!.supervisorPhone,
        );
      } else {
        // Set default values for new customer
        _selectedCity = _cities.isNotEmpty ? _cities.first : null;
        _selectedShift = AppConstants.shifts.first;
        _selectedStatus = 'Scheduled'; // Default status for new customer
      }
    });
  }

  void _populateFields(Customer customer) {
    _nameController.text = customer.name;
    _phoneController.text = customer.phone;
    _addressController.text = customer.address;
    _panelsController.text = customer.panels.toString();
    _chargesController.text = customer.charges.toString();
    _supervisorChargesController.text = customer.supervisorCharges.toString();
    _laborNameController.text = customer.laborName ?? '';
    _commentController.text = customer.comment ?? '';
    _selectedVisitDate = DateTime.parse(customer.visitDate);
  }

  Future<void> _selectVisitDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedVisitDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedVisitDate) {
      setState(() {
        _selectedVisitDate = picked;
      });
    }
  }

  Future<void> _saveCustomer() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedCity == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a city.')),
        );
        return;
      }
      if (_selectedShift == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a shift.')),
        );
        return;
      }
      if (_selectedSupervisor == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a supervisor.')),
        );
        return;
      }
      if (_selectedStatus == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a status.')),
        );
        return;
      }

      final customer = Customer(
        id: _editingCustomer?.id,
        name: _nameController.text,
        phone: _phoneController.text,
        address: _addressController.text,
        panels: int.parse(_panelsController.text),
        charges: double.parse(_chargesController.text),
        city: _selectedCity!,
        visitDate: Helpers.formatDate(_selectedVisitDate),
        shift: _selectedShift!,
        supervisorName: _selectedSupervisor!.name,
        supervisorPhone: _selectedSupervisor!.phone,
        supervisorCharges: double.parse(_supervisorChargesController.text),
        laborName: _laborNameController.text.isEmpty ? null : _laborNameController.text,
        status: _selectedStatus!,
        comment: _commentController.text.isEmpty ? null : _commentController.text,
        lastCleanedDate: _editingCustomer?.lastCleanedDate, // Preserve existing lastCleanedDate
        lastRemindedDate: _editingCustomer?.lastRemindedDate, // Preserve existing lastRemindedDate
      );

      if (_editingCustomer == null) {
        await DatabaseHelper().insertCustomer(customer);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Customer added successfully!')),
        );
        // Optionally send WhatsApp welcome message
        // WhatsAppService.sendMessage(customer.phone, "Welcome to Hassan Solar Service! Your visit is scheduled for ${customer.visitDate}.");
      } else {
        await DatabaseHelper().updateCustomer(customer);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Customer updated successfully!')),
        );
      }
      Navigator.pop(context, true); // Go back and signal success
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editingCustomer == null ? 'Add New Customer' : 'Edit Customer'),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CustomerImportExportScreen()),
              ).then((result) {
                // Agar import/export screen se wapas aaye aur data change hua ho
                if (result == true) {
                  _loadInitialData(); // Refresh data if needed
                }
              });
            },
            tooltip: 'Import/Export Customers',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Customer Name',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter customer name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                ),
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(
                  labelText: 'Address',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _panelsController,
                decoration: const InputDecoration(
                  labelText: 'Number of Panels',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty || int.tryParse(value) == null) {
                    return 'Please enter valid number of panels';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _chargesController,
                decoration: const InputDecoration(
                  labelText: 'Charges (Rs.)',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty || double.tryParse(value) == null) {
                    return 'Please enter valid charges';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'City',
                ),
                value: _selectedCity,
                hint: const Text('Select City'),
                onChanged: (String? newValue) {
                  setState(() {
                    _selectedCity = newValue;
                  });
                },
                items: _cities.map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select a city';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              ListTile(
                title: Text("Visit Date: ${Helpers.formatDate(_selectedVisitDate)}"),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => _selectVisitDate(context),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Shift',
                ),
                value: _selectedShift,
                hint: const Text('Select Shift'),
                onChanged: (String? newValue) {
                  setState(() {
                    _selectedShift = newValue;
                  });
                },
                items: AppConstants.shifts.map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select a shift';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<Supervisor>(
                decoration: const InputDecoration(
                  labelText: 'Supervisor',
                ),
                value: _selectedSupervisor,
                hint: const Text('Select Supervisor'),
                onChanged: (Supervisor? newValue) {
                  setState(() {
                    _selectedSupervisor = newValue;
                    if (newValue != null) {
                      // Automatically set supervisor charges if supervisor is selected
                      // Assuming supervisor charges are fixed per supervisor, or you can fetch from DB
                      // For now, let's assume it's part of the supervisor object if you had it.
                      // Since supervisor.charges was removed, we'll need to manually input or link it.
                      // For this update, we'll keep it as a manual input.
                    }
                  });
                },
                items: _supervisors.map<DropdownMenuItem<Supervisor>>((Supervisor supervisor) {
                  return DropdownMenuItem<Supervisor>(
                    value: supervisor,
                    child: Text('${supervisor.name} (${supervisor.phone})'),
                  );
                }).toList(),
                validator: (value) {
                  if (value == null) {
                    return 'Please select a supervisor';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _supervisorChargesController,
                decoration: const InputDecoration(
                  labelText: 'Labor Charges (Rs.)', // Changed label
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty || double.tryParse(value) == null) {
                    return 'Please enter valid labor charges'; // Changed validation message
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Labor Name (Optional)
              TextFormField(
                controller: _laborNameController,
                decoration: const InputDecoration(
                  labelText: 'Labor Name (Optional)',
                ),
              ),
              const SizedBox(height: 16),

              // Status Dropdown
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Status',
                ),
                value: _selectedStatus,
                hint: const Text('Select Status'),
                onChanged: (String? newValue) {
                  setState(() {
                    _selectedStatus = newValue;
                  });
                },
                items: AppConstants.statuses.map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select a status';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Comment (Optional)
              TextFormField(
                controller: _commentController,
                decoration: const InputDecoration(
                  labelText: 'Comment (Optional)',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 20),

              // Save Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _saveCustomer,
                  icon: Icon(_editingCustomer == null ? Icons.save : Icons.update),
                  label: Text(_editingCustomer == null ? 'Save Customer' : 'Update Customer'),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// Extension to find first element or return null
extension IterableExtension<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T element) test) {
    for (T element in this) {
      if (test(element)) {
        return element;
      }
    }
    return null;
  }
}