// lib/screens/expense_screen.dart
import 'package:flutter/material.dart';
import 'package:hss/models/expense.dart';
import 'package:hss/services/database_helper.dart';
import 'package:hss/services/excel_service.dart'; // Import ExcelService
import 'package:google_fonts/google_fonts.dart';
import 'package:hss/utils/helpers.dart'; // Helpers class ke liye import add kiya gaya hai

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  List<Expense> _expenses = [];
  bool _isLoading = true;
  Expense? _editingExpense; // To hold the expense being edited

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadExpenses() async {
    setState(() {
      _isLoading = true;
    });
    _expenses = await DatabaseHelper().getExpenses();
    setState(() {
      _isLoading = false;
    });
  }

  void _addOrUpdateExpense() async {
    if (_formKey.currentState!.validate()) {
      final description = _descriptionController.text.trim();
      final amount = double.parse(_amountController.text.trim());
      final date = Helpers.formatDate(DateTime.now()); // Helpers.formatDate ka use kiya gaya hai

      if (_editingExpense == null) {
        // Add new expense
        final newExpense = Expense(
          description: description,
          amount: amount,
          date: date,
        );
        await DatabaseHelper().insertExpense(newExpense);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Expense added successfully!')),
        );
      } else {
        // Update existing expense
        _editingExpense!.description = description;
        _editingExpense!.amount = amount;
        _editingExpense!.date = date; // Update date to current date on edit
        await DatabaseHelper().updateExpense(_editingExpense!);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Expense updated successfully!')),
        );
      }

      _clearForm();
      _loadExpenses(); // Refresh list
    }
  }

  void _editExpense(Expense expense) {
    setState(() {
      _editingExpense = expense;
      _descriptionController.text = expense.description;
      _amountController.text = expense.amount.toString();
    });
  }

  void _deleteExpense(int id) async {
    await DatabaseHelper().deleteExpense(id);
    _loadExpenses(); // Refresh list
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Expense deleted successfully!')),
    );
  }

  void _clearForm() {
    setState(() {
      _descriptionController.clear();
      _amountController.clear();
      _editingExpense = null;
    });
  }

  Future<void> _importExpenses() async {
    try {
      List<Expense> imported = await ExcelService.importExpensesFromExcel();
      if (imported.isNotEmpty) {
        for (var expense in imported) {
          await DatabaseHelper().insertExpense(expense);
        }
        _loadExpenses();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${imported.length} expenses imported successfully!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No expenses imported or file was empty.')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error importing expenses: ${e.toString()}')),
      );
    }
  }

  Future<void> _exportExpenses() async {
    try {
      final filePath = await ExcelService.exportExpensesToExcel(_expenses);
      if (filePath != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Expenses exported to: $filePath'),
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
          const SnackBar(content: Text('Failed to export expenses.')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error exporting expenses: ${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Expenses', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file),
            onPressed: _importExpenses,
            tooltip: 'Import Expenses from Excel',
          ),
          IconButton(
            icon: const Icon(Icons.download), // Icons.download_file ko Icons.download se badla gaya hai
            onPressed: _exportExpenses,
            tooltip: 'Export Expenses to Excel',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _descriptionController,
                    decoration: InputDecoration(
                      labelText: 'Expense Description',
                      hintText: 'e.g., Fuel, Tools, etc.',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.1),
                      labelStyle: GoogleFonts.inter(color: Colors.white70),
                      hintStyle: GoogleFonts.inter(color: Colors.white54),
                    ),
                    style: GoogleFonts.inter(color: Colors.white),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a description';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Amount (Rs.)',
                      hintText: 'e.g., 500',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.1),
                      labelStyle: GoogleFonts.inter(color: Colors.white70),
                      hintStyle: GoogleFonts.inter(color: Colors.white54),
                    ),
                    style: GoogleFonts.inter(color: Colors.white),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter an amount';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Please enter a valid number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _addOrUpdateExpense,
                          icon: Icon(_editingExpense == null ? Icons.add : Icons.update),
                          label: Text(_editingExpense == null ? 'Add Expense' : 'Update Expense'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _editingExpense == null ? Colors.green : Colors.orange,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                      if (_editingExpense != null) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _clearForm,
                            icon: const Icon(Icons.cancel),
                            label: const Text('Cancel Edit'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'All Expenses',
              style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const Divider(),
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _expenses.isEmpty
                    ? Center(
                        child: Text(
                          'No expenses recorded yet.',
                          style: GoogleFonts.inter(fontSize: 16, color: Colors.white70),
                        ),
                      )
                    : Expanded(
                        child: ListView.builder(
                          itemCount: _expenses.length,
                          itemBuilder: (context, index) {
                            final expense = _expenses[index];
                            return Card(
                              margin: const EdgeInsets.symmetric(vertical: 8.0),
                              elevation: 3,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                              color: const Color(0xFF2E2E2E),
                              child: ListTile(
                                title: Text(
                                  expense.description,
                                  style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                subtitle: Text(
                                  'Rs. ${expense.amount.toStringAsFixed(0)} on ${expense.date}',
                                  style: GoogleFonts.inter(color: Colors.white70),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit, color: Colors.blue),
                                      onPressed: () => _editExpense(expense),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete, color: Colors.red),
                                      onPressed: () => _deleteExpense(expense.id!),
                                    ),
                                  ],
                                ),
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