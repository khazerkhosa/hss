// lib/screens/supervisor_management_screen.dart
import 'package:flutter/material.dart';
import 'package:hss/models/supervisor.dart';
import 'package:hss/services/database_helper.dart';
import 'package:hss/utils/helpers.dart'; // If you use Helpers.capitalizeEachWord

class SupervisorManagementScreen extends StatefulWidget {
  const SupervisorManagementScreen({super.key});

  @override
  State<SupervisorManagementScreen> createState() => _SupervisorManagementScreenState();
}

class _SupervisorManagementScreenState extends State<SupervisorManagementScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _chargesController = TextEditingController();

  List<Supervisor> _supervisors = [];
  bool _isLoading = true;
  Supervisor? _editingSupervisor;

  @override
  void initState() {
    super.initState();
    _loadSupervisors();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _chargesController.dispose();
    super.dispose();
  }

  Future<void> _loadSupervisors() async {
    setState(() {
      _isLoading = true;
    });
    _supervisors = await DatabaseHelper().getSupervisors();
    setState(() {
      _isLoading = false;
    });
  }

  void _clearForm() {
    _nameController.clear();
    _phoneController.clear();
    _chargesController.clear();
    setState(() {
      _editingSupervisor = null;
    });
  }

  Future<void> _addEditSupervisor() async {
    if (_nameController.text.isEmpty ||
        _phoneController.text.isEmpty ||
        _chargesController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields.')),
      );
      return;
    }

    final String name = Helpers.capitalizeEachWord(_nameController.text.trim());
    final String phone = _phoneController.text.trim();
    final double charges = double.tryParse(_chargesController.text.trim()) ?? 0.0;

    if (charges <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Charges must be a positive number.')),
      );
      return;
    }

    final newSupervisor = Supervisor(
      id: _editingSupervisor?.id,
      name: name,
      phone: phone,
      charges: charges,
    );

    if (_editingSupervisor == null) {
      await DatabaseHelper().insertSupervisor(newSupervisor);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name added as a supervisor!')),
      );
    } else {
      await DatabaseHelper().updateSupervisor(newSupervisor);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name updated!')),
      );
    }

    _clearForm();
    _loadSupervisors();
    Navigator.of(context).pop(); // Close the dialog/bottom sheet
  }

  Future<void> _deleteSupervisor(int id, String name) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Delete'),
          content: Text('Are you sure you want to delete supervisor "$name"?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await DatabaseHelper().deleteSupervisor(id);
      _loadSupervisors();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name deleted!')),
      );
    }
  }

  void _showAddEditSupervisorSheet({Supervisor? supervisor}) {
    if (supervisor != null) {
      _editingSupervisor = supervisor;
      _nameController.text = supervisor.name;
      _phoneController.text = supervisor.phone;
      _chargesController.text = supervisor.charges.toString();
    } else {
      _clearForm();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            top: 20,
            left: 20,
            right: 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  supervisor == null ? 'Add New Supervisor' : 'Edit Supervisor',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Phone',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _chargesController,
                  decoration: const InputDecoration(
                    labelText: 'Charges (Rs.)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _addEditSupervisor,
                  child: Text(supervisor == null ? 'Add Supervisor' : 'Update Supervisor'),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Supervisors'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _supervisors.isEmpty
              ? const Center(child: Text('No supervisors added yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: _supervisors.length,
                  itemBuilder: (context, index) {
                    final supervisor = _supervisors[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8.0),
                      elevation: 3,
                      child: ListTile(
                        title: Text(
                          supervisor.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                            'Phone: ${supervisor.phone}\nCharges: Rs. ${supervisor.charges.toStringAsFixed(0)}'),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () => _showAddEditSupervisorSheet(supervisor: supervisor),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteSupervisor(supervisor.id!, supervisor.name),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditSupervisorSheet(),
        child: const Icon(Icons.add),
      ),
    );
  }
}