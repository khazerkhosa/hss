// lib/screens/city_management_screen.dart
import 'package:flutter/material.dart';
import 'package:hss/services/database_helper.dart'; // Ensure this is correctly imported
import 'package:hss/utils/helpers.dart'; // If you use Helpers.capitalizeEachWord

class CityManagementScreen extends StatefulWidget {
  const CityManagementScreen({super.key});

  @override
  State<CityManagementScreen> createState() => _CityManagementScreenState();
}

class _CityManagementScreenState extends State<CityManagementScreen> {
  final TextEditingController _cityController = TextEditingController();
  List<String> _cities = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCities();
  }

  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _loadCities() async {
    setState(() {
      _isLoading = true;
    });
    _cities = await DatabaseHelper().getCities();
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _addCity() async {
    String cityName = _cityController.text.trim();
    if (cityName.isNotEmpty) {
      // Capitalize each word for consistent storage
      cityName = Helpers.capitalizeEachWord(cityName);
      await DatabaseHelper().insertCity(cityName);
      _cityController.clear();
      _loadCities(); // Refresh the list
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$cityName added!')),
      );
    }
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
      _loadCities(); // Refresh the list
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$cityName deleted!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Cities'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: <Widget>[
            TextField(
              controller: _cityController,
              decoration: InputDecoration(
                labelText: 'New City Name',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: _addCity,
                ),
              ),
              onSubmitted: (_) => _addCity(), // Allow adding on pressing enter
            ),
            const SizedBox(height: 20),
            const Text(
              'Existing Cities:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            _isLoading
                ? const CircularProgressIndicator()
                : _cities.isEmpty
                    ? const Text('No cities added yet.')
                    : Expanded(
                        child: ListView.builder(
                          itemCount: _cities.length,
                          itemBuilder: (context, index) {
                            final city = _cities[index];
                            return ListTile(
                              title: Text(city),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _deleteCity(city),
                              ),
                            );
                          },
                        ),
                      ),
          ],
        ),
      ),
    );
  }
}