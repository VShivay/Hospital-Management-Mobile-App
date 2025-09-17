import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; // For date formatting
import 'view_prescriptions_screen.dart'; // Import the new screen

class ViewBookedAppointmentsScreen extends StatefulWidget {
  const ViewBookedAppointmentsScreen({super.key});

  @override
  State<ViewBookedAppointmentsScreen> createState() => _ViewBookedAppointmentsScreenState();
}

class _ViewBookedAppointmentsScreenState extends State<ViewBookedAppointmentsScreen> {
  List<dynamic> _appointments = [];
  bool _isLoading = true;
  String _errorMessage = '';

  final String baseUrl = "http://10.210.221.203:5000"; // Your base URL

  @override
  void initState() {
    super.initState();
    _fetchBookedAppointments();
  }

  Future<void> _fetchBookedAppointments() async {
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

    final String url = "$baseUrl/api/patient/appointments";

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
          _appointments = jsonDecode(response.body);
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
          _errorMessage = 'Failed to load appointments: ${response.statusCode}';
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
        title: const Text('My Appointments'),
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
                onPressed: _fetchBookedAppointments,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      )
          : _appointments.isEmpty
          ? const Center(
        child: Text(
          'You have no booked appointments.',
          style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.grey),
          textAlign: TextAlign.center,
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(8.0),
        itemCount: _appointments.length,
        itemBuilder: (context, index) {
          final appointment = _appointments[index];
          final DateTime appointmentDate = DateTime.parse(appointment['date']);
          final String formattedDate = DateFormat('EEEE, MMM d, yyyy').format(appointmentDate);

          Color statusColor = Colors.grey;
          String statusText = 'Pending';
          if (appointment['visited'] == 'yes') {
            statusColor = Colors.green;
            statusText = 'Visited';
          } else if (appointment['cancel'] == 'yes') {
            statusColor = Colors.red;
            statusText = 'Cancelled';
          } else {
            final DateTime appointmentDateTime = DateTime(
              appointmentDate.year,
              appointmentDate.month,
              appointmentDate.day,
              int.parse(appointment['time'].split(':')[0]),
              int.parse(appointment['time'].split(':')[1]),
            );
            if (appointmentDateTime.isBefore(DateTime.now())) {
              statusColor = Colors.orange;
              statusText = 'Missed';
            } else {
              statusColor = Colors.blue;
              statusText = 'Scheduled';
            }
          }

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
                        'Dr. ${appointment['doctor_name']}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          statusText,
                          style: TextStyle(color: statusColor, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Specialization: ${appointment['specialization']}', style: TextStyle(color: Colors.grey[700])),
                  Text('Fees: \$${appointment['fees']}', style: TextStyle(color: Colors.grey[700])),
                  const Divider(height: 20),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 18, color: Colors.blue),
                      const SizedBox(width: 8),
                      Text('Date: $formattedDate'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.access_time, size: 18, color: Colors.blue),
                      const SizedBox(width: 8),
                      Text('Time: ${appointment['time']}'),
                    ],
                  ),
                  if (appointment['visited'] == 'yes') // Only show if visit is completed
                    Column(
                      children: [
                        const Divider(height: 20),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ViewPrescriptionsScreen(
                                    appid: appointment['appid'], // Pass the appid
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.medical_services),
                            label: const Text('View Prescription'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal, // A nice color for medical stuff
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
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