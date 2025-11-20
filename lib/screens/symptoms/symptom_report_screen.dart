import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/symptom_service.dart';
import '../../models/symptom_model.dart';

class SymptomReportScreen extends StatefulWidget {
  const SymptomReportScreen({super.key});

  @override
  State<SymptomReportScreen> createState() => _SymptomReportScreenState();
}

class _SymptomReportScreenState extends State<SymptomReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final SymptomService _symptomService = SymptomService();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  String _selectedSeverity = 'mild';
  String _selectedPhysicianId = '';
  String _selectedPhysicianName = '';

  List<String> _commonSymptoms = [
    'Headache',
    'Nausea',
    'Back Pain',
    'Swelling',
    'Fatigue',
    'Dizziness',
    'Shortness of Breath',
    'Chest Pain',
    'Bleeding',
    'Fever',
    'Abdominal Pain',
    'Heartburn',
    'Constipation',
    'Insomnia',
    'Anxiety'
  ];

  List<String> _selectedSymptoms = [];
  List<Map<String, dynamic>> _physicians = [];
  bool _isLoading = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadPhysicians();
  }

  void _loadPhysicians() async {
    try {
      final physicians = await _symptomService.getAvailablePhysicians();
      setState(() {
        _physicians = physicians;
        if (_physicians.isNotEmpty) {
          _selectedPhysicianId = _physicians.first['id'];
          _selectedPhysicianName = _physicians.first['name'];
        }
        _isLoading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load physicians: $e')),
      );
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _submitSymptom() async {
    if (_formKey.currentState!.validate() && _selectedPhysicianId.isNotEmpty) {
      setState(() {
        _isSubmitting = true;
      });

      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      try {
        final symptom = Symptom(
          motherId: authProvider.user!.uid,
          motherName: authProvider.userData?['fullName'] ?? 'Mother',
          physicianId: _selectedPhysicianId,
          physicianName: _selectedPhysicianName,
          title: _titleController.text,
          description: _descriptionController.text,
          severity: _selectedSeverity,
          status: 'pending',
          reportedAt: DateTime.now(),
          symptoms: _selectedSymptoms,
          additionalInfo: {
            'contactNumber': authProvider.userData?['phoneNumber'] ?? '',
            'gestationalAge': authProvider.userData?['gestationalAge'] ?? '',
            'bloodGroup': authProvider.userData?['bloodGroup'] ?? '',
          },
        );

        await _symptomService.reportSymptom(symptom);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Symptom reported successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pop(context);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error reporting symptom: $e'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        setState(() {
          _isSubmitting = false;
        });
      }
    } else if (_selectedPhysicianId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a physician'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Symptoms'),
        backgroundColor: const Color(0xFF2E7D32),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Physician Selection
                      const Text(
                        'Select Physician:',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: DropdownButton<String>(
                          value: _selectedPhysicianId,
                          isExpanded: true,
                          underline: const SizedBox(),
                          items: _physicians
                              .map<DropdownMenuItem<String>>((physician) {
                            return DropdownMenuItem<String>(
                              value: physician['id'],
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    physician['name'],
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    '${physician['specialization']} - ${physician['hospital']}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (String? value) {
                            if (value != null) {
                              setState(() {
                                _selectedPhysicianId = value;
                                _selectedPhysicianName = _physicians.firstWhere(
                                    (physician) =>
                                        physician['id'] == value)['name'];
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Symptom Title
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Symptom Title *',
                          border: OutlineInputBorder(),
                          hintText: 'e.g., Severe Headache',
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter a title for your symptom';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // Severity
                      const Text(
                        'Severity Level:',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment<String>(
                            value: 'mild',
                            label: Text('Mild'),
                            icon: Icon(Icons.sentiment_satisfied),
                          ),
                          ButtonSegment<String>(
                            value: 'moderate',
                            label: Text('Moderate'),
                            icon: Icon(Icons.sentiment_neutral),
                          ),
                          ButtonSegment<String>(
                            value: 'severe',
                            label: Text('Severe'),
                            icon: Icon(Icons.sentiment_very_dissatisfied),
                          ),
                        ],
                        selected: {_selectedSeverity},
                        onSelectionChanged: (Set<String> newSelection) {
                          setState(() {
                            _selectedSeverity = newSelection.first;
                          });
                        },
                      ),
                      const SizedBox(height: 24),

                      // Common Symptoms Checklist
                      const Text(
                        'Select Your Symptoms:',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        children: _commonSymptoms.map((symptom) {
                          return FilterChip(
                            label: Text(symptom),
                            selected: _selectedSymptoms.contains(symptom),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _selectedSymptoms.add(symptom);
                                } else {
                                  _selectedSymptoms.remove(symptom);
                                }
                              });
                            },
                            checkmarkColor: Colors.white,
                            selectedColor: const Color(0xFF2E7D32),
                            labelStyle: TextStyle(
                              color: _selectedSymptoms.contains(symptom)
                                  ? Colors.white
                                  : Colors.black,
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 24),

                      // Description
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          labelText: 'Detailed Description *',
                          border: OutlineInputBorder(),
                          hintText:
                              'Describe your symptoms in detail, including when they started, how often they occur, and any factors that make them better or worse...',
                          alignLabelWithHint: true,
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please describe your symptoms in detail';
                          }
                          if (value.length < 10) {
                            return 'Please provide a more detailed description (at least 10 characters)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 30),

                      // Submit Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : _submitSymptom,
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
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white),
                                  ),
                                )
                              : const Text(
                                  'Submit Symptom Report',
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
}
