import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // ADDED: Import for Timestamp
import '../../providers/auth_provider.dart';
import '../../services/fpworker_service.dart';

class FPWorkerDashboard extends StatefulWidget {
  const FPWorkerDashboard({super.key});

  @override
  State<FPWorkerDashboard> createState() => _FPWorkerDashboardState();
}

class _FPWorkerDashboardState extends State<FPWorkerDashboard> {
  int _selectedIndex = 0;
  final FPWorkerService _fpWorkerService = FPWorkerService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FP Worker Portal'),
        backgroundColor: Colors.orange[700],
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
          BottomNavigationBarItem(icon: Icon(Icons.group), label: 'Mothers'),
          BottomNavigationBarItem(
              icon: Icon(Icons.assignment), label: 'Visits'),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat'),
        ],
      ),
    );
  }

  Widget _buildContent(int index) {
    switch (index) {
      case 0:
        return _FPWorkerHomeContent(fpWorkerService: _fpWorkerService);
      case 1:
        return _MothersContent(fpWorkerService: _fpWorkerService);
      case 2:
        return _VisitsContent(fpWorkerService: _fpWorkerService);
      case 3:
        return _ChatContent(fpWorkerService: _fpWorkerService);
      default:
        return const SizedBox();
    }
  }
}

class _FPWorkerHomeContent extends StatelessWidget {
  final FPWorkerService fpWorkerService;

  const _FPWorkerHomeContent({required this.fpWorkerService});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder(
          future: fpWorkerService.getFPWorkerProfile(),
          builder: (context, snapshot) {
            final profile = snapshot.data ?? {};
            final name = profile['fullName'] ?? 'Worker';

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, ${name.split(' ').first}',
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                FutureBuilder<Map<String, dynamic>>(
                  future: fpWorkerService.getDashboardStats(),
                  builder: (context, statsSnapshot) {
                    final stats = statsSnapshot.data ?? {};
                    return GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      children: [
                        _StatCard(
                          title: 'Mothers Under Care',
                          count: '${stats['mothersUnderCare'] ?? 0}',
                          color: Colors.pink,
                        ),
                        _StatCard(
                          title: 'Home Visits',
                          count: '${stats['homeVisits'] ?? 0}',
                          color: Colors.blue,
                        ),
                        _StatCard(
                          title: 'Follow-ups Needed',
                          count: '${stats['followUpsNeeded'] ?? 0}',
                          color: Colors.orange,
                        ),
                        _StatCard(
                          title: "Today's Tasks",
                          count: '${stats['todaysVisits'] ?? 0}',
                          color: Colors.green,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),
                Text(
                  'Pending Follow-ups',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                FutureBuilder<List<Map<String, dynamic>>>(
                  future: fpWorkerService.getPendingFollowUps(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const CircularProgressIndicator();
                    }

                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Text('No pending follow-ups');
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      itemCount: snapshot.data!.length,
                      itemBuilder: (context, index) {
                        final followUp = snapshot.data![index];
                        // FIXED: Added proper type casting for Timestamp
                        final timestamp = followUp['followUpDate'];
                        final date = timestamp != null
                            ? (timestamp as Timestamp).toDate()
                            : DateTime.now();

                        return _TaskCard(
                          title: followUp['notes'] ?? 'Follow-up needed',
                          time: '${date.month}/${date.day}/${date.year}',
                          status: 'Pending',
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
}

class _StatCard extends StatelessWidget {
  final String title;
  final String count;
  final Color color;

  const _StatCard({
    required this.title,
    required this.count,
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
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  final String title;
  final String time;
  final String status;

  const _TaskCard({
    required this.title,
    required this.time,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(
          status == 'Completed' ? Icons.check_circle : Icons.schedule,
          color: status == 'Completed' ? Colors.green : Colors.orange,
        ),
        title: Text(title),
        subtitle: Text(time),
        trailing: Chip(label: Text(status)),
      ),
    );
  }
}

class _MothersContent extends StatelessWidget {
  final FPWorkerService fpWorkerService;

  const _MothersContent({required this.fpWorkerService});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mothers in Your Care',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder(
              stream: fpWorkerService.getAssignedMothers(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No mothers assigned'));
                }

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final mother = snapshot.data!.docs[index];
                    final data = mother.data() as Map<String, dynamic>;

                    return _MotherCard(
                      motherId: mother.id,
                      name: data['fullName'] ?? 'Unknown',
                      pregnancyWeek: data['pregnancyWeek'] ?? 0,
                      fpWorkerService: fpWorkerService,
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

class _MotherCard extends StatelessWidget {
  final String motherId;
  final String name;
  final int pregnancyWeek;
  final FPWorkerService fpWorkerService;

  const _MotherCard({
    required this.motherId,
    required this.name,
    required this.pregnancyWeek,
    required this.fpWorkerService,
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
            Text(name,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            Text('Week $pregnancyWeek of pregnancy'),
            const SizedBox(height: 12),
            Row(
              children: [
                ElevatedButton(
                  onPressed: () => _showVisitDialog(context),
                  child: const Text('Record Visit'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _showFollowUpDialog(context),
                  child: const Text('Schedule Follow-up'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showVisitDialog(BuildContext context) {
    final findingsController = TextEditingController();
    final recommendationsController = TextEditingController();
    final List<String> availableTopics = [
      'Nutrition',
      'Family Planning',
      'Hygiene',
      'Exercise',
      'Mental Health'
    ];
    List<String> selectedTopics = [];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Record Home Visit'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: findingsController,
                  decoration: const InputDecoration(labelText: 'Findings'),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: recommendationsController,
                  decoration:
                      const InputDecoration(labelText: 'Recommendations'),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                const Text('Health Education Topics:'),
                Wrap(
                  spacing: 8,
                  children: availableTopics.map((topic) {
                    return FilterChip(
                      label: Text(topic),
                      selected: selectedTopics.contains(topic),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            selectedTopics.add(topic);
                          } else {
                            selectedTopics.remove(topic);
                          }
                        });
                      },
                    );
                  }).toList(),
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
                fpWorkerService.recordHomeVisit(
                  motherId: motherId,
                  visitDate: DateTime.now(),
                  findings: findingsController.text,
                  recommendations: recommendationsController.text,
                  healthEducationTopics: selectedTopics,
                );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Visit recorded')),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showFollowUpDialog(BuildContext context) {
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Schedule Follow-up'),
        content: TextField(
          controller: notesController,
          decoration: const InputDecoration(labelText: 'Follow-up Notes'),
          maxLines: 3,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              fpWorkerService.scheduleFollowUp(
                motherId: motherId,
                followUpDate: DateTime.now().add(const Duration(days: 7)),
                notes: notesController.text,
              );
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Follow-up scheduled')),
              );
            },
            child: const Text('Schedule'),
          ),
        ],
      ),
    );
  }
}

class _VisitsContent extends StatelessWidget {
  final FPWorkerService fpWorkerService;

  const _VisitsContent({required this.fpWorkerService});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Home Visits',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder(
              stream: fpWorkerService.getHomeVisits(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No home visits recorded'));
                }

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final visit = snapshot.data!.docs[index];
                    final data = visit.data() as Map<String, dynamic>;
                    // FIXED: Added proper type casting for Timestamp
                    final timestamp = data['visitDate'];
                    final date = timestamp != null
                        ? (timestamp as Timestamp).toDate()
                        : DateTime.now();

                    return FutureBuilder<Map<String, dynamic>>(
                      future:
                          fpWorkerService.getMotherDetails(data['motherId']),
                      builder: (context, motherSnapshot) {
                        final mother = motherSnapshot.data ?? {};
                        return _VisitCard(
                          motherName: mother['fullName'] ?? 'Unknown',
                          date: date,
                          findings: data['findings'] ?? '',
                          topics: List<String>.from(
                              data['healthEducationTopics'] ?? []),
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
}

class _VisitCard extends StatelessWidget {
  final String motherName;
  final DateTime date;
  final String findings;
  final List<String> topics;

  const _VisitCard({
    required this.motherName,
    required this.date,
    required this.findings,
    required this.topics,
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
                Text(motherName,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text('${date.month}/${date.day}/${date.year}',
                    style: const TextStyle(fontSize: 12)),
              ],
            ),
            const SizedBox(height: 8),
            Text(findings,
                style: const TextStyle(fontSize: 13),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
            if (topics.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                children: topics
                    .map((topic) => Chip(
                          label: Text(topic),
                          backgroundColor: Colors.orange[100],
                        ))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChatContent extends StatelessWidget {
  final FPWorkerService fpWorkerService;

  const _ChatContent({required this.fpWorkerService});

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
              stream: fpWorkerService.getAssignedMothers(),
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No mothers to message'));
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
