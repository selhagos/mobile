import 'package:cloud_firestore/cloud_firestore.dart'; // THIS MUST BE AT THE TOP
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/physician_service.dart';

class PhysicianDashboard extends StatefulWidget {
  const PhysicianDashboard({super.key});

  @override
  State<PhysicianDashboard> createState() => _PhysicianDashboardState();
}

class _PhysicianDashboardState extends State<PhysicianDashboard> {
  int _selectedIndex = 0;
  final PhysicianService _physicianService = PhysicianService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Physician Portal'),
        backgroundColor: Colors.blue[700],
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
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.group), label: 'Patients'),
          BottomNavigationBarItem(
              icon: Icon(Icons.assignment), label: 'Reports'),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat'),
        ],
      ),
    );
  }

  Widget _buildContent(int index) {
    switch (index) {
      case 0:
        return _PhysicianHomeContent(physicianService: _physicianService);
      case 1:
        return _PatientsContent(physicianService: _physicianService);
      case 2:
        return _ReportsContent(physicianService: _physicianService);
      case 3:
        return _ChatContent(physicianService: _physicianService);
      default:
        return const SizedBox();
    }
  }
}

class _PhysicianHomeContent extends StatelessWidget {
  final PhysicianService physicianService;

  const _PhysicianHomeContent({required this.physicianService});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder(
          future: physicianService.getPhysicianProfile(),
          builder: (context, snapshot) {
            final profile = snapshot.data ?? {};
            final name = profile['fullName'] ?? 'Doctor';

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, Dr. ${name.split(' ').last}',
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                FutureBuilder<Map<String, dynamic>>(
                  future: physicianService.getDashboardStats(),
                  builder: (context, statsSnapshot) {
                    final stats = statsSnapshot.data ?? {};
                    return GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      children: [
                        _StatCard(
                          title: 'Assigned Mothers',
                          count: '${stats['assignedMothers'] ?? 0}',
                          color: Colors.pink,
                        ),
                        _StatCard(
                          title: 'Appointments Today',
                          count: '${stats['appointmentsToday'] ?? 0}',
                          color: Colors.blue,
                        ),
                        _StatCard(
                          title: 'Pending Reports',
                          count: '${stats['pendingReports'] ?? 0}',
                          color: Colors.orange,
                        ),
                        _StatCard(
                          title: 'Alerts',
                          count: '0',
                          color: Colors.red,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),
                Text(
                  'Today\'s Appointments',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                FutureBuilder<List<Map<String, dynamic>>>(
                  future: physicianService.getTodayAppointments(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const CircularProgressIndicator();
                    }

                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Text('No appointments today');
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      itemCount: snapshot.data!.length,
                      itemBuilder: (context, index) {
                        final appointment = snapshot.data![index];
                        // FIXED: Added proper type casting for Timestamp
                        final timestamp = appointment['appointmentDate'];
                        final date = timestamp != null
                            ? (timestamp as Timestamp).toDate()
                            : DateTime.now();

                        return _AppointmentPreviewCard(
                          motherId: appointment['motherId'],
                          appointmentType:
                              appointment['appointmentType'] ?? 'Checkup',
                          date: date,
                          physicianService: physicianService,
                        );
                      },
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

  Widget _StatCard({
    required String title,
    required String count,
    required Color color,
  }) {
    return Card(
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              count,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 8),
            Text(title, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _AppointmentPreviewCard extends StatelessWidget {
  final String motherId;
  final String appointmentType;
  final DateTime date;
  final PhysicianService physicianService;

  const _AppointmentPreviewCard({
    required this.motherId,
    required this.appointmentType,
    required this.date,
    required this.physicianService,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: physicianService.getMotherDetails(motherId),
      builder: (context, snapshot) {
        final mother = snapshot.data ?? {};
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(mother['fullName'] ?? 'Unknown'),
            subtitle: Text(
                '$appointmentType - ${date.hour}:${date.minute.toString().padLeft(2, '0')}'),
            trailing: ElevatedButton(
              onPressed: () {},
              child: const Text('View'),
            ),
          ),
        );
      },
    );
  }
}

class _PatientsContent extends StatelessWidget {
  final PhysicianService physicianService;

  const _PatientsContent({required this.physicianService});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Patients',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder(
              stream: physicianService.getAssignedMothers(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No patients assigned'));
                }

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final mother = snapshot.data!.docs[index];
                    final data = mother.data() as Map<String, dynamic>;

                    return _PatientCard(
                      motherId: mother.id,
                      name: data['fullName'] ?? 'Unknown',
                      pregnancyWeek: data['pregnancyWeek'] ?? 0,
                      age: data['age'] ?? 0,
                      physicianService: physicianService,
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
}

class _PatientCard extends StatelessWidget {
  final String motherId;
  final String name;
  final int pregnancyWeek;
  final int age;
  final PhysicianService physicianService;

  const _PatientCard({
    required this.motherId,
    required this.name,
    required this.pregnancyWeek,
    required this.age,
    required this.physicianService,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                Chip(label: Text('$pregnancyWeek weeks')),
              ],
            ),
            const SizedBox(height: 8),
            Text('Age: $age years'),
            const SizedBox(height: 12),
            Row(
              children: [
                ElevatedButton(
                  onPressed: () => _showSymptomReports(context),
                  child: const Text('View Symptoms'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _showAddNoteDialog(context),
                  child: const Text('Add Note'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showSymptomReports(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => StreamBuilder(
        stream: physicianService.getMotherSymptomReports(motherId),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.data!.docs.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Text('No symptom reports'),
            );
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final report = snapshot.data!.docs[index];
              final data = report.data() as Map<String, dynamic>;

              return ListTile(
                title: Text((data['symptoms'] as List?)?.join(', ') ??
                    'Unknown symptoms'),
                subtitle: Text('Severity: ${data['severity']}'),
                trailing: data['reviewed'] == true
                    ? const Icon(Icons.check, color: Colors.green)
                    : null,
              );
            },
          );
        },
      ),
    );
  }

  void _showAddNoteDialog(BuildContext context) {
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Clinical Note'),
        content: TextField(
          controller: noteController,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'Enter your clinical notes',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              // Save note logic
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Note saved')),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _ReportsContent extends StatefulWidget {
  final PhysicianService physicianService;

  const _ReportsContent({required this.physicianService});

  @override
  State<_ReportsContent> createState() => _ReportsContentState();
}

class _ReportsContentState extends State<_ReportsContent> {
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
                'Health Reports',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              ElevatedButton.icon(
                onPressed: () => _showCreateReportDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('New Report'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder(
              stream: widget.physicianService.getHealthReports(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No reports created'));
                }

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final report = snapshot.data!.docs[index];
                    final data = report.data() as Map<String, dynamic>;

                    return FutureBuilder<Map<String, dynamic>>(
                      future: widget.physicianService
                          .getMotherDetails(data['motherId']),
                      builder: (context, motherSnapshot) {
                        final mother = motherSnapshot.data ?? {};
                        return _ReportTile(
                          patient: mother['fullName'] ?? 'Unknown',
                          type: data['reportType'] ?? 'Report',
                          // FIXED: Added proper type casting for Timestamp
                          date: _getDateFromTimestamp(data['createdAt']),
                        );
                      },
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

  // ADDED: Helper method to safely convert Timestamp to DateTime
  DateTime _getDateFromTimestamp(dynamic timestamp) {
    if (timestamp == null) return DateTime.now();
    if (timestamp is Timestamp) {
      return timestamp.toDate();
    }
    return DateTime.now();
  }

  void _showCreateReportDialog(BuildContext context) {
    final typeController = TextEditingController();
    final findingsController = TextEditingController();
    final recommendationsController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Health Report'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: typeController,
                decoration: const InputDecoration(labelText: 'Report Type'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: findingsController,
                decoration: const InputDecoration(labelText: 'Findings'),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: recommendationsController,
                decoration: const InputDecoration(labelText: 'Recommendations'),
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
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Report created')),
              );
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  final String patient;
  final String type;
  final DateTime date;

  const _ReportTile({
    required this.patient,
    required this.type,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const Icon(Icons.description),
        title: Text(patient),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(type),
            Text('${date.month}/${date.day}/${date.year}',
                style: TextStyle(color: Colors.grey[600], fontSize: 12)),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward),
      ),
    );
  }
}

class _ChatContent extends StatelessWidget {
  final PhysicianService physicianService;

  const _ChatContent({required this.physicianService});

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
            child: StreamBuilder(
              stream: physicianService.getAssignedMothers(),
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No patients to message'));
                }

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final mother = snapshot.data!.docs[index];
                    final data = mother.data() as Map<String, dynamic>;

                    return _ChatTile(
                      name: data['fullName'] ?? 'Unknown',
                      onTap: () {},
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
}

class _ChatTile extends StatelessWidget {
  final String name;
  final VoidCallback onTap;

  const _ChatTile({
    required this.name,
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
        trailing: const Icon(Icons.arrow_forward),
      ),
    );
  }
}
