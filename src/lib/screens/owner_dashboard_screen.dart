
import 'package:flutter/material.dart';

import '../features/service_catalogue/screens/service_catalogue_screen.dart';
import '../features/availability/screens/owner_availability_screen.dart';
import 'owner_schedule_screen.dart';

class OwnerDashboardScreen extends StatelessWidget {
  const OwnerDashboardScreen({super.key});

  static const Color primaryBrown = Color(0xFF5B382B);
  static const Color backgroundCream = Color(0xFFF7F2E0);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundCream,
      appBar: AppBar(
        title: const Text('Owner Dashboard'),
        backgroundColor: backgroundCream,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Welcome back!',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: primaryBrown,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Manage your nail salon business.',
              style: TextStyle(
                fontSize: 15,
                color: Colors.brown,
              ),
            ),
            const SizedBox(height: 30),

            const Text(
              'Business Management',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: primaryBrown,
              ),
            ),
            const SizedBox(height: 16),

            // Service Catalogue
            _buildDashboardCard(
              context,
              icon: Icons.design_services,
              title: 'Service Catalogue',
              description: 'Manage services and pricing',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ServiceCatalogueScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            // Manage Availability
            _buildDashboardCard(
              context,
              icon: Icons.calendar_month,
              title: 'Manage Availability',
              description: 'Add or remove available time slots',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const OwnerAvailabilityScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            // My Schedule
            _buildDashboardCard(
              context,
              icon: Icons.event_note,
              title: 'My Schedule',
              description: 'View and manage customer appointments',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const OwnerScheduleScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return Card(
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFF7F2E0),
          child: Icon(icon, color: primaryBrown),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: primaryBrown,
          ),
        ),
        subtitle: Text(description),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
