import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// This file contains the business logic and data fetching for the dashboard.

class DashboardLogic extends ChangeNotifier {
  Map<String, dynamic>? _patientProfile;
  Map<String, dynamic>? _lastVisit;
  bool _isLoading = true;
  String _errorMessage = '';

  // Base URL for the API.
  final String baseUrl = "http://10.210.221.203:5000";

  // Getters for accessing the state variables.
  Map<String, dynamic>? get patientProfile => _patientProfile;
  Map<String, dynamic>? get lastVisit => _lastVisit;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;

  DashboardLogic() {
    _loadDashboardData(); // Load data when the logic instance is created.
  }

  // Combines fetching profile and last visit data.
  Future<void> _loadDashboardData() async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners(); // Notify listeners that loading has started.

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('jwt_token');

    if (token == null) {
      _errorMessage = 'No token found. Please log in again.';
      _isLoading = false;
      notifyListeners();
      // In a real app, you would navigate to the login screen here.
      // For this example, we'll just set the error message.
      return;
    }

    try {
      // Fetch profile and last visit concurrently for better performance.
      await Future.wait([
        _fetchProfile(token),
        _fetchLastVisit(token),
      ]);
    } catch (e) {
      _errorMessage = 'An error occurred while loading data: $e';
    } finally {
      _isLoading = false;
      notifyListeners(); // Notify listeners that loading has finished.
    }
  }

  // Fetches the patient's profile information.
  Future<void> _fetchProfile(String token) async {
    final String url = "$baseUrl/api/patient/me";
    try {
      final response = await http.get(
        Uri.parse(url),
        headers: <String, String>{
          'Content-Type': 'application/json; charset=UTF-8',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        _patientProfile = jsonDecode(response.body);
      } else if (response.statusCode == 401) {
        await _logout(); // Token expired, log out.
        throw Exception('Unauthorized: Token expired or invalid.');
      } else {
        throw Exception('Failed to load profile: ${response.statusCode}');
      }
    } catch (e) {
      _errorMessage = 'Error fetching profile: $e';
      rethrow; // Rethrow to be caught by Future.wait's catchError.
    }
  }

  // Fetches the patient's last visit information.
  Future<void> _fetchLastVisit(String token) async {
    final String url = "$baseUrl/api/patient/last-visit";
    try {
      final response = await http.get(
        Uri.parse(url),
        headers: <String, String>{
          'Content-Type': 'application/json; charset=UTF-8',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        if (responseData.isNotEmpty) {
          _lastVisit = responseData;
        } else {
          _lastVisit = null; // Explicitly set to null if no data.
        }
      } else if (response.statusCode == 401) {
        await _logout(); // Token expired, log out.
        throw Exception('Unauthorized: Token expired or invalid.');
      } else {
        throw Exception('Failed to load last visit: ${response.statusCode}');
      }
    } catch (e) {
      _errorMessage = 'Error fetching last visit: $e';
      rethrow; // Rethrow to be caught by Future.wait's catchError.
    }
  }

  // Handles user logout by clearing the JWT token.
  Future<void> _logout() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    // In a real app, you would navigate to the login screen here.
    // For this example, we'll just clear the profile and last visit data.
    _patientProfile = null;
    _lastVisit = null;
    notifyListeners();
  }

  // Public method to trigger a refresh of dashboard data.
  Future<void> refreshDashboardData() async {
    await _loadDashboardData();
  }

  // Public method to handle logout from UI.
  Future<void> handleLogout() async {
    await _logout();
  }
}
