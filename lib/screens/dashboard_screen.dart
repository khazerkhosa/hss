// lib/screens/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:hss/widgets/dashboard_tile.dart';
import 'package:hss/screens/settings_screen.dart';
import 'package:hss/screens/customer_screen.dart';
import 'package:hss/screens/expense_screen.dart';
import 'package:hss/screens/finance_screen.dart';
import 'package:hss/screens/visit_history_screen.dart';
import 'package:hss/screens/daily_visits_screen.dart';
import 'package:hss/screens/reminder_screen.dart';

import 'package:hss/services/database_helper.dart';
import 'package:hss/utils/helpers.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart'; // Import Provider
import 'package:hss/providers/app_settings_provider.dart'; // Import AppSettingsProvider


class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? _selectedCity;
  List<String> _cities = [];
  int _totalCustomersCount = 0;
  int _todayVisitsCount = 0;
  int _todayPanelsCount = 0;
  int _totalVisitsHistoryCount = 0;
  int _totalPanelsHistoryCount = 0;
  int _customersNeedingRemindersCount = 0;
  double _totalExpensesAmount = 0.0;
  double _totalIncomeAmount = 0.0;
  double _dailyIncome = 0.0;
  double _dailyExpenses = 0.0;
  double _dailySupervisorCharges = 0.0;
  double _dailyNetIncome = 0.0;

  bool _isLoadingDashboard = true;
  bool _showFinancialFigures = false; // State for toggling financial figures visibility (hidden by default)


  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    print('Dashboard: _loadDashboardData started');
    setState(() {
      _isLoadingDashboard = true;
    });

    try {
      // Load cities
      List<String> fetchedCities = await DatabaseHelper().getCities();
      setState(() {
        _cities = ['All Cities', ...fetchedCities];
        if (_selectedCity == null || !_cities.contains(_selectedCity)) {
          _selectedCity = _cities.first;
        }
      });
      print('Dashboard: Cities loaded: $_cities, selected: $_selectedCity');


      final todayDate = Helpers.formatDate(DateTime.now());

      // Fetch all counts for tiles
      _totalCustomersCount = await DatabaseHelper().getCustomersCount(city: _selectedCity);
      _todayVisitsCount = await DatabaseHelper().getTodayVisitsCount(todayDate, city: _selectedCity);
      _todayPanelsCount = await DatabaseHelper().getTodayPanelsCount(todayDate, city: _selectedCity);
      _totalVisitsHistoryCount = await DatabaseHelper().getTotalVisitsHistoryCount(city: _selectedCity);
      _totalPanelsHistoryCount = await DatabaseHelper().getTotalPanelsHistoryCount(city: _selectedCity);
      _customersNeedingRemindersCount = await DatabaseHelper().getCustomersForRemindersCount();
      _totalExpensesAmount = await DatabaseHelper().getTotalExpenses();
      _totalIncomeAmount = await DatabaseHelper().getTotalIncome();
      print('Dashboard: Tile counts fetched successfully.');

      // Fetch daily finance data for the bottom summary
      _dailyIncome = await DatabaseHelper().getTodayIncome(todayDate);
      _dailyExpenses = await DatabaseHelper().getTodayExpenses(todayDate);
      _dailySupervisorCharges = await DatabaseHelper().getTodaySupervisorCharges(todayDate);
      _dailyNetIncome = _dailyIncome - (_dailyExpenses + _dailySupervisorCharges);
      print('Dashboard: Daily finance data fetched successfully.');

      // Customer count change hone par lock status update karein
      final appSettings = Provider.of<AppSettingsProvider>(context, listen: false);
      await appSettings.updateLockStatusBasedOnCustomerCount();

    } catch (e) {
      print('Dashboard: Error loading data: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load dashboard data: ${e.toString()}')),
      );
    } finally {
      setState(() {
        _isLoadingDashboard = false;
      });
      print('Dashboard: _loadDashboardData finished, _isLoadingDashboard set to false.');
    }
  }

  // Function to show city selection dialog
  Future<void> _showCitySelectionDialog() async {
    String? tempSelectedCity = _selectedCity;

    await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select City'),
          content: DropdownButtonFormField<String>(
            value: tempSelectedCity,
            decoration: const InputDecoration(
              labelText: 'City',
              border: OutlineInputBorder(),
            ),
            items: _cities.map((String city) {
              return DropdownMenuItem<String>(
                value: city,
                child: Text(city),
              );
            }).toList(),
            onChanged: (String? newValue) {
              tempSelectedCity = newValue;
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _selectedCity = tempSelectedCity;
                  _loadDashboardData(); // Reload dashboard data with new city
                });
                Navigator.pop(context);
              },
              child: const Text('Select'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Access company name from provider
    final appSettings = Provider.of<AppSettingsProvider>(context);
    final companyName = appSettings.companyName ?? 'Hassan Solar Service'; // Fallback

    // Define light and dark shadows for the neumorphic effect for the summary card
    final Color shadowColorDark = Colors.black.withOpacity(0.5);
    final Color shadowColorLight = Colors.white.withOpacity(0.05); // Reduced opacity for lighter shadow

    // Define the background color for the summary card, slightly different from scaffold for depth
    final Color tileBackgroundColor = const Color(0xFF2E2E2E); // Consistent dark background for tiles

    return Scaffold(
      appBar: AppBar(
        title: Text(
          companyName, // Use dynamic company name
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              ).then((_) async { // Async added here
                await _loadDashboardData(); // Refresh data and update lock status
              });
            },
          ),
        ],
      ),
      body: _isLoadingDashboard
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : SingleChildScrollView( // Tiles ko scrollable banane ke liye SingleChildScrollView
              padding: const EdgeInsets.all(16.0),
              child: Column( // Tiles ko ek column mein arrange karne ke liye Column
                children: [
                  // City Selection (Centered with Edit Icon)
                  Center( // Center the city box
                    child: GestureDetector(
                      onTap: _showCitySelectionDialog,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 25.0, vertical: 15.0), // Adjusted padding
                        decoration: BoxDecoration(
                          color: tileBackgroundColor, // Dark background for neumorphism
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [
                            BoxShadow(
                              color: shadowColorDark,
                              offset: const Offset(4, 4),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                            BoxShadow(
                              color: shadowColorLight,
                              offset: const Offset(-4, -4),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: Text(
                          _selectedCity ?? 'All Cities', // Just the city name
                          style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Dashboard Tiles (Ab GridView ki bajaye Column mein)
                  // Har tile ko ek alag line mein show karne ke liye
                  DashboardTile(
                    title: 'Add Customer',
                    icon: Icons.person_add,
                    iconBackgroundColor: const Color(0xFF4CAF50), // Green
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const CustomerScreen()),
                      ).then((_) async {
                        await _loadDashboardData(); // Refresh data and update lock status
                      });
                    },
                    countText: 'Total Customers: $_totalCustomersCount', // Total Customers
                  ),
                  const SizedBox(height: 16), // Tiles ke beech space
                  DashboardTile(
                    title: 'Today Visits',
                    icon: Icons.today,
                    iconBackgroundColor: const Color(0xFF3F51B5), // Indigo
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => DailyVisitsScreen(
                          onVisitsStatusChanged: _loadDashboardData,
                          selectedCity: _selectedCity,
                          selectedDate: Helpers.formatDate(DateTime.now()), // Pass today's date
                        )),
                      ).then((_) async {
                        await _loadDashboardData(); // Refresh data and update lock status
                      });
                    },
                    countText: 'Visits: $_todayVisitsCount\nPanels: $_todayPanelsCount', // Today's Visits & Panels
                  ),
                  const SizedBox(height: 16), // Tiles ke beech space
                  DashboardTile(
                    title: 'Visit History',
                    icon: Icons.history,
                    iconBackgroundColor: const Color(0xFF2196F3), // Blue
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => VisitHistoryScreen(selectedCity: _selectedCity)),
                      ).then((_) async {
                        await _loadDashboardData(); // Refresh data and update lock status
                      });
                    },
                    countText: 'Visits: $_totalVisitsHistoryCount\nPanels: $_totalPanelsHistoryCount', // Total Visits & Panels History
                  ),
                  const SizedBox(height: 16), // Tiles ke beech space
                  DashboardTile(
                    title: 'Reminders',
                    icon: Icons.notifications,
                    iconBackgroundColor: const Color(0xFFFFC107), // Amber
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ReminderScreen()),
                      ).then((_) async {
                        await _loadDashboardData(); // Refresh data and update lock status
                      });
                    },
                    countText: '$_customersNeedingRemindersCount', // Customers needing reminders
                  ),
                  const SizedBox(height: 16), // Tiles ke beech space
                  DashboardTile(
                    title: 'Expenses',
                    icon: Icons.money_off,
                    iconBackgroundColor: const Color(0xFFF44336), // Red
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ExpensesScreen()),
                      ).then((_) async {
                        await _loadDashboardData(); // Refresh data and update lock status
                      });
                    },
                    countText: _showFinancialFigures ? 'Rs. ${_totalExpensesAmount.toStringAsFixed(0)}' : '*****',
                    // trailingWidget ko hata diya gaya hai
                  ),
                  const SizedBox(height: 16), // Tiles ke beech space
                  DashboardTile(
                    title: 'Finance',
                    icon: Icons.account_balance,
                    iconBackgroundColor: const Color(0xFF9C27B0), // Purple
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const FinanceScreen()),
                      ).then((_) async {
                        await _loadDashboardData(); // Refresh data and update lock status
                      });
                    },
                    countText: _showFinancialFigures ? 'Rs. ${_totalIncomeAmount.toStringAsFixed(0)}' : '*****',
                    // trailingWidget ko hata diya gaya hai
                  ),
                  const SizedBox(height: 20),

                  // Daily Financial Summary Box (Prominent Tile)
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const FinanceScreen()),
                      ).then((_) async {
                        await _loadDashboardData(); // Refresh data and update lock status
                      });
                    },
                    child: Container( // Changed from Card to Container for neumorphic effect
                      margin: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: tileBackgroundColor, // Background color of the tile
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: shadowColorDark,
                            offset: const Offset(4, 4),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                          BoxShadow(
                            color: shadowColorLight,
                            offset: const Offset(-4, -4),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(15.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row( // Row for title and eye icon
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Daily Financial Summary',
                                  style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white), // White font
                                ),
                                IconButton( // Eye icon yahan move kiya gaya hai
                                  icon: Icon(
                                    _showFinancialFigures ? Icons.visibility : Icons.visibility_off,
                                    color: Colors.white70,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _showFinancialFigures = !_showFinancialFigures;
                                    });
                                  },
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Income:', style: GoogleFonts.inter(fontSize: 16, color: Colors.white70)),
                                Text(
                                  _showFinancialFigures ? 'Rs. ${_dailyIncome.toStringAsFixed(0)}' : '*****',
                                  style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Expenses:', style: GoogleFonts.inter(fontSize: 16, color: Colors.white70)),
                                Text(
                                  _showFinancialFigures ? 'Rs. ${_dailyExpenses.toStringAsFixed(0)}' : '*****',
                                  style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Labor Charges:', style: GoogleFonts.inter(fontSize: 16, color: Colors.white70)),
                                Text(
                                  _showFinancialFigures ? 'Rs. ${_dailySupervisorCharges.toStringAsFixed(0)}' : '*****',
                                  style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.orange),
                                ),
                              ],
                            ),
                            const Divider(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Net Income:', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)), // White font
                                Text(
                                  _showFinancialFigures ? 'Rs. ${_dailyNetIncome.toStringAsFixed(0)}' : '*****',
                                  style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: _dailyNetIncome >= 0 ? Colors.blue : Colors.deepOrange),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}