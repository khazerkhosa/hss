// lib/services/excel_service.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:excel/excel.dart'; // For XLSX operations
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart'; // For join
import 'package:open_filex/open_filex.dart'; // Correct import for OpenFilex
import 'package:file_picker/file_picker.dart'; // For file picking
import 'package:hss/models/customer.dart';
import 'package:hss/models/expense.dart';
import 'package:hss/models/supervisor.dart'; // Import Supervisor model
import 'package:hss/services/database_helper.dart'; // DatabaseHelper for inserting after import
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:hss/providers/app_settings_provider.dart';

class ExcelService {
  // Export Customers to XLSX
  static Future<String?> exportCustomersToExcel(List<Customer> customers) async {
    try {
      var excel = Excel.createExcel();
      Sheet sheetObject = excel['Customers'];

      // Add headers
      List<String> headers = [
        'ID', 'Name', 'Phone', 'Address', 'Panels', 'Charges', 'City',
        'Visit Date', 'Shift', 'Supervisor Name', 'Supervisor Phone',
        'Supervisor Charges', 'Labor Name', 'Status', 'Comment', 'Last Cleaned Date', 'Last Reminded Date'
      ];
      sheetObject.appendRow(headers); // Use appendRow for adding headers

      // Add data
      for (var customer in customers) {
        sheetObject.appendRow([ // Use appendRow for adding data rows
          customer.id,
          customer.name,
          customer.phone,
          customer.address,
          customer.panels,
          customer.charges,
          customer.city,
          customer.visitDate,
          customer.shift,
          customer.supervisorName,
          customer.supervisorPhone,
          customer.supervisorCharges,
          customer.laborName ?? '',
          customer.status,
          customer.comment ?? '',
          customer.lastCleanedDate ?? '',
          customer.lastRemindedDate ?? '',
        ]);
      }

      final String fileName = 'Customers_Export_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.xlsx';
      final directory = await getExternalStorageDirectory();
      if (directory == null) {
        print('Could not access storage directory.');
        return null;
      }
      final String filePath = '${directory.path}/$fileName';
      final List<int>? excelBytes = excel.save();

      if (excelBytes != null) {
        final File file = File(filePath);
        await file.writeAsBytes(excelBytes);
        return filePath;
      } else {
        print('Failed to generate Excel file bytes.');
        return null;
      }
    } catch (e) {
      print('Error exporting customers to Excel: $e');
      return null;
    }
  }

  // Import Customers from XLSX
  static Future<List<Customer>> importCustomersFromExcel() async {
    List<Customer> importedCustomers = [];
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );

      if (result != null && result.files.single.path != null) {
        File file = File(result.files.single.path!);
        var bytes = file.readAsBytesSync();
        var excel = Excel.decodeBytes(bytes);

        for (var table in excel.tables.keys) {
          var sheet = excel.tables[table];
          if (sheet == null || sheet.rows.isEmpty) continue;

          // Assuming first row is header
          final headerRow = sheet.rows.first.map((cell) => cell?.value?.toString().trim()).toList();
          Map<String, int> headerIndices = {};
          for (int i = 0; i < headerRow.length; i++) {
            if (headerRow[i] != null) {
              headerIndices[headerRow[i]!] = i;
            }
          }

          // Define required headers for Customer
          const requiredCustomerHeaders = [
            'Name', 'Phone', 'Address', 'Panels', 'Charges', 'City',
            'Visit Date', 'Shift', 'Supervisor Name', 'Supervisor Phone',
            'Supervisor Charges', 'Status', 'Last Cleaned Date', 'Last Reminded Date'
          ];

          for (var reqHeader in requiredCustomerHeaders) {
            if (!headerIndices.containsKey(reqHeader)) {
              throw Exception('Missing required column: $reqHeader in Excel file.');
            }
          }

          for (int i = 1; i < sheet.rows.length; i++) {
            final List<dynamic> row = sheet.rows[i].map((cell) => cell?.value).toList();
            if (row.every((cell) => cell == null || cell.toString().trim().isEmpty)) {
              continue; // Skip empty rows
            }

            try {
              importedCustomers.add(Customer(
                name: row[headerIndices['Name']!]?.toString() ?? '',
                phone: row[headerIndices['Phone']!]?.toString() ?? '',
                address: row[headerIndices['Address']!]?.toString() ?? '',
                panels: int.tryParse(row[headerIndices['Panels']!]?.toString() ?? '0') ?? 0,
                charges: double.tryParse(row[headerIndices['Charges']!]?.toString() ?? '0.0') ?? 0.0,
                city: row[headerIndices['City']!]?.toString() ?? '',
                visitDate: row[headerIndices['Visit Date']!]?.toString() ?? '',
                shift: row[headerIndices['Shift']!]?.toString() ?? '',
                supervisorName: row[headerIndices['Supervisor Name']!]?.toString() ?? '',
                supervisorPhone: row[headerIndices['Supervisor Phone']!]?.toString() ?? '',
                supervisorCharges: double.tryParse(row[headerIndices['Supervisor Charges']!]?.toString() ?? '0.0') ?? 0.0,
                laborName: row[headerIndices['Labor Name']!]?.toString(), // Optional
                status: row[headerIndices['Status']!]?.toString() ?? 'Scheduled',
                comment: row[headerIndices['Comment']!]?.toString(), // Optional
                lastCleanedDate: row[headerIndices['Last Cleaned Date']!]?.toString(), // Optional
                lastRemindedDate: row[headerIndices['Last Reminded Date']!]?.toString(), // Optional
              ));
            } catch (e) {
              print('Error processing customer row ${i + 1}: $e');
            }
          }
        }
      }
      return importedCustomers;
    } catch (e) {
      print('Error importing customers: $e');
      throw Exception('Error importing customers: ${e.toString()}');
    }
  }

  // Export Expenses to XLSX
  static Future<String?> exportExpensesToExcel(List<Expense> expenses) async {
    try {
      var excel = Excel.createExcel();
      Sheet sheetObject = excel['Expenses'];

      // Add headers
      List<String> headers = ['Description', 'Amount', 'Date'];
      sheetObject.appendRow(headers);

      // Add data
      for (var expense in expenses) {
        sheetObject.appendRow([
          expense.description,
          expense.amount,
          expense.date,
        ]);
      }

      final String fileName = 'Expenses_Export_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.xlsx';
      final directory = await getExternalStorageDirectory();
      if (directory == null) {
        print('Could not access storage directory.');
        return null;
      }
      final String filePath = '${directory.path}/$fileName';
      final List<int>? excelBytes = excel.save();

      if (excelBytes != null) {
        final File file = File(filePath);
        await file.writeAsBytes(excelBytes);
        return filePath;
      } else {
        print('Failed to generate Excel file bytes.');
        return null;
      }
    } catch (e) {
      print('Error exporting expenses to Excel: $e');
      return null;
    }
  }

  // Import Expenses from XLSX
  static Future<List<Expense>> importExpensesFromExcel() async {
    List<Expense> importedExpenses = [];
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );

      if (result != null && result.files.single.path != null) {
        File file = File(result.files.single.path!);
        var bytes = file.readAsBytesSync();
        var excel = Excel.decodeBytes(bytes);

        for (var table in excel.tables.keys) {
          var sheet = excel.tables[table];
          if (sheet == null || sheet.rows.isEmpty) continue;

          final headerRow = sheet.rows.first.map((cell) => cell?.value?.toString().trim()).toList();
          Map<String, int> headerIndices = {};
          for (int i = 0; i < headerRow.length; i++) {
            if (headerRow[i] != null) {
              headerIndices[headerRow[i]!] = i;
            }
          }

          const requiredExpenseHeaders = ['Description', 'Amount', 'Date'];
          for (var reqHeader in requiredExpenseHeaders) {
            if (!headerIndices.containsKey(reqHeader)) {
              throw Exception('Missing required column: $reqHeader in Excel file.');
            }
          }

          for (int i = 1; i < sheet.rows.length; i++) {
            final List<dynamic> row = sheet.rows[i].map((cell) => cell?.value).toList();
            if (row.every((cell) => cell == null || cell.toString().trim().isEmpty)) {
              continue;
            }

            try {
              String description = row[headerIndices['Description']!]?.toString() ?? '';
              double amount = double.tryParse(row[headerIndices['Amount']!]?.toString() ?? '0.0') ?? 0.0;
              String date = row[headerIndices['Date']!]?.toString() ?? '';

              if (description.isEmpty || amount == 0.0 || date.isEmpty) {
                print('Skipping row ${i + 1} due to missing essential expense data.');
                continue;
              }

              importedExpenses.add(Expense(
                description: description,
                amount: amount,
                date: date,
              ));
            } catch (e) {
              print('Error processing expense row ${i + 1}: $e');
            }
          }
        }
      }
      return importedExpenses;
    } catch (e) {
      print('Error importing expenses: $e');
      throw Exception('Error importing expenses: ${e.toString()}');
    }
  }

  // Open File
  static Future<void> openFile(String filePath) async {
    try {
      await OpenFilex.open(filePath);
    } catch (e) {
      print('Error opening file: $e');
      throw Exception('Could not open file: ${e.toString()}');
    }
  }
}