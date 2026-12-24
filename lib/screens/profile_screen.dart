import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:oops/constants/app_colors.dart';
import 'package:oops/models/expense.dart';
import 'package:oops/widgets/bordered_container.dart';
import 'package:oops/services/report_service.dart';

class ProfileScreen extends StatelessWidget {
  final List<Expense> expenses; // 1. Pass the real expenses list

  const ProfileScreen({super.key, required this.expenses});

  // Helper logic to calculate dynamic stats
  int get _monthlyCount => expenses.where((e) => e.date.year == DateTime.now().year && e.date.month == DateTime.now().month).length;
  int get _allTimeCount => expenses.length;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),

            // User Avatar
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.pastelPurple, AppColors.pastelPink]),
                border: Border.all(color: AppColors.black, width: 3),
                borderRadius: BorderRadius.circular(30),
                boxShadow: const [BoxShadow(color: AppColors.black, offset: Offset(4, 4))],
              ),
              child: const Center(child: Text('🧑‍💻', style: TextStyle(fontSize: 45))),
            ),
            const SizedBox(height: 16),

            const Text('Suzza', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.black)),
            const Text('Kakeibo', style: TextStyle(fontSize: 14, color: AppColors.grayText)),
            const SizedBox(height: 30),

            // Dynamic Stats Row
            Row(
              children: [
                _buildStatBox('$_monthlyCount', 'This Month', AppColors.pastelBlue),
                const SizedBox(width: 12),
                _buildStatBox('$_allTimeCount', 'All Time', AppColors.pastelPink),
              ],
            ),
            const SizedBox(height: 20),
            
            // 2. UPDATED: This now triggers the PDF Report
            _settingsTile('📧', 'Generate Report', 'Send PDF to WhatsApp/Mail', () {
              final now = DateTime.now();
              ReportService().generateAndShareReport(
                expenses, 
                "Account Report: ${DateFormat('dd MMM yyyy').format(now)}"
              );
            }),
            
            const SizedBox(height: 10),
            _settingsTile('☁️', 'Cloud Backup', FirebaseAuth.instance.currentUser?.email ?? '', null),
            const SizedBox(height: 10),
            _settingsTile('🚪', 'Log out', 'Log in again to restore your data', () => FirebaseAuth.instance.signOut()),
            const SizedBox(height: 10),
            _settingsTile('🔒', 'Fingerprint Lock', 'Enabled', null),
          ],
        ),
      ),
    );
  }

  Widget _buildStatBox(String val, String label, Color color) {
    return Expanded(
      child: BorderedContainer(
        backgroundColor: color,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(val, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.black)),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.black, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _settingsTile(String emoji, String title, String subtitle, VoidCallback? onTap) {
    return BorderedContainer(
      onTap: onTap,
      borderWidth: 2,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              color: AppColors.pastelYellow,
              border: Border.all(color: AppColors.black, width: 2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(child: Text(emoji, style: const TextStyle(fontSize: 20))),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppColors.black)),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.grayText)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.grayText),
        ],
      ),
    );
  }
}