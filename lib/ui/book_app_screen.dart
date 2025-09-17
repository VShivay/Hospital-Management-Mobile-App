import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; // For date formatting

// Make sure to add intl dependency in your pubspec.yaml
// dependencies:
//   flutter:
//     sdk: flutter
//   intl: ^0.19.0 # Or the latest version

class BookAppointmentScreen extends StatefulWidget {
  const BookAppointmentScreen({super.key});

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  List<dynamic> _doctors = [];
  dynamic _selectedDoctor; // Stores the selected doctor object
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  bool _isLoadingDoctors = true;
  bool _isBooking = false;
  String _errorMessage = '';
  String _successMessage = '';

  final String baseUrl = "http://10.210.221.203:5000"; // Your base URL

  @override
  void initState() {
    super.initState();
    _fetchDoctors();
  }

  Future<void> _fetchDoctors() async {
    setState(() {
      _isLoadingDoctors = true;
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

    final String url = "$baseUrl/api/patient/doctors";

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
          _doctors = jsonDecode(response.body);
          if (_doctors.isNotEmpty) {
            _selectedDoctor = _doctors[0]; // Select the first doctor by default
          }
        });
      } else if (response.statusCode == 401) {
        // Token expired or invalid
        await prefs.remove('jwt_token');
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/login');
        }
        setState(() {
          _errorMessage = 'Session expired. Please log in again.';
        });
      } else {
        setState(() {
          _errorMessage = 'Failed to load doctors: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'An error occurred: $e';
      });
    } finally {
      setState(() {
        _isLoadingDoctors = false;
      });
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)), // Allow bookings up to 90 days in future
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _bookAppointment() async {
    if (_selectedDoctor == null) {
      setState(() {
        _errorMessage = 'Please select a doctor.';
      });
      return;
    }
    if (_selectedDate == null) {
      setState(() {
        _errorMessage = 'Please select a date.';
      });
      return;
    }
    if (_selectedTime == null) {
      setState(() {
        _errorMessage = 'Please select a time.';
      });
      return;
    }

    setState(() {
      _isBooking = true;
      _errorMessage = '';
      _successMessage = '';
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

    // Format date to 'YYYY-MM-DD' and time to 'HH:MM:SS' for MySQL
    final String formattedDate = DateFormat('yyyy-MM-dd').format(_selectedDate!);
    final String formattedTime = _selectedTime!.format(context); // This typically gives "HH:MM AM/PM"
    // Convert TimeOfDay to a format suitable for DB (e.g., "HH:MM:SS")
    final DateTime now = DateTime.now();
    final DateTime fullDateTime = DateTime(
      now.year,
      now.month,
      now.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );
    final String dbTimeFormat = DateFormat('HH:mm:ss').format(fullDateTime);


    try {
      final response = await http.post(
        Uri.parse(url),
        headers: <String, String>{
          'Content-Type': 'application/json; charset=UTF-8',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(<String, dynamic>{
          'did': _selectedDoctor['did'], // Use the doctor's ID
          'date': formattedDate,
          'time': dbTimeFormat, // Send in 'HH:MM:SS' format
        }),
      );

      final Map<String, dynamic> responseData = jsonDecode(response.body);

      if (response.statusCode == 201) {
        setState(() {
          _successMessage = responseData['message'] ?? 'Appointment booked successfully!';
          // Optionally reset fields after successful booking
          _selectedDoctor = _doctors.isNotEmpty ? _doctors[0] : null;
          _selectedDate = null;
          _selectedTime = null;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(_successMessage)),
          );
        }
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
          _errorMessage = responseData['message'] ?? 'Failed to book appointment.';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'An error occurred: $e';
      });
    } finally {
      setState(() {
        _isBooking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Appointment'),
      ),
      body: _isLoadingDoctors
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty && !_isBooking && _successMessage.isEmpty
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
                onPressed: _fetchDoctors,
                child: const Text('Retry Loading Doctors'),
              ),
            ],
          ),
        ),
      )
          : Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Select Doctor:',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<dynamic>(
                value: _selectedDoctor,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Doctor',
                ),
                items: _doctors.map<DropdownMenuItem<dynamic>>((doctor) {
                  return DropdownMenuItem<dynamic>(
                    value: doctor,
                    child: Text('${doctor['name']} (${doctor['specialization']})'),
                  );
                }).toList(),
                onChanged: (newValue) {
                  setState(() {
                    _selectedDoctor = newValue;
                  });
                },
                // Handle case where no doctors are loaded
                hint: _doctors.isEmpty
                    ? const Text('No doctors available')
                    : null,
              ),
              const SizedBox(height: 20),
              Text(
                'Select Date:',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.calendar_today),
                title: Text(
                  _selectedDate == null
                      ? 'No date selected'
                      : DateFormat('yyyy-MM-dd').format(_selectedDate!),
                ),
                trailing: const Icon(Icons.arrow_drop_down),
                onTap: () => _selectDate(context),
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Select Time:',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.access_time),
                title: Text(
                  _selectedTime == null
                      ? 'No time selected'
                      : _selectedTime!.format(context),
                ),
                trailing: const Icon(Icons.arrow_drop_down),
                onTap: () => _selectTime(context),
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 30),
              _isBooking
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                onPressed: _bookAppointment,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50), // Make button full width
                ),
                child: const Text('Book Appointment', style: TextStyle(fontSize: 18)),
              ),
              if (_errorMessage.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Text(
                    _errorMessage,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ),
              if (_successMessage.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Text(
                    _successMessage,
                    style: const TextStyle(color: Colors.green),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}