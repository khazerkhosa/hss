// lib/screens/finance_screen.dart
import 'package:flutter/material.dart';
import 'package:hss/services/database_helper.dart';
import 'package:hss/utils/helpers.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart'; // Import Provider
import 'package:hss/providers/app_settings_provider.dart'; // Import AppSettingsProvider

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  double _totalIncome = 0.0;
  double _totalExpenses = 0.0;
  double _totalSupervisorCharges = 0.0;
  double _monthlyIncome = 0.0;
  double _monthlyExpenses = 0.0;
  double _monthlySupervisorCharges = 0.0;

  // Today's figures
  double _todayIncome = 0.0;
  double _todayExpenses = 0.0;
  double _todaySupervisorCharges = 0.0;
  double _todayNetIncome = 0.0;

  @override
  void initState() {
    super.initState();
    _loadFinanceData();
  }

  Future<void> _loadFinanceData() async {
    final currentYear = DateTime.now().year;
    final currentMonth = DateTime.now().month;
    final todayDate = Helpers.formatDate(DateTime.now());

    _totalIncome = await DatabaseHelper().getTotalIncome();
    _totalExpenses = await DatabaseHelper().getTotalExpenses();
    _totalSupervisorCharges = await DatabaseHelper().getTotalSupervisorCharges();

    _monthlyIncome = await DatabaseHelper().getMonthlyIncome(currentYear, currentMonth);
    _monthlyExpenses = await DatabaseHelper().getMonthlyExpenses(currentYear, currentMonth);
    _monthlySupervisorCharges = await DatabaseHelper().getMonthlySupervisorCharges(currentYear, currentMonth);

    // Fetch Today's figures
    _todayIncome = await DatabaseHelper().getTodayIncome(todayDate);
    _todayExpenses = await DatabaseHelper().getTodayExpenses(todayDate);
    _todaySupervisorCharges = await DatabaseHelper().getTodaySupervisorCharges(todayDate);
    _todayNetIncome = _todayIncome - (_todayExpenses + _todaySupervisorCharges);


    setState(() {}); // Update UI with new data
  }

  @override
  Widget build(BuildContext context) {
    final appSettings = Provider.of<AppSettingsProvider>(context);
    final companyName = appSettings.companyName ?? 'Hassan Solar Service'; // Get dynamic company name

    return Scaffold(
      appBar: AppBar(
        title: Text('$companyName Finance Summary'), // Use dynamic company name
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Today's Summary
            Card(
              margin: const EdgeInsets.symmetric(vertical: 10),
              elevation: 5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Today\'s Summary (${Helpers.formatDate(DateTime.now())})',
                      style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white), // Solid white color
                    ),
                    const Divider(height: 25),
                    _buildFinanceRow('Today\'s Income:', _todayIncome, Colors.green),
                    _buildFinanceRow('Today\'s Expenses:', _todayExpenses, Colors.red),
                    _buildFinanceRow('Today\'s Labor Charges:', _todaySupervisorCharges, Colors.orange), // Changed text
                    const Divider(),
                    _buildFinanceRow(
                      'Today\'s Net Income:',
                      _todayNetIncome,
                      _todayNetIncome >= 0 ? Colors.blue : Colors.deepOrange,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Monthly Summary
            Card(
              margin: const EdgeInsets.symmetric(vertical: 10),
              elevation: 5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly Summary (${DateFormat('MMMM yyyy').format(DateTime.now())})',
                      style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white), // Solid white color
                    ),
                    const Divider(height: 25),
                    _buildFinanceRow('Monthly Income:', _monthlyIncome, Colors.green),
                    _buildFinanceRow('Monthly Expenses:', _monthlyExpenses, Colors.red),
                    _buildFinanceRow('Monthly Labor Charges:', _monthlySupervisorCharges, Colors.orange), // Changed text
                    const Divider(),
                    _buildFinanceRow(
                      'Monthly Net:',
                      _monthlyIncome - (_monthlyExpenses + _monthlySupervisorCharges),
                      (_monthlyIncome - (_monthlyExpenses + _monthlySupervisorCharges)) >= 0 ? Colors.blue : Colors.deepOrange,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Total Summary
            Card(
              margin: const EdgeInsets.symmetric(vertical: 10),
              elevation: 5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Summary (All Time)',
                      style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white), // Solid white color
                    ),
                    const Divider(height: 25),
                    _buildFinanceRow('Total Income:', _totalIncome, Colors.green),
                    _buildFinanceRow('Total Expenses:', _totalExpenses, Colors.red),
                    _buildFinanceRow('Total Labor Charges:', _totalSupervisorCharges, Colors.orange), // Changed text
                    const Divider(),
                    _buildFinanceRow(
                      'Total Net:',
                      _totalIncome - (_totalExpenses + _totalSupervisorCharges),
                      (_totalIncome - (_totalExpenses + _totalSupervisorCharges)) >= 0 ? Colors.blue : Colors.deepOrange,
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

  Widget _buildFinanceRow(String label, double amount, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500, color: Colors.white70), // Ensure text is visible
          ),
          Text(
            'Rs. ${amount.toStringAsFixed(0)}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }
}