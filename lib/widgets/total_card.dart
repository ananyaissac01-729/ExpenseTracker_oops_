import 'package:flutter/material.dart';
import 'package:oops/constants/app_colors.dart';

class TotalCard extends StatelessWidget {
  final int totalAmount;
  final int transactionCount;
  final int monthSpent;
  final String label; // Allows switching between "Total Spent" and "Remaining Balance"

  const TotalCard({
    super.key,
    required this.totalAmount,
    required this.transactionCount,
    required this.monthSpent,
    this.label = "Remaining Balance",
  });

  @override
  Widget build(BuildContext context) {
    // Check if user has spent more than they earned
    final bool isOverspent = totalAmount < 0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isOverspent 
              ? [AppColors.pastelPink, const Color(0xFFFF8A8A)] // Reddish gradient if overspent
              : [AppColors.pastelGreen, AppColors.pastelPink], // Normal aesthetic gradient
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.black, width: 3),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: AppColors.black,
            offset: Offset(4, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.black,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                isOverspent ? '-₹${totalAmount.abs()}' : '₹$totalAmount',
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w700,
                  color: isOverspent ? Colors.red.shade900 : AppColors.black,
                  height: 1.1,
                ),
              ),
              if (isOverspent)
                const Padding(
                  padding: EdgeInsets.only(left: 8.0),
                  child: Text('⚠️', style: TextStyle(fontSize: 24)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildSmallChip('$transactionCount items'),
              _buildSmallChip('Spent this month: ₹$monthSpent'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSmallChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.white.withAlpha(180),
        border: Border.all(color: AppColors.black, width: 1.5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          color: AppColors.black,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}