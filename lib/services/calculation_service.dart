import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../models/calculation.dart';

class CalculationService {
  // Connect to our own Firebase Realtime Database.
  static const String databaseUrl =
      'https://mini-calculator-cs495-default-rtdb.firebaseio.com/';

  // All calculations will be stored under the "calculations" node.
  final DatabaseReference _calculationsRef = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: databaseUrl,
  ).ref('calculations');

  // Save a new calculation.
  Future<String> addCalculation({
    required String expression,
    required double result,
    String? imageUrl,
  }) async {
    // Generate a unique Firebase ID.
    final newCalculationRef = _calculationsRef.push();

    // Create a Calculation object.
    final calculation = Calculation(
      id: newCalculationRef.key!,
      expression: expression,
      result: result,
      createdAt: DateTime.now(),
      imageUrl: imageUrl,
    );

    // Save the calculation in Firebase.
    await newCalculationRef.set(calculation.toMap());

    return newCalculationRef.key!;
  }

  // Retrieve all saved calculations.
  Stream<List<Calculation>> getCalculations() {
    return _calculationsRef.onValue.map((event) {
      final calculations = <Calculation>[];

      for (final child in event.snapshot.children) {
        final data = child.value;

        if (data is Map && child.key != null) {
          calculations.add(Calculation.fromMap(child.key!, data));
        }
      }

      // Show the newest calculation first.
      calculations.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return calculations;
    });
  }

  // Delete a calculation from Firebase.
  Future<void> deleteCalculation(String calculationId) async {
    await _calculationsRef.child(calculationId).remove();
  }
}
