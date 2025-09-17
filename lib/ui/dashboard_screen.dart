import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dashboard_logic.dart'; // Import the logic file
import 'book_app_screen.dart'; // Assuming these screens exist for navigation
import 'view_booked_appointments_screen.dart';
import 'view_bills_screen.dart';

// This file contains the UI components for the dashboard.

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeInAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeInAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeIn,
      ),
    );
    _animationController.forward(); // Start the fade-in animation
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Use ChangeNotifierProvider to provide DashboardLogic to the widget tree.
    return ChangeNotifierProvider(
      create: (context) => DashboardLogic(),
      child: Consumer<DashboardLogic>(
        builder: (context, logic, child) {
          return Scaffold(
            appBar: AppBar(
              title: const Text(
                'Patient Dashboard',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              flexibleSpace: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF4CAF50), Color(0xFF8BC34A)], // Green gradient
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.logout, color: Colors.white),
                  onPressed: () async {
                    await logic.handleLogout();
                    if (mounted) {
                      Navigator.pushReplacementNamed(context, '/login'); // Navigate to login after logout
                    }
                  },
                  tooltip: 'Logout',
                ),
              ],
            ),
            drawer: _buildDrawer(context, logic), // Sidebar
            body: FadeTransition(
              opacity: _fadeInAnimation,
              child: _buildBody(context, logic),
            ),
          );
        },
      ),
    );
  }

  // Builds the main content of the dashboard body.
  Widget _buildBody(BuildContext context, DashboardLogic logic) {
    if (logic.isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF4CAF50)));
    } else if (logic.errorMessage.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, color: Colors.redAccent, size: 60),
              const SizedBox(height: 20),
              Text(
                logic.errorMessage,
                style: const TextStyle(color: Colors.red, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: logic.refreshDashboardData,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white, backgroundColor: Color(0xFF4CAF50),
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 5,
                ),
              ),
            ],
          ),
        ),
      );
    } else if (logic.patientProfile == null) {
      return const Center(child: Text('No profile data available.'));
    } else {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _buildWelcomeHeader(logic.patientProfile!['name']),
            const SizedBox(height: 30),
            _buildProfileCard(context, logic.patientProfile!),
            const SizedBox(height: 30),
            // Removed _buildActionCards(context) from here
            _buildLastVisitCard(context, logic.lastVisit),
          ],
        ),
      );
    }
  }

  // Builds the welcome header.
  Widget _buildWelcomeHeader(String? name) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFDCEDC8), Color(0xFFF1F8E9)], // Light green to very light green
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.3),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 35,
            backgroundColor: Color(0xFF8BC34A),
            child: Icon(Icons.person, size: 40, color: Colors.white),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, ${name ?? 'Patient'}!',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E7D32), // Dark green
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Your health journey starts here.',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[700],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Builds the profile details card.
  Widget _buildProfileCard(BuildContext context, Map<String, dynamic> profile) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFDCE775), width: 1.5), // Light green border
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Profile Details:',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: const Color(0xFF33691E), // Even darker green
              letterSpacing: 0.5,
            ),
          ),
          const Divider(height: 25, thickness: 1.5, color: Color(0xFFA5D6A7)), // Lighter green divider
          _buildProfileRow('Email:', profile['email']),
          _buildProfileRow('Phone Number:', profile['number']),
          _buildProfileRow('Address:', profile['address']),
        ],
      ),
    );
  }

  // Helper widget for displaying profile rows.
  Widget _buildProfileRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF424242), // Dark grey
                fontSize: 16,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value ?? 'N/A',
              style: const TextStyle(fontSize: 16, color: Color(0xFF616161)), // Medium grey
            ),
          ),
        ],
      ),
    );
  }

  // This method is no longer called in the main body, but kept in case it's needed elsewhere.
  Widget _buildActionCards(BuildContext context) {
    return Column(
      children: [
        _buildDashboardCard(
          context,
          icon: Icons.calendar_month,
          iconColor: const Color(0xFF2196F3), // Blue
          title: 'Book a New Appointment',
          subtitle: 'Schedule your next visit with a doctor.',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const BookAppointmentScreen()),
            );
          },
        ),
        const SizedBox(height: 20),
        _buildDashboardCard(
          context,
          icon: Icons.list_alt,
          iconColor: const Color(0xFF9C27B0), // Purple
          title: 'View All Appointments',
          subtitle: 'See your upcoming and past appointments.',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ViewBookedAppointmentsScreen()),
            );
          },
        ),
        const SizedBox(height: 20),
        _buildDashboardCard(
          context,
          icon: Icons.receipt_long,
          iconColor: const Color(0xFFFF9800), // Orange
          title: 'View My Bills',
          subtitle: 'Check your hospital bills and charges.',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ViewBillsScreen()),
            );
          },
        ),
      ],
    );
  }

  // Helper widget for building interactive dashboard cards.
  Widget _buildDashboardCard(
      BuildContext context, {
        required IconData icon,
        required Color iconColor,
        required String title,
        required String subtitle,
        required VoidCallback onTap,
      }) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        hoverColor: iconColor.withOpacity(0.1), // Subtle hover effect
        splashColor: iconColor.withOpacity(0.2), // Splash effect
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 30),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF424242),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, color: Colors.grey, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  // Builds the last visit information card.
  Widget _buildLastVisitCard(BuildContext context, Map<String, dynamic>? lastVisit) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFFFCC80), width: 1.5), // Light orange border
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Last Visit Information:',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: const Color(0xFFE65100), // Dark orange
              letterSpacing: 0.5,
            ),
          ),
          const Divider(height: 25, thickness: 1.5, color: Color(0xFFFFE0B2)), // Lighter orange divider
          if (lastVisit != null && lastVisit.isNotEmpty) ...[
            _buildInfoRow('Date:', lastVisit['date']),
            _buildInfoRow('Time:', lastVisit['time']),
            _buildInfoRow('Doctor:', lastVisit['doctor_name']),
            _buildInfoRow('Reason:', lastVisit['reason']),
            _buildInfoRow('Diagnosis:', lastVisit['diagnosis']),
            _buildInfoRow('Medicines:', lastVisit['medicines']),
          ] else ...[
            const Text(
              'No previous visits found.',
              style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
            ),
          ],
        ],
      ),
    );
  }

  // Helper widget for displaying general information rows.
  Widget _buildInfoRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF424242),
                fontSize: 15,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value?.toString() ?? 'N/A',
              style: const TextStyle(fontSize: 15, color: Color(0xFF616161)),
            ),
          ),
        ],
      ),
    );
  }

  // Builds the custom sidebar (Drawer).
  Widget _buildDrawer(BuildContext context, DashboardLogic logic) {
    return Drawer(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFE8F5E9), Color(0xFFDCEDC8)], // Light green to light green
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            DrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF66BB6A), Color(0xFF81C784)], // Medium green gradient
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 35,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.local_hospital, size: 40, color: Color(0xFF4CAF50)),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    logic.patientProfile?['name'] ?? 'Guest',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    logic.patientProfile?['email'] ?? 'patient@example.com',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            _buildDrawerItem(
              icon: Icons.dashboard,
              title: 'Dashboard',
              onTap: () {
                Navigator.pop(context); // Close drawer
              },
            ),
            _buildDrawerItem(
              icon: Icons.calendar_today,
              title: 'Book Appointment',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const BookAppointmentScreen()),
                );
              },
            ),
            _buildDrawerItem(
              icon: Icons.receipt, // Changed icon to receipt as it's more general for appointments
              title: 'View Appointments',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ViewBookedAppointmentsScreen()),
                );
              },
            ),
            _buildDrawerItem(
              icon: Icons.money,
              title: 'View Bills',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ViewBillsScreen()),
                );
              },
            ),
            const Divider(height: 20, thickness: 1, indent: 15, endIndent: 15),
            _buildDrawerItem(
              icon: Icons.logout,
              title: 'Logout',
              onTap: () async {
                Navigator.pop(context); // Close drawer
                await logic.handleLogout();
                if (mounted) {
                  Navigator.pushReplacementNamed(context, '/login'); // Navigate to login
                }
              },
              isLogout: true,
            ),
          ],
        ),
      ),
    );
  }

  // Helper widget for building drawer list tiles with hover effects.
  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isLogout = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: isLogout ? Colors.red.withOpacity(0.1) : const Color(0xFFC8E6C9).withOpacity(0.5), // Light green hover
        splashColor: isLogout ? Colors.red.withOpacity(0.2) : const Color(0xFFA5D6A7).withOpacity(0.5), // Medium green splash
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Row(
            children: [
              Icon(
                icon,
                color: isLogout ? Colors.redAccent : const Color(0xFF388E3C), // Dark green for icons
                size: 26,
              ),
              const SizedBox(width: 20),
              Text(
                title,
                style: TextStyle(
                  color: isLogout ? Colors.redAccent : const Color(0xFF388E3C),
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
