import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // ADDED: Import for Timestamp
import '../../providers/auth_provider.dart';
import '../../services/mother_service.dart';

class MotherDashboard extends StatefulWidget {
  const MotherDashboard({super.key});

  @override
  State<MotherDashboard> createState() => _MotherDashboardState();
}

class _MotherDashboardState extends State<MotherDashboard> {
  int _selectedIndex = 0;
  final MotherService _motherService = MotherService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mother Portal'),
        backgroundColor: Colors.pink[600],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              context.read<AuthProvider>().logout();
              context.go('/');
            },
          ),
        ],
      ),
      body: _buildContent(_selectedIndex),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today), label: 'Appointments'),
          BottomNavigationBarItem(
              icon: Icon(Icons.health_and_safety), label: 'Symptoms'),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat'),
        ],
      ),
    );
  }

  Widget _buildContent(int index) {
    switch (index) {
      case 0:
        return _MotherHomeContent(motherService: _motherService);
      case 1:
        return _AppointmentsContent(motherService: _motherService);
      case 2:
        return _SymptomsContent(motherService: _motherService);
      case 3:
        return _ChatContent(motherService: _motherService);
      default:
        return const SizedBox();
    }
  }
}

class _MotherHomeContent extends StatelessWidget {
  final MotherService motherService;

  const _MotherHomeContent({required this.motherService});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: StreamBuilder(
          stream: motherService.getMotherProfileStream(),
          builder: (context, snapshot) {
            final profile =
                snapshot.data?.data() as Map<String, dynamic>? ?? {};
            final pregnancyWeek = profile['pregnancyWeek'] ?? 0;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => _showEmergencyDialog(context, motherService),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.pink[400]!,
                          Colors.pink[700]!
                        ], // FIXED: Added ! for non-null
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: const Row(
                      children: [
                        Icon(Icons.warning, color: Colors.white, size: 40),
                        SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Emergency Alert',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16),
                              ),
                              Text(
                                'Tap for immediate help',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Your Pregnancy Progress',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                _ProgressCard(
                  week: pregnancyWeek,
                  totalWeeks: 40,
                  motherName: profile['fullName'] ?? 'Mother',
                ),
                const SizedBox(height: 24),
                Text(
                  'Assigned Providers',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                FutureBuilder(
                  future: Future.wait([
                    motherService.getAssignedPhysician() ?? Future.value(null),
                    motherService.getAssignedFPWorker() ?? Future.value(null),
                  ]),
                  builder: (context, snapshot) {
                    final physician = snapshot.data?[0];
                    final fpWorker = snapshot.data?[1];

                    return Column(
                      children: [
                        if (physician != null)
                          _ProviderCard(
                            name: physician['fullName'] ?? 'Unknown',
                            role: 'Physician',
                            specialization:
                                physician['specialization'] ?? 'N/A',
                            color: Colors.blue,
                          ),
                        if (fpWorker != null) const SizedBox(height: 12),
                        if (fpWorker != null)
                          _ProviderCard(
                            name: fpWorker['fullName'] ?? 'Unknown',
                            role: 'FP Worker',
                            specialization: fpWorker['area'] ?? 'N/A',
                            color: Colors.orange,
                          ),
                      ],
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _showEmergencyDialog(BuildContext context, MotherService service) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report Emergency'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Describe your emergency:'),
            SizedBox(height: 16),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              service.reportEmergency('Immediate medical assistance needed');
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Emergency alert sent to healthcare team')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Send Alert'),
          ),
        ],
      ),
    );
  }
}

class _ProviderCard extends StatelessWidget {
  final String name;
  final String role;
  final String specialization;
  final Color color;

  const _ProviderCard({
    required this.name,
    required this.role,
    required this.specialization,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color,
              child: Text(name[0], style: const TextStyle(color: Colors.white)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('$role • $specialization',
                      style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final int week;
  final int totalWeeks;
  final String motherName;

  const _ProgressCard({
    required this.week,
    required this.totalWeeks,
    required this.motherName,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Week $week of $totalWeeks',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: week / totalWeeks,
                minHeight: 8,
                backgroundColor: Colors.grey[300],
                // FIXED: Added ! for non-null color
                valueColor: AlwaysStoppedAnimation<Color>(Colors.pink[400]!),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppointmentsContent extends StatefulWidget {
  final MotherService motherService;

  const _AppointmentsContent({required this.motherService});

  @override
  State<_AppointmentsContent> createState() => _AppointmentsContentState();
}

class _AppointmentsContentState extends State<_AppointmentsContent> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Your Appointments',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              ElevatedButton.icon(
                onPressed: () => _showBookingDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('Book'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder(
              stream: widget.motherService.getAppointments(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No appointments booked'));
                }

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final appointment = snapshot.data!.docs[index];
                    final data = appointment.data() as Map<String, dynamic>;
                    // FIXED: Added proper type casting for Timestamp
                    final timestamp = data['appointmentDate'];
                    final date = timestamp != null
                        ? (timestamp as Timestamp).toDate()
                        : DateTime.now();

                    return _AppointmentCard(
                      date: '${date.month}/${date.day}/${date.year}',
                      time:
                          '${date.hour}:${date.minute.toString().padLeft(2, '0')}',
                      type: data['appointmentType'] ?? 'Checkup',
                      status: data['status'] ?? 'pending',
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showBookingDialog(BuildContext context) {
    final typeController = TextEditingController();
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Book Appointment'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: typeController,
                decoration:
                    const InputDecoration(labelText: 'Appointment Type'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                decoration: const InputDecoration(labelText: 'Notes'),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              // Booking logic would go here
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Appointment request sent')),
              );
            },
            child: const Text('Book'),
          ),
        ],
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  final String date;
  final String time;
  final String type;
  final String status;

  const _AppointmentCard({
    required this.date,
    required this.time,
    required this.type,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const Icon(Icons.calendar_today, color: Colors.pink),
        title: Text(type),
        subtitle: Text('$date at $time'),
        trailing: Chip(
          label: Text(status),
          // FIXED: Added ! for non-null color
          backgroundColor:
              status == 'confirmed' ? Colors.green[100]! : Colors.orange[100]!,
        ),
      ),
    );
  }
}

class _SymptomsContent extends StatefulWidget {
  final MotherService motherService;

  const _SymptomsContent({required this.motherService});

  @override
  State<_SymptomsContent> createState() => _SymptomsContentState();
}

class _SymptomsContentState extends State<_SymptomsContent> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Your Symptoms',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              ElevatedButton.icon(
                onPressed: () => _showReportDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('Report'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder(
              stream: widget.motherService.getSymptomReports(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No symptom reports'));
                }

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final report = snapshot.data!.docs[index];
                    final data = report.data() as Map<String, dynamic>;

                    return _SymptomReportCard(
                      symptoms: List<String>.from(data['symptoms'] ?? []),
                      severity: data['severity'] ?? 'mild',
                      description: data['description'] ?? '',
                      reviewed: data['reviewed'] ?? false,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showReportDialog(BuildContext context) {
    final descriptionController = TextEditingController();
    String selectedSeverity = 'mild';
    final List<String> commonSymptoms = [
      'Nausea',
      'Fatigue',
      'Back Pain',
      'Swelling',
      'Headache'
    ];
    List<String> selectedSymptoms = [];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Report Symptoms'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Select symptoms:'),
                Wrap(
                  spacing: 8,
                  children: commonSymptoms.map((symptom) {
                    return FilterChip(
                      label: Text(symptom),
                      selected: selectedSymptoms.contains(symptom),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            selectedSymptoms.add(symptom);
                          } else {
                            selectedSymptoms.remove(symptom);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                DropdownButton<String>(
                  value: selectedSeverity,
                  items: const [
                    DropdownMenuItem(value: 'mild', child: Text('Mild')),
                    DropdownMenuItem(
                        value: 'moderate', child: Text('Moderate')),
                    DropdownMenuItem(value: 'severe', child: Text('Severe')),
                  ],
                  onChanged: (value) {
                    setState(() => selectedSeverity = value!);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 3,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                widget.motherService.reportSymptoms(
                  symptoms: selectedSymptoms,
                  severity: selectedSeverity,
                  description: descriptionController.text,
                );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Symptoms reported')),
                );
              },
              child: const Text('Report'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SymptomReportCard extends StatelessWidget {
  final List<String> symptoms;
  final String severity;
  final String description;
  final bool reviewed;

  const _SymptomReportCard({
    required this.symptoms,
    required this.severity,
    required this.description,
    required this.reviewed,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Severity: $severity',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                if (reviewed)
                  const Chip(
                      label: Text('Reviewed'), backgroundColor: Colors.green)
                else
                  const Chip(
                      label: Text('Pending'), backgroundColor: Colors.orange),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: symptoms
                  .map((s) => Chip(
                        label: Text(s),
                        // FIXED: Added ! for non-null color
                        backgroundColor: Colors.pink[100]!,
                      ))
                  .toList(),
            ),
            const SizedBox(height: 8),
            Text(description, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _ChatContent extends StatefulWidget {
  final MotherService motherService;

  const _ChatContent({required this.motherService});

  @override
  State<_ChatContent> createState() => _ChatContentState();
}

class _ChatContentState extends State<_ChatContent> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Messages',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              children: [
                _ChatTile(
                  name: 'Your Physician',
                  lastMessage: 'See you next week!',
                  time: '2:30 PM',
                  onTap: () {},
                ),
                _ChatTile(
                  name: 'Your FP Worker',
                  lastMessage: 'How are you feeling today?',
                  time: '10:15 AM',
                  onTap: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatTile extends StatelessWidget {
  final String name;
  final String lastMessage;
  final String time;
  final VoidCallback onTap;

  const _ChatTile({
    required this.name,
    required this.lastMessage,
    required this.time,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(child: Text(name[0])),
        title: Text(name),
        subtitle:
            Text(lastMessage, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Text(time, style: const TextStyle(fontSize: 12)),
      ),
    );
  }
}
