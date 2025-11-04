// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hss/services/database_helper.dart'; // For database operations
import 'package:hss/providers/app_settings_provider.dart'; // Import AppSettingsProvider
import 'package:provider/provider.dart'; // Import Provider
import 'package:hss/models/supervisor.dart'; // Supervisor model import kiya gaya hai
import 'package:hss/utils/helpers.dart'; // Helpers class for capitalizeEachWord

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _companyNameController = TextEditingController(); // Controller for company name
  final TextEditingController _supervisorNameController = TextEditingController(); // Supervisor name controller
  final TextEditingController _supervisorPhoneController = TextEditingController(); // Supervisor phone controller

  List<String> _cities = [];
  List<Supervisor> _supervisors = []; // Supervisors list
  bool _isLoadingCities = true;
  bool _isLoadingSupervisors = true;
  Supervisor? _editingSupervisor; // To hold the supervisor being edited

  @override
  void initState() {
    super.initState();
    _loadCities();
    _loadSupervisors();
    // Load current company name into controller
    _companyNameController.text = Provider.of<AppSettingsProvider>(context, listen: false).companyName ?? '';
  }

  @override
  void dispose() {
    _cityController.dispose();
    _companyNameController.dispose();
    _supervisorNameController.dispose();
    _supervisorPhoneController.dispose();
    super.dispose();
  }

  Future<void> _loadCities() async {
    setState(() {
      _isLoadingCities = true;
    });
    _cities = await DatabaseHelper().getCities();
    setState(() {
      _isLoadingCities = false;
    });
  }

  Future<void> _addCity() async {
    String cityName = _cityController.text.trim();
    if (cityName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('City name cannot be empty.')),
      );
      return;
    }
    // Capitalize each word for consistent storage
    cityName = Helpers.capitalizeEachWord(cityName);
    await DatabaseHelper().insertCity(cityName);
    _cityController.clear();
    _loadCities(); // Refresh list
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$cityName added successfully!')),
    );
  }

  Future<void> _deleteCity(String cityName) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Delete'),
          content: Text('Are you sure you want to delete "$cityName"?'),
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
      await DatabaseHelper().deleteCity(cityName);
      _loadCities(); // Refresh list
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$cityName deleted successfully!')),
      );
    }
  }

  Future<void> _saveCompanyName() async {
    final appSettings = Provider.of<AppSettingsProvider>(context, listen: false);
    if (_companyNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Company name cannot be empty.')),
      );
      return;
    }
    await appSettings.setCompanyName(_companyNameController.text.trim());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Company name updated successfully!')),
    );
  }

  // Supervisor Management Functions
  Future<void> _loadSupervisors() async {
    setState(() {
      _isLoadingSupervisors = true;
    });
    _supervisors = await DatabaseHelper().getSupervisors();
    setState(() {
      _isLoadingSupervisors = false;
    });
  }

  void _clearSupervisorForm() {
    _supervisorNameController.clear();
    _supervisorPhoneController.clear();
    setState(() {
      _editingSupervisor = null;
    });
  }

  Future<void> _addOrUpdateSupervisor() async {
    String name = _supervisorNameController.text.trim();
    String phone = _supervisorPhoneController.text.trim();

    if (name.isEmpty || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Supervisor name and phone cannot be empty.')),
      );
      return;
    }

    name = Helpers.capitalizeEachWord(name); // Capitalize name

    final newSupervisor = Supervisor(
      id: _editingSupervisor?.id,
      name: name,
      phone: phone,
    );

    if (_editingSupervisor == null) {
      await DatabaseHelper().insertSupervisor(newSupervisor);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name added as a supervisor!')),
      );
    } else {
      await DatabaseHelper().updateSupervisor(newSupervisor);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name updated successfully!')),
      );
    }

    _clearSupervisorForm();
    _loadSupervisors(); // Refresh supervisor list
  }

  void _editSupervisor(Supervisor supervisor) {
    setState(() {
      _editingSupervisor = supervisor;
      _supervisorNameController.text = supervisor.name;
      _supervisorPhoneController.text = supervisor.phone;
    });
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
      _loadSupervisors(); // Refresh list
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name deleted successfully!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // final appSettings = Provider.of<AppSettingsProvider>(context); // Ab iski zaroorat nahin hai yahan

    return Scaffold(
      appBar: AppBar(
        title: Text('Settings', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
        actions: const [
          // 'Reset Demo Mode' button hata diya gaya hai
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Company Name Setting
            Card(
              margin: const EdgeInsets.symmetric(vertical: 10),
              elevation: 5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Company Name',
                      style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _companyNameController,
                      decoration: InputDecoration(
                        labelText: 'Enter Company Name',
                        hintText: 'e.g., Hassan Solar Service',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.1),
                        labelStyle: GoogleFonts.inter(color: Colors.white70),
                        hintStyle: GoogleFonts.inter(color: Colors.white54),
                      ),
                      style: GoogleFonts.inter(color: Colors.white),
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _saveCompanyName,
                        icon: const Icon(Icons.save),
                        label: Text('Save Company Name', style: GoogleFonts.inter()),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // City Management
            Card(
              margin: const EdgeInsets.symmetric(vertical: 10),
              elevation: 5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Manage Cities',
                      style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _cityController,
                            decoration: InputDecoration(
                              labelText: 'Add New City',
                              hintText: 'e.g., Lahore',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.1),
                              labelStyle: GoogleFonts.inter(color: Colors.white70),
                              hintStyle: GoogleFonts.inter(color: Colors.white54),
                            ),
                            style: GoogleFonts.inter(color: Colors.white),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: _addCity,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          ),
                          child: const Icon(Icons.add),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Existing Cities:',
                      style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white70),
                    ),
                    _isLoadingCities
                        ? const Center(child: CircularProgressIndicator())
                        : _cities.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.only(top: 10.0),
                                child: Text(
                                  'No cities added yet.',
                                  style: GoogleFonts.inter(color: Colors.white54),
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _cities.length,
                                itemBuilder: (context, index) {
                                  final city = _cities[index];
                                  if (city == 'All Cities') return const SizedBox.shrink(); // Hide 'All Cities' from deletion list
                                  return ListTile(
                                    title: Text(city, style: GoogleFonts.inter(color: Colors.white)),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.delete, color: Colors.red),
                                      onPressed: () => _deleteCity(city),
                                    ),
                                  );
                                },
                              ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Supervisor Management Section
            Card(
              margin: const EdgeInsets.symmetric(vertical: 10),
              elevation: 5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Manage Supervisors',
                      style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _supervisorNameController,
                      decoration: InputDecoration(
                        labelText: 'Supervisor Name',
                        hintText: 'e.g., Ali Khan',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.1),
                        labelStyle: GoogleFonts.inter(color: Colors.white70),
                        hintStyle: GoogleFonts.inter(color: Colors.white54),
                      ),
                      style: GoogleFonts.inter(color: Colors.white),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _supervisorPhoneController,
                      decoration: InputDecoration(
                        labelText: 'Supervisor Phone',
                        hintText: 'e.g., 03001234567',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.1),
                        labelStyle: GoogleFonts.inter(color: Colors.white70),
                        hintStyle: GoogleFonts.inter(color: Colors.white54),
                      ),
                      keyboardType: TextInputType.phone,
                      style: GoogleFonts.inter(color: Colors.white),
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _addOrUpdateSupervisor,
                        icon: Icon(_editingSupervisor == null ? Icons.person_add : Icons.update),
                        label: Text(_editingSupervisor == null ? 'Add Supervisor' : 'Update Supervisor', style: GoogleFonts.inter()),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _editingSupervisor == null ? Colors.green : Colors.orange,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    if (_editingSupervisor != null) // Show cancel button only when editing
                      Padding(
                        padding: const EdgeInsets.only(top: 10.0),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _clearSupervisorForm,
                            icon: const Icon(Icons.cancel),
                            label: Text('Cancel Edit', style: GoogleFonts.inter()),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    Text(
                      'Existing Supervisors:',
                      style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white70),
                    ),
                    _isLoadingSupervisors
                        ? const Center(child: CircularProgressIndicator())
                        : _supervisors.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.only(top: 10.0),
                                child: Text(
                                  'No supervisors added yet.',
                                  style: GoogleFonts.inter(color: Colors.white54),
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _supervisors.length,
                                itemBuilder: (context, index) {
                                  final supervisor = _supervisors[index];
                                  return ListTile(
                                    title: Text(supervisor.name, style: GoogleFonts.inter(color: Colors.white)),
                                    subtitle: Text('Phone: ${supervisor.phone}', style: GoogleFonts.inter(color: Colors.white70)),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.edit, color: Colors.blue),
                                          onPressed: () => _editSupervisor(supervisor),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete, color: Colors.red),
                                          onPressed: () => _deleteSupervisor(supervisor.id!, supervisor.name),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}