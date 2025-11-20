import 'package:flutter/material.dart';
import '../../services/user_service.dart';

class AdviceRequestScreen extends StatefulWidget {
  final String motherId;
  final Map<String, dynamic> assignedProviders;

  const AdviceRequestScreen({
    Key? key,
    required this.motherId,
    required this.assignedProviders,
  }) : super(key: key);

  @override
  State<AdviceRequestScreen> createState() => _AdviceRequestScreenState();
}

class _AdviceRequestScreenState extends State<AdviceRequestScreen> {
  final UserService _userService = UserService();
  final TextEditingController _questionController = TextEditingController();

  String _selectedProviderType = 'physician';
  String _selectedCategory = 'pregnancy';
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final providerId = _selectedProviderType == 'physician'
        ? widget.assignedProviders['physicianId']
        : widget.assignedProviders['fpWorkerId'];

    final providerName = _selectedProviderType == 'physician'
        ? widget.assignedProviders['physicianName']
        : widget.assignedProviders['fpWorkerName'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Request Advice'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Provider Selection
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ask Advice From',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _selectedProviderType,
                        decoration: const InputDecoration(
                          labelText: 'Select Provider',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          if (widget.assignedProviders['physicianId'] != null)
                            const DropdownMenuItem(
                              value: 'physician',
                              child: Text('Physician'),
                            ),
                          if (widget.assignedProviders['fpWorkerId'] != null)
                            const DropdownMenuItem(
                              value: 'fpworker',
                              child: Text('FP Worker'),
                            ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedProviderType = value!;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      if (providerName != null)
                        ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                _selectedProviderType == 'physician'
                                    ? Colors.blue
                                    : Colors.green,
                            child: Text(
                              providerName[0],
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          title: Text(providerName),
                          subtitle: Text(_selectedProviderType == 'physician'
                              ? 'Medical advice'
                              : 'Family planning advice'),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Category Selection
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Advice Category',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _selectedCategory,
                        decoration: const InputDecoration(
                          labelText: 'Select Category',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'pregnancy',
                            child: Text('Pregnancy & Childbirth'),
                          ),
                          DropdownMenuItem(
                            value: 'nutrition',
                            child: Text('Nutrition & Diet'),
                          ),
                          DropdownMenuItem(
                            value: 'health',
                            child: Text('Health & Wellness'),
                          ),
                          DropdownMenuItem(
                            value: 'medication',
                            child: Text('Medication & Treatment'),
                          ),
                          DropdownMenuItem(
                            value: 'lifestyle',
                            child: Text('Lifestyle & Exercise'),
                          ),
                          DropdownMenuItem(
                            value: 'general',
                            child: Text('General Questions'),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedCategory = value!;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Question Input
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Your Question*',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _questionController,
                        decoration: const InputDecoration(
                          hintText:
                              'Type your question here...\n\nExamples:\n• Is this symptom normal during pregnancy?\n• What foods should I avoid?\n• When should I be concerned about...?',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.all(16),
                        ),
                        maxLines: 8,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submitAdviceRequest,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Send Advice Request',
                          style: TextStyle(fontSize: 16),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitAdviceRequest() async {
    if (_questionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your question'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final providerId = _selectedProviderType == 'physician'
        ? widget.assignedProviders['physicianId']
        : widget.assignedProviders['fpWorkerId'];

    if (providerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No provider selected'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await _userService.requestAdvice(
        motherId: widget.motherId,
        providerId: providerId,
        providerType: _selectedProviderType,
        question: _questionController.text.trim(),
        category: _selectedCategory,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Advice request sent successfully! Your provider will respond soon.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error sending advice request: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }
}
