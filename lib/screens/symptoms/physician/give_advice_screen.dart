import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/symptom_service.dart';
import '../../../models/advice_model.dart';
import '../../../models/symptom_model.dart';

class GiveAdviceScreen extends StatefulWidget {
  final Symptom symptom;

  const GiveAdviceScreen({super.key, required this.symptom});

  @override
  State<GiveAdviceScreen> createState() => _GiveAdviceScreenState();
}

class _GiveAdviceScreenState extends State<GiveAdviceScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _adviceController = TextEditingController();
  final TextEditingController _prescriptionController = TextEditingController();
  final TextEditingController _followUpController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  String _selectedPriority = 'medium';
  bool _isSubmitting = false;
  final SymptomService _symptomService = SymptomService();

  void _submitAdvice() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isSubmitting = true;
      });

      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      try {
        final advice = Advice(
          symptomId: widget.symptom.id!,
          physicianId: authProvider.user!.uid,
          physicianName: authProvider.userData?['fullName'] ?? 'Physician',
          motherId: widget.symptom.motherId,
          motherName: widget.symptom.motherName,
          adviceText: _adviceController.text,
          prescription: _prescriptionController.text.isEmpty
              ? null
              : _prescriptionController.text,
          followUpDate: _followUpController.text.isEmpty
              ? null
              : _followUpController.text,
          givenAt: DateTime.now(),
          priority: _selectedPriority,
          notes: _notesController.text.isEmpty ? null : _notesController.text,
        );

        await _symptomService.giveAdvice(advice);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Advice sent successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pop(context);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sending advice: $e'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Give Medical Advice'),
        backgroundColor: const Color(0xFF2E7D32),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Symptom Information Card
                Card(
                  color: Colors.grey.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Patient Symptom Report',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2E7D32),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildInfoRow('Patient:', widget.symptom.motherName),
                        _buildInfoRow('Symptom:', widget.symptom.title),
                        _buildInfoRow(
                            'Severity:', widget.symptom.severity.toUpperCase()),
                        _buildInfoRow(
                            'Description:', widget.symptom.description),
                        if (widget.symptom.symptoms != null &&
                            widget.symptom.symptoms!.isNotEmpty)
                          _buildInfoRow('Reported Symptoms:',
                              widget.symptom.symptoms!.join(', ')),
                        _buildInfoRow('Reported Date:',
                            _formatDate(widget.symptom.reportedAt)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Priority Selection
                const Text(
                  'Priority Level:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment<String>(
                      value: 'low',
                      label: Text('Low'),
                      icon: Icon(Icons.arrow_downward),
                    ),
                    ButtonSegment<String>(
                      value: 'medium',
                      label: Text('Medium'),
                      icon: Icon(Icons.remove),
                    ),
                    ButtonSegment<String>(
                      value: 'high',
                      label: Text('High'),
                      icon: Icon(Icons.arrow_upward),
                    ),
                  ],
                  selected: {_selectedPriority},
                  onSelectionChanged: (Set<String> newSelection) {
                    setState(() {
                      _selectedPriority = newSelection.first;
                    });
                  },
                ),
                const SizedBox(height: 24),

                // Medical Advice
                TextFormField(
                  controller: _adviceController,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'Medical Advice *',
                    border: OutlineInputBorder(),
                    hintText:
                        'Provide detailed medical advice, recommendations, and any immediate actions the patient should take...',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please provide medical advice';
                    }
                    if (value.length < 20) {
                      return 'Please provide more detailed advice (at least 20 characters)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),

                // Prescription (Optional)
                TextFormField(
                  controller: _prescriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Prescription (Optional)',
                    border: OutlineInputBorder(),
                    hintText: 'Medications, dosage, frequency, duration...',
                  ),
                ),
                const SizedBox(height: 20),

                // Follow-up Date (Optional)
                TextFormField(
                  controller: _followUpController,
                  decoration: const InputDecoration(
                    labelText: 'Follow-up Date (Optional)',
                    border: OutlineInputBorder(),
                    hintText: 'e.g., 2024-12-31 or "2 weeks from now"',
                    prefixIcon: Icon(Icons.calendar_today),
                  ),
                ),
                const SizedBox(height: 20),

                // Additional Notes (Optional)
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Additional Notes (Optional)',
                    border: OutlineInputBorder(),
                    hintText: 'Any additional comments or observations...',
                  ),
                ),
                const SizedBox(height: 30),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submitAdvice,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E7D32),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Text(
                            'Send Advice to Patient',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
