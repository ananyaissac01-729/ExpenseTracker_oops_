import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:oops/models/expense.dart';
import 'package:flutter/foundation.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Real-time stream of expenses
  Stream<List<Expense>> get expenses {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      debugPrint("DEBUG: No user logged in. Stream is empty.");
      return Stream.value([]);
    }

    return _db
        .collection('users')
        .doc(user.uid)
        .collection('expenses')
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Expense.fromMap(doc.data()))
            .toList());
  }

  // Save Expense to Cloud
  Future<void> saveExpense(Expense expense) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      
      if (user == null) {
        debugPrint("❌ CLOUD ERROR: You are not logged in! Login first.");
        return;
      }

      debugPrint("🚀 CLOUD: Attempting to save to users/${user.uid}/expenses/${expense.id}");

      await _db
          .collection('users')
          .doc(user.uid)
          .collection('expenses')
          .doc(expense.id)
          .set(expense.toMap());

      debugPrint("✅ CLOUD: Save Successful!");
    } catch (e) {
      debugPrint("❌ CLOUD ERROR: $e");
    }
  }

  // Delete from Cloud
  Future<void> deleteExpense(String id) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      await _db.collection('users').doc(user.uid).collection('expenses').doc(id).delete();
      debugPrint("🗑️ CLOUD: Delete Successful!");
    } catch (e) {
      debugPrint("❌ CLOUD DELETE ERROR: $e");
    }
  }
}