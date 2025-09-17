import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; // For date formatting

class ViewBillsScreen extends StatefulWidget {
  const ViewBillsScreen({super.key});

  @override
  State<ViewBillsScreen> createState() => _ViewBillsScreenState();
}

class _ViewBillsScreenState extends State<ViewBillsScreen> {
  List<dynamic> _bills = [];
  bool _isLoading = true;
  String _errorMessage = '';

  final String baseUrl = "http://10.210.221.203:5000"; // Your base URL

  @override
  void initState() {
    super.initState();
    _fetchBills();
  }

  Future<void> _fetchBills() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('jwt_token');

    if (token == null) {
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/login');
      }
      return;
    }

    final String url = "$baseUrl/api/patient/bills";

    try {
      final response = await http.get(
        Uri.parse(url),
        headers: <String, String>{
          'Content-Type': 'application/json; charset=UTF-8',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          _bills = jsonDecode(response.body);
        });
      } else if (response.statusCode == 401) {
        await prefs.remove('jwt_token');
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/login');
        }
        setState(() {
          _errorMessage = 'Session expired. Please log in again.';
        });
      } else {
        setState(() {
          _errorMessage = 'Failed to load bills: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'An error occurred: $e';
      });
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
        title: const Text('My Bills'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _errorMessage,
                style: const TextStyle(color: Colors.red, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _fetchBills,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      )
          : _bills.isEmpty
          ? const Center(
        child: Text(
          'You have no bills available.',
          style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.grey),
          textAlign: TextAlign.center,
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(8.0),
        itemCount: _bills.length,
        itemBuilder: (context, index) {
          final bill = _bills[index];
          // Assuming bill_date is 'YYYY-MM-DD' from backend
          final DateTime billDate = DateTime.parse(bill['bill_date']);
          final String formattedDate = DateFormat('MMM d, yyyy').format(billDate);

          return Card(
            margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Bill ID: ${bill['billid']}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        'Amount: \$${bill['amount'] ?? '0.00'}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.green[700],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Date: $formattedDate at ${bill['bill_time'] ?? 'N/A'}'),
                  const Divider(height: 20),
                  _buildBillRow('Room Charge:', bill['room_charge']),
                  _buildBillRow('Medicine Charge:', bill['medicine_charge']),
                  _buildBillRow('Doctor:', bill['doctor_name']),
                  _buildBillRow('Receptionist:', bill['reception_name']),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBillRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130, // Adjust width as needed for labels
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(
              value?.toString() ?? 'N/A',
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}