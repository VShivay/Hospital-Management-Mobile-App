import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ViewPrescriptionsScreen extends StatefulWidget {
  final int appid; // The ID of the appointment

  const ViewPrescriptionsScreen({super.key, required this.appid});

  @override
  State<ViewPrescriptionsScreen> createState() => _ViewPrescriptionsScreenState();
}

class _ViewPrescriptionsScreenState extends State<ViewPrescriptionsScreen> {
  List<dynamic> _prescriptions = [];
  bool _isLoading = true;
  String _errorMessage = '';

  final String baseUrl = "http://10.210.221.203:5000"; // Your base URL

  @override
  void initState() {
    super.initState();
    _fetchPrescriptions();
  }

  Future<void> _fetchPrescriptions() async {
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

    final String url = "$baseUrl/api/patient/prescriptions/${widget.appid}";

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
          _prescriptions = jsonDecode(response.body);
        });
      } else if (response.statusCode == 401) {
        // Token expired or invalid, clear token and go to login
        await prefs.remove('jwt_token');
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/login');
        }
        setState(() {
          _errorMessage = 'Session expired. Please log in again.';
        });
      } else {
        final Map<String, dynamic> errorData = jsonDecode(response.body);
        setState(() {
          _errorMessage = errorData['message'] ?? 'Failed to load prescriptions: ${response.statusCode}';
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
        title: const Text('Prescriptions'),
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
                onPressed: _fetchPrescriptions,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      )
          : _prescriptions.isEmpty
          ? const Center(
        child: Text(
          'No prescriptions found for this visit.',
          style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.grey),
          textAlign: TextAlign.center,
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(8.0),
        itemCount: _prescriptions.length,
        itemBuilder: (context, index) {
          final prescription = _prescriptions[index];
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    prescription['medicine_name'] ?? 'Unknown Medicine',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text('Dosage: ${prescription['dosage'] ?? 'N/A'}'),
                  Text('Frequency: ${prescription['frequency'] ?? 'N/A'}'),
                  Text('Notes: ${prescription['notes'] ?? 'N/A'}'),
                  Text('Prescribed by: Dr. ${prescription['doctor_name'] ?? 'Unknown'}'),
                  // Add more details as needed from your prescription table
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Text(
                      'Date: ${prescription['date'] ?? 'N/A'}', // Assuming a 'date' field in prescription
                      style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}