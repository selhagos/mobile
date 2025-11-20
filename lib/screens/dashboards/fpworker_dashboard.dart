import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../services/fpworker_service.dart';
import '../../screens/chat/chat_screen.dart';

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
        child: FutureBuilder<Map<String, dynamic>>(
          future: fpWorkerService.getFPWorkerProfile(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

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
                    if (statsSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final stats = statsSnapshot.data ?? {};
                    return GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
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
                          title: "Today's Visits",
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
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No pending follow-ups'),
                        ),
                      );
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: snapshot.data!.length,
                      itemBuilder: (context, index) {
                        final followUp = snapshot.data![index];
                        final timestamp = followUp['followUpDate'];
                        final date = timestamp != null
                            ? (timestamp as Timestamp).toDate()
                            : DateTime.now();

                        return _FollowUpCard(
                          motherId: followUp['motherId'] ?? '',
                          notes: followUp['notes'] ?? 'Follow-up needed',
                          date: date,
                          priority: followUp['priority'] ?? 'medium',
                          fpWorkerService: fpWorkerService,
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 24),
                Text(
                  'Recent Activity',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                StreamBuilder<QuerySnapshot>(
                  stream: fpWorkerService.getAllFollowUps(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No recent activity'),
                        ),
                      );
                    }

                    final followUps = snapshot.data!.docs.take(3).toList();
                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: followUps.length,
                      itemBuilder: (context, index) {
                        final followUp = followUps[index];
                        final data = followUp.data() as Map<String, dynamic>;
                        final timestamp = data['followUpDate'];
                        final date = timestamp != null
                            ? (timestamp as Timestamp).toDate()
                            : DateTime.now();

                        return ListTile(
                          leading: Icon(
                            data['completed'] == true
                                ? Icons.check_circle
                                : Icons.schedule,
                            color: data['completed'] == true
                                ? Colors.green
                                : Colors.orange,
                          ),
                          title: Text(data['notes'] ?? 'Follow-up'),
                          subtitle:
                              Text(DateFormat('MMM dd, yyyy').format(date)),
                          trailing: Chip(
                            label: Text(data['completed'] == true
                                ? 'Completed'
                                : 'Pending'),
                            backgroundColor: data['completed'] == true
                                ? Colors.green.withOpacity(0.2)
                                : Colors.orange.withOpacity(0.2),
                          ),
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
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _FollowUpCard extends StatelessWidget {
  final String motherId;
  final String notes;
  final DateTime date;
  final String priority;
  final FPWorkerService fpWorkerService;

  const _FollowUpCard({
    required this.motherId,
    required this.notes,
    required this.date,
    required this.priority,
    required this.fpWorkerService,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: fpWorkerService.getMotherDetails(motherId),
      builder: (context, snapshot) {
        final mother = snapshot.data ?? {};
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: Icon(
              Icons.schedule,
              color: _getPriorityColor(priority),
            ),
            title: Text(mother['fullName'] ?? 'Unknown Mother'),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(notes),
                Text(
                  DateFormat('MMM dd, yyyy').format(date),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.check, color: Colors.green),
                  onPressed: () => _completeFollowUp(context, motherId, notes),
                ),
                IconButton(
                  icon: const Icon(Icons.chat, color: Colors.blue),
                  onPressed: () => _startChat(
                      context, motherId, mother['fullName'] ?? 'Mother'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.orange;
    }
  }

  void _completeFollowUp(BuildContext context, String motherId, String notes) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Complete Follow-up'),
        content: const Text('Mark this follow-up as completed?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              // Find the follow-up ID and mark as completed
              // This would need the actual follow-up ID, which we don't have here
              // For now, we'll show a message
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text(
                        'Please complete follow-ups from the Mothers tab')),
              );
            },
            child: const Text('Complete'),
          ),
        ],
      ),
    );
  }

  void _startChat(BuildContext context, String motherId, String motherName) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          currentUserId: fpWorkerService.currentUser?.uid ?? '',
          otherUserId: motherId,
          otherUserName: motherName,
          currentUserRole: 'fpworker',
          otherUserRole: 'mother',
        ),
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
            child: StreamBuilder<QuerySnapshot>(
              stream: fpWorkerService.getAssignedMothers(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.group, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No mothers assigned to your care'),
                        SizedBox(height: 8),
                        Text(
                          'Mothers will appear here once assigned to you',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  );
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
                      age: data['age'] ?? 0,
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
  final int age;
  final FPWorkerService fpWorkerService;

  const _MotherCard({
    required this.motherId,
    required this.name,
    required this.pregnancyWeek,
    required this.age,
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Chip(
                  label: Text('$pregnancyWeek weeks'),
                  backgroundColor: Colors.pink[100],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Age: $age years'),
            const SizedBox(height: 12),
            // FIXED: Wrap buttons in Expanded to prevent overflow
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showVisitDialog(context),
                    child: const Text('Record Visit'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showFollowUpDialog(context),
                    child: const Text('Schedule Follow-up'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _sendAdviceDialog(context),
                    child: const Text('Send Advice'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _startChat(context),
                    child: const Text('Chat'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _viewMotherDetails(context),
                    child: const Text('Details'),
                  ),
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
    final conditionController = TextEditingController();
    final vitalSignsController = TextEditingController();
    final List<String> availableTopics = [
      'Nutrition',
      'Family Planning',
      'Hygiene',
      'Exercise',
      'Mental Health',
      'Prenatal Care',
      'Postnatal Care',
      'Childcare'
    ];
    List<String> selectedTopics = [];
    String? followUpRequired;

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
                  decoration: const InputDecoration(
                    labelText: 'Findings*',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: recommendationsController,
                  decoration: const InputDecoration(
                    labelText: 'Recommendations*',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: conditionController,
                  decoration: const InputDecoration(
                    labelText: 'Mother Condition',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: vitalSignsController,
                  decoration: const InputDecoration(
                    labelText: 'Vital Signs',
                    border: OutlineInputBorder(),
                  ),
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
                const SizedBox(height: 12),
                const Text('Follow-up Required:'),
                DropdownButtonFormField<String>(
                  value: followUpRequired,
                  items: const [
                    DropdownMenuItem(value: 'yes', child: Text('Yes')),
                    DropdownMenuItem(value: 'no', child: Text('No')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      followUpRequired = value;
                    });
                  },
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (findingsController.text.isNotEmpty &&
                    recommendationsController.text.isNotEmpty) {
                  fpWorkerService.recordHomeVisit(
                    motherId: motherId,
                    visitDate: DateTime.now(),
                    findings: findingsController.text,
                    recommendations: recommendationsController.text,
                    healthEducationTopics: selectedTopics,
                    motherCondition: conditionController.text.isEmpty
                        ? null
                        : conditionController.text,
                    vitalSigns: vitalSignsController.text.isEmpty
                        ? null
                        : vitalSignsController.text,
                    followUpRequired: followUpRequired,
                  );
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Home visit recorded successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please fill in required fields'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Save Visit'),
            ),
          ],
        ),
      ),
    );
  }

  void _showFollowUpDialog(BuildContext context) {
    final notesController = TextEditingController();
    final reasonController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(days: 7));
    String? selectedPriority = 'medium';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Schedule Follow-up'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: const Text('Follow-up Date'),
                  subtitle:
                      Text(DateFormat('MMM dd, yyyy').format(selectedDate)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null && picked != selectedDate) {
                      setState(() {
                        selectedDate = picked;
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonController,
                  decoration: const InputDecoration(
                    labelText: 'Reason for Follow-up*',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedPriority,
                  decoration: const InputDecoration(
                    labelText: 'Priority',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'low', child: Text('Low')),
                    DropdownMenuItem(value: 'medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'high', child: Text('High')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      selectedPriority = value;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (reasonController.text.isNotEmpty) {
                  fpWorkerService.scheduleFollowUp(
                    motherId: motherId,
                    followUpDate: selectedDate,
                    notes: notesController.text,
                    reason: reasonController.text,
                    priority: selectedPriority,
                  );
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Follow-up scheduled successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please provide a reason for follow-up'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Schedule'),
            ),
          ],
        ),
      ),
    );
  }

  void _sendAdviceDialog(BuildContext context) {
    final adviceController = TextEditingController();
    final typeController = TextEditingController(text: 'family_planning');
    final methodController = TextEditingController();
    final durationController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send Family Planning Advice'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: typeController.text,
                decoration: const InputDecoration(
                  labelText: 'Advice Type',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                      value: 'family_planning', child: Text('Family Planning')),
                  DropdownMenuItem(
                      value: 'nutrition', child: Text('Nutrition')),
                  DropdownMenuItem(value: 'health', child: Text('Health')),
                  DropdownMenuItem(value: 'general', child: Text('General')),
                ],
                onChanged: (value) {
                  typeController.text = value!;
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: methodController,
                decoration: const InputDecoration(
                  labelText: 'Method (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: durationController,
                decoration: const InputDecoration(
                  labelText: 'Duration (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: adviceController,
                decoration: const InputDecoration(
                  labelText: 'Advice*',
                  border: OutlineInputBorder(),
                ),
                maxLines: 5,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (adviceController.text.isNotEmpty) {
                fpWorkerService.sendFamilyPlanningAdvice(
                  motherId: motherId,
                  advice: adviceController.text,
                  type: typeController.text,
                  method: methodController.text.isEmpty
                      ? null
                      : methodController.text,
                  duration: durationController.text.isEmpty
                      ? null
                      : durationController.text,
                );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Advice sent successfully'),
                    backgroundColor: Colors.green,
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please provide advice content'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Send Advice'),
          ),
        ],
      ),
    );
  }

  void _startChat(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          currentUserId: fpWorkerService.currentUser?.uid ?? '',
          otherUserId: motherId,
          otherUserName: name,
          currentUserRole: 'fpworker',
          otherUserRole: 'mother',
        ),
      ),
    );
  }

  void _viewMotherDetails(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => FutureBuilder<Map<String, dynamic>>(
        future: fpWorkerService.getMotherDetails(motherId),
        builder: (context, snapshot) {
          final mother = snapshot.data ?? {};
          return AlertDialog(
            title: Text('Mother Details - $name'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Age: ${mother['age'] ?? 'Unknown'} years'),
                  Text(
                      'Pregnancy Week: ${mother['pregnancyWeek'] ?? 'Unknown'}'),
                  if (mother['phone'] != null)
                    Text('Phone: ${mother['phone']}'),
                  if (mother['email'] != null)
                    Text('Email: ${mother['email']}'),
                  if (mother['address'] != null)
                    Text('Address: ${mother['address']}'),
                  const SizedBox(height: 16),
                  const Text(
                    'Recent Visits:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  StreamBuilder<QuerySnapshot>(
                    stream: fpWorkerService.getMotherHomeVisits(motherId),
                    builder: (context, visitsSnapshot) {
                      if (visitsSnapshot.hasData &&
                          visitsSnapshot.data!.docs.isNotEmpty) {
                        final visits =
                            visitsSnapshot.data!.docs.take(3).toList();
                        return Column(
                          children: visits.map((visit) {
                            final data = visit.data() as Map<String, dynamic>;
                            final date = data['visitDate'] != null
                                ? (data['visitDate'] as Timestamp).toDate()
                                : DateTime.now();
                            return ListTile(
                              title:
                                  Text(DateFormat('MMM dd, yyyy').format(date)),
                              subtitle: Text(
                                (data['findings']?.toString().length ?? 0) > 50
                                    ? '${data['findings'].toString().substring(0, 50)}...'
                                    : data['findings']?.toString() ??
                                        'No findings',
                              ),
                            );
                          }).toList(),
                        );
                      }
                      return const Text('No recent visits');
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          );
        },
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
            'Home Visits History',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: fpWorkerService.getHomeVisits(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.assignment, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No home visits recorded yet'),
                        SizedBox(height: 8),
                        Text(
                          'Record your first home visit from the Mothers tab',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final visit = snapshot.data!.docs[index];
                    final data = visit.data() as Map<String, dynamic>;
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
                          motherName: mother['fullName'] ?? 'Unknown Mother',
                          date: date,
                          findings: data['findings'] ?? '',
                          recommendations: data['recommendations'] ?? '',
                          topics: List<String>.from(
                              data['healthEducationTopics'] ?? []),
                          motherCondition: data['motherCondition'],
                          vitalSigns: data['vitalSigns'],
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
  final String recommendations;
  final List<String> topics;
  final String? motherCondition;
  final String? vitalSigns;

  const _VisitCard({
    required this.motherName,
    required this.date,
    required this.findings,
    required this.recommendations,
    required this.topics,
    this.motherCondition,
    this.vitalSigns,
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
                  motherName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  DateFormat('MMM dd, yyyy').format(date),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (motherCondition != null) ...[
              Text(
                'Condition: $motherCondition',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 4),
            ],
            if (vitalSigns != null) ...[
              Text(
                'Vital Signs: $vitalSigns',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              'Findings: $findings',
              style: const TextStyle(fontSize: 13),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              'Recommendations: $recommendations',
              style: const TextStyle(fontSize: 13),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (topics.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                children: topics
                    .map((topic) => Chip(
                          label: Text(topic),
                          backgroundColor: Colors.orange[100],
                          labelStyle: const TextStyle(fontSize: 10),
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
            'Chat with Mothers',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: fpWorkerService.getAssignedMothers(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No mothers assigned to chat with'),
                        Text('Mothers will appear here once assigned'),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final mother = snapshot.data!.docs[index];
                    final data = mother.data() as Map<String, dynamic>;

                    return _ChatTile(
                      motherId: mother.id,
                      name: data['fullName'] ?? 'Unknown Mother',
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

class _ChatTile extends StatelessWidget {
  final String motherId;
  final String name;
  final int pregnancyWeek;
  final FPWorkerService fpWorkerService;

  const _ChatTile({
    required this.motherId,
    required this.name,
    required this.pregnancyWeek,
    required this.fpWorkerService,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: () => _startChat(context),
        leading: CircleAvatar(
          backgroundColor: Colors.pink[100],
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: const TextStyle(color: Colors.pink),
          ),
        ),
        title: Text(name),
        subtitle: Text('$pregnancyWeek weeks pregnant'),
        trailing: StreamBuilder<QuerySnapshot>(
          stream: fpWorkerService.getLatestMessageWithMother(motherId),
          builder: (context, snapshot) {
            if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
              final message = snapshot.data!.docs.first;
              final data = message.data() as Map<String, dynamic>;
              final isUnread = data['read'] == false &&
                  data['senderId'] !=
                      motherId; // Assuming mother is sender if unread

              if (isUnread) {
                return Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  child: const Text(
                    '!',
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                );
              }
            }
            return const Icon(Icons.chat_bubble_outline);
          },
        ),
      ),
    );
  }

  void _startChat(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          currentUserId: fpWorkerService.currentUser?.uid ?? '',
          otherUserId: motherId,
          otherUserName: name,
          currentUserRole: 'fpworker',
          otherUserRole: 'mother',
        ),
      ),
    );
  }
}
