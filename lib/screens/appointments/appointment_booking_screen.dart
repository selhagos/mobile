import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/user_service.dart';
import '../../services/mother_service.dart';

class AppointmentBookingScreen extends StatefulWidget {
  final String motherId;
  final Map<String, dynamic> assignedProviders;

  const AppointmentBookingScreen({
    Key? key,
    required this.motherId,
    required this.assignedProviders,
  }) : super(key: key);

  @override
  State<AppointmentBookingScreen> createState() =>
      _AppointmentBookingScreenState();
}

class _AppointmentBookingScreenState extends State<AppointmentBookingScreen> {
  final UserService _userService = UserService();
  final MotherService _motherService = MotherService();
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _symptomsController = TextEditingController();

  String _selectedProviderType = 'physician';
  String _selectedType = 'checkup';
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 9, minute: 0);
  bool _isLoading = false;
  bool _hasAssignedPhysician = true;
  bool _hasAssignedFPWorker = true;
  bool _checkingAssignments = true;

  @override
  void initState() {
    super.initState();
    _checkProviderAssignments();
  }

  Future<void> _checkProviderAssignments() async {
    try {
      bool hasPhysician = await _motherService.hasAssignedPhysician();
      // For FP Worker, we can check if the ID exists in assignedProviders
      bool hasFPWorker = widget.assignedProviders['fpWorkerId'] != null;

      setState(() {
        _hasAssignedPhysician = hasPhysician;
        _hasAssignedFPWorker = hasFPWorker;
        _checkingAssignments = false;

        // Set default provider type based on availability
        if (!_hasAssignedPhysician && _hasAssignedFPWorker) {
          _selectedProviderType = 'fpworker';
        }
      });
    } catch (e) {
      print('❌ Error checking provider assignments: $e');
      setState(() {
        _checkingAssignments = false;
      });
    }
  }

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
        title: const Text('Book Appointment'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: _checkingAssignments
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ✅ FIXED: No Provider Assigned Warning
                    if (!_hasAssignedPhysician && !_hasAssignedFPWorker)
                      _buildNoProviderCard(),

                    // Provider Selection
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Select Provider',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 12),
                            AbsorbPointer(
                              absorbing: !_hasAssignedPhysician &&
                                  !_hasAssignedFPWorker,
                              child: Opacity(
                                opacity: (_hasAssignedPhysician ||
                                        _hasAssignedFPWorker)
                                    ? 1.0
                                    : 0.6,
                                child: DropdownButtonFormField<String>(
                                  value: _selectedProviderType,
                                  decoration: const InputDecoration(
                                    labelText: 'Provider Type',
                                    border: OutlineInputBorder(),
                                  ),
                                  items: [
                                    if (widget.assignedProviders[
                                                'physicianId'] !=
                                            null &&
                                        _hasAssignedPhysician)
                                      const DropdownMenuItem(
                                        value: 'physician',
                                        child: Text('Physician'),
                                      ),
                                    if (widget.assignedProviders[
                                                'fpWorkerId'] !=
                                            null &&
                                        _hasAssignedFPWorker)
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
                              ),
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
                                subtitle: Text(
                                    _selectedProviderType == 'physician'
                                        ? 'Physician'
                                        : 'FP Worker'),
                              ),
                            if (providerName == null)
                              const ListTile(
                                leading:
                                    Icon(Icons.person_off, color: Colors.grey),
                                title: Text('No provider available'),
                                subtitle: Text('Please contact administrator'),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Appointment Type
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Appointment Details',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 12),
                            AbsorbPointer(
                              absorbing: !_hasAssignedPhysician &&
                                  !_hasAssignedFPWorker,
                              child: Opacity(
                                opacity: (_hasAssignedPhysician ||
                                        _hasAssignedFPWorker)
                                    ? 1.0
                                    : 0.6,
                                child: DropdownButtonFormField<String>(
                                  value: _selectedType,
                                  decoration: const InputDecoration(
                                    labelText: 'Appointment Type',
                                    border: OutlineInputBorder(),
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'checkup',
                                      child: Text('Regular Checkup'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'consultation',
                                      child: Text('Consultation'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'followup',
                                      child: Text('Follow-up'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'emergency',
                                      child: Text('Emergency'),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedType = value!;
                                    });
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Date and Time Selection
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Preferred Date & Time',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 12),
                            AbsorbPointer(
                              absorbing: !_hasAssignedPhysician &&
                                  !_hasAssignedFPWorker,
                              child: Opacity(
                                opacity: (_hasAssignedPhysician ||
                                        _hasAssignedFPWorker)
                                    ? 1.0
                                    : 0.6,
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: InkWell(
                                        onTap: _selectDate,
                                        child: InputDecorator(
                                          decoration: const InputDecoration(
                                            labelText: 'Date',
                                            border: OutlineInputBorder(),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(DateFormat('MMM dd, yyyy')
                                                  .format(_selectedDate)),
                                              const Icon(Icons.calendar_today),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: InkWell(
                                        onTap: _selectTime,
                                        child: InputDecorator(
                                          decoration: const InputDecoration(
                                            labelText: 'Time',
                                            border: OutlineInputBorder(),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(_selectedTime
                                                  .format(context)),
                                              const Icon(Icons.access_time),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Reason and Symptoms
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Additional Information',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 12),
                            AbsorbPointer(
                              absorbing: !_hasAssignedPhysician &&
                                  !_hasAssignedFPWorker,
                              child: Opacity(
                                opacity: (_hasAssignedPhysician ||
                                        _hasAssignedFPWorker)
                                    ? 1.0
                                    : 0.6,
                                child: TextField(
                                  controller: _reasonController,
                                  decoration: const InputDecoration(
                                    labelText: 'Reason for Appointment*',
                                    border: OutlineInputBorder(),
                                    hintText:
                                        'Please describe why you need this appointment...',
                                  ),
                                  maxLines: 3,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            AbsorbPointer(
                              absorbing: !_hasAssignedPhysician &&
                                  !_hasAssignedFPWorker,
                              child: Opacity(
                                opacity: (_hasAssignedPhysician ||
                                        _hasAssignedFPWorker)
                                    ? 1.0
                                    : 0.6,
                                child: TextField(
                                  controller: _symptomsController,
                                  decoration: const InputDecoration(
                                    labelText: 'Current Symptoms (Optional)',
                                    border: OutlineInputBorder(),
                                    hintText:
                                        'Describe any symptoms you are experiencing...',
                                  ),
                                  maxLines: 2,
                                ),
                              ),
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
                        onPressed:
                            (_hasAssignedPhysician || _hasAssignedFPWorker)
                                ? (_isLoading ? null : _submitAppointment)
                                : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              (_hasAssignedPhysician || _hasAssignedFPWorker)
                                  ? Colors.green
                                  : Colors.grey,
                          foregroundColor: Colors.white,
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : Text(
                                (_hasAssignedPhysician || _hasAssignedFPWorker)
                                    ? 'Request Appointment'
                                    : 'No Provider Assigned',
                                style: const TextStyle(fontSize: 16),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  // ✅ NEW: Widget for no provider assigned
  Widget _buildNoProviderCard() {
    return Card(
      color: Colors.orange[50],
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber, color: Colors.orange[800]),
                const SizedBox(width: 8),
                Text(
                  'No Provider Assigned',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.orange[800],
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'You need to have a physician or FP worker assigned to book appointments.',
              style: TextStyle(
                color: Colors.orange[700],
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _requestProviderAssignment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Request Provider Assignment'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _submitAppointment() async {
    if (_reasonController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please provide a reason for the appointment'),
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

    // Double-check provider assignment
    if ((_selectedProviderType == 'physician' && !_hasAssignedPhysician) ||
        (_selectedProviderType == 'fpworker' && !_hasAssignedFPWorker)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No provider assigned. Please contact administrator.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Combine date and time
      final appointmentDateTime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      await _userService.requestAppointment(
        motherId: widget.motherId,
        providerId: providerId,
        providerType: _selectedProviderType,
        type: _selectedType,
        preferredDate: appointmentDateTime,
        reason: _reasonController.text.trim(),
        symptoms:
            _symptomsController.text.isEmpty ? null : _symptomsController.text,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Appointment requested successfully! Your provider will confirm.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error requesting appointment: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // ✅ NEW: Request provider assignment
  Future<void> _requestProviderAssignment() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _motherService.requestPhysicianAssignment();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Provider assignment requested successfully!'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Error requesting provider assignment: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _symptomsController.dispose();
    super.dispose();
  }
}
