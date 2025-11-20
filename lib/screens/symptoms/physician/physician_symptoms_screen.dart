import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/symptom_service.dart';
import '../../../models/symptom_model.dart';
import 'give_advice_screen.dart';

class PhysicianSymptomsScreen extends StatelessWidget {
  const PhysicianSymptomsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final symptomService = SymptomService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Patient Symptoms'),
        backgroundColor: const Color(0xFF2E7D32),
        elevation: 0,
        actions: [
          StreamBuilder<int>(
            stream:
                symptomService.getPendingSymptomsCount(authProvider.user!.uid),
            builder: (context, snapshot) {
              final pendingCount = snapshot.data ?? 0;
              if (pendingCount > 0) {
                return Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Badge(
                    label: Text(pendingCount.toString()),
                    child: const Icon(Icons.notifications),
                  ),
                );
              }
              return const SizedBox();
            },
          ),
        ],
      ),
      body: StreamBuilder<List<Symptom>>(
        stream: symptomService.getSymptomsForPhysician(authProvider.user!.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading symptoms',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    snapshot.error.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          final symptoms = snapshot.data ?? [];

          if (symptoms.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.medical_services,
                      size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 20),
                  const Text(
                    'No Symptoms Reported',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 40),
                    child: Text(
                      'Patient symptoms will appear here once they report them.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          // Separate pending and responded symptoms
          final pendingSymptoms =
              symptoms.where((s) => s.status == 'pending').toList();
          final respondedSymptoms =
              symptoms.where((s) => s.status == 'responded').toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (pendingSymptoms.isNotEmpty) ...[
                const Text(
                  'Pending Review',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(height: 8),
                ...pendingSymptoms
                    .map((symptom) => _SymptomCard(symptom: symptom)),
                const SizedBox(height: 24),
              ],
              if (respondedSymptoms.isNotEmpty) ...[
                const Text(
                  'Responded',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 8),
                ...respondedSymptoms
                    .map((symptom) => _SymptomCard(symptom: symptom)),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SymptomCard extends StatelessWidget {
  final Symptom symptom;

  const _SymptomCard({required this.symptom});

  // Add this helper method to fix the error
  static int _getSeverityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'severe':
        return 0xFFF44336; // Red
      case 'moderate':
        return 0xFFFF9800; // Orange
      case 'mild':
        return 0xFF4CAF50; // Green
      default:
        return 0xFF9E9E9E; // Grey
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with status and severity
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    symptom.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Color(_getSeverityColor(
                            symptom.severity)), // FIXED: Use helper method
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        symptom.severity.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: symptom.status == 'pending'
                            ? Colors.orange
                            : Colors.green,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        symptom.status.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Patient info
            Row(
              children: [
                const Icon(Icons.person, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  symptom.motherName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Description
            Text(
              symptom.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),

            // Selected symptoms
            if (symptom.symptoms != null && symptom.symptoms!.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: symptom.symptoms!.map((symptomItem) {
                  return Chip(
                    label: Text(symptomItem),
                    backgroundColor: Colors.blue.shade50,
                    labelStyle: const TextStyle(fontSize: 12),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
            ],

            // Footer with date and action button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Reported: ${_formatDate(symptom.reportedAt)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                if (symptom.status == 'pending')
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              GiveAdviceScreen(symptom: symptom),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E7D32),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Give Advice',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
