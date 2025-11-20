import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../providers/auth_provider.dart' as custom_auth;
import '../../services/physician_service.dart';
import '../../services/symptom_service.dart';
import '../../screens/symptoms/physician/physician_symptoms_screen.dart';
import '../../screens/symptoms/physician/give_advice_screen.dart';
import '../../models/symptom_model.dart';

class PhysicianDashboard extends StatefulWidget {
  const PhysicianDashboard({super.key});

  @override
  State<PhysicianDashboard> createState() => _PhysicianDashboardState();
}

class _PhysicianDashboardState extends State<PhysicianDashboard> {
  int _selectedIndex = 0;
  late PhysicianService _physicianService;
  late SymptomService _symptomService;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      _physicianService = PhysicianService();
      _symptomService = SymptomService();

      // Verify physician profile exists
      final profile = await _physicianService.getPhysicianProfile();
      if (profile.isEmpty) {
        throw Exception(
            'Physician profile not found. Please contact administrator.');
      }

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Error initializing physician dashboard: $e');
      setState(() {
        _isLoading = false;
        _error = 'Failed to load dashboard: ${e.toString()}';
      });
    }
  }

  void _onTabTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Physician Portal'),
          backgroundColor: Colors.blue[700],
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading your dashboard...'),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Physician Portal'),
          backgroundColor: Colors.blue[700],
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.red[700]),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _initializeServices,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Physician Portal'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              _logout(context);
            },
          ),
        ],
      ),
      body: _buildContent(_selectedIndex),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.group), label: 'Mother'),
          BottomNavigationBarItem(
              icon: Icon(Icons.health_and_safety), label: 'Symptoms'),
          BottomNavigationBarItem(
              icon: Icon(Icons.assignment), label: 'Reports'),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat'),
        ],
      ),
    );
  }

  Widget _buildContent(int index) {
    try {
      switch (index) {
        case 0:
          return _PhysicianHomeContent(
            physicianService: _physicianService,
            symptomService: _symptomService,
          );
        case 1:
          return _MotherContent(physicianService: _physicianService);
        case 2:
          return const PhysicianSymptomsScreen();
        case 3:
          return _ReportsContent(physicianService: _physicianService);
        case 4:
          return _ChatContent(physicianService: _physicianService);
        default:
          return const Center(child: Text('Page not found'));
      }
    } catch (e) {
      print('❌ Error building content for tab $index: $e');
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(
              'Error loading page: ${e.toString()}',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => setState(() {}),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _logout(BuildContext context) async {
    try {
      await context.read<custom_auth.AuthProvider>().logout();
      if (mounted) context.go('/');
    } catch (e) {
      print('❌ Error during logout: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error during logout: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

// ==================== HOME CONTENT ====================

class _PhysicianHomeContent extends StatefulWidget {
  final PhysicianService physicianService;
  final SymptomService symptomService;

  const _PhysicianHomeContent({
    required this.physicianService,
    required this.symptomService,
  });

  @override
  State<_PhysicianHomeContent> createState() => _PhysicianHomeContentState();
}

class _PhysicianHomeContentState extends State<_PhysicianHomeContent> {
  Map<String, dynamic>? _dashboardStats;
  Map<String, dynamic>? _symptomStats; // Changed from Map<String, int>?
  bool _isLoadingStats = true;
  String? _statsError;
  String? _physicianId;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      setState(() {
        _isLoadingStats = true;
        _statsError = null;
      });

      final authProvider =
          Provider.of<custom_auth.AuthProvider>(context, listen: false);
      _physicianId = authProvider.userId;

      if (_physicianId == null) {
        throw Exception('Physician ID not found');
      }

      final [stats, symptomStats] = await Future.wait([
        widget.physicianService.getDashboardStats(),
        widget.symptomService.getPhysicianStats(_physicianId!),
      ]);

      setState(() {
        _dashboardStats = stats;
        _symptomStats = symptomStats; // Now this assignment works
        _isLoadingStats = false;
      });
    } catch (e) {
      print('❌ Error loading dashboard data: $e');
      setState(() {
        _isLoadingStats = false;
        _statsError = 'Failed to load dashboard statistics';
        _dashboardStats = {};
        _symptomStats = {};
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Section
            _buildWelcomeSection(),
            const SizedBox(height: 24),

            // Stats Overview
            _buildStatsOverview(),
            const SizedBox(height: 24),

            // Quick Actions
            _buildQuickActions(),
            const SizedBox(height: 24),

            // Today's Appointments
            _buildTodaysAppointments(),
            const SizedBox(height: 24),

            // Recent Symptoms
            _buildRecentSymptoms(),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeSection() {
    return FutureBuilder<Map<String, dynamic>>(
      future: widget.physicianService.getPhysicianProfile(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return const Text(
            'Welcome, Doctor!',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          );
        }

        final profile = snapshot.data ?? {};
        final name = profile['fullName'] ?? 'Doctor';
        final lastName =
            name.split(' ').isNotEmpty ? name.split(' ').last : name;

        return Text(
          'Welcome, Dr. $lastName',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        );
      },
    );
  }

  Widget _buildStatsOverview() {
    if (_isLoadingStats) {
      return _buildLoadingGrid();
    }

    if (_statsError != null) {
      return _buildErrorGrid();
    }

    final stats = _dashboardStats ?? {};
    final symptomStats = _symptomStats ?? {};

    // Helper function to safely extract integer values
    int getIntValue(Map<String, dynamic> map, String key) {
      final value = map[key];
      if (value is int) return value;
      if (value is String) return int.tryParse(value) ?? 0;
      if (value is double) return value.toInt();
      return 0;
    }

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      children: [
        _StatCard(
          title: 'Assigned Mothers',
          count: '${getIntValue(stats, 'assignedMothers')}',
          color: Colors.pink,
          icon: Icons.group,
        ),
        _StatCard(
          title: 'Appointments Today',
          count: '${getIntValue(stats, 'appointmentsToday')}',
          color: Colors.blue,
          icon: Icons.calendar_today,
        ),
        _StatCard(
          title: 'Pending Symptoms',
          count: '${getIntValue(symptomStats, 'pending')}',
          color: Colors.orange,
          icon: Icons.health_and_safety,
        ),
        _StatCard(
          title: 'Symptoms Responded',
          count: '${getIntValue(symptomStats, 'responded')}',
          color: Colors.green,
          icon: Icons.check_circle,
        ),
      ],
    );
  }

  Widget _buildLoadingGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      children: List.generate(4, (index) => _buildShimmerCard()),
    );
  }

  Widget _buildErrorGrid() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Icon(Icons.error_outline, color: Colors.red[300], size: 48),
          const SizedBox(height: 8),
          Text(
            _statsError ?? 'Failed to load stats',
            style: TextStyle(color: Colors.red[700]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: _loadDashboardData,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              height: 12,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 4),
            Container(
              width: 60,
              height: 16,
              color: Colors.grey[300],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          children: [
            _QuickActionCard(
              title: 'View Symptoms',
              icon: Icons.health_and_safety,
              color: Colors.orange,
              onTap: () => _navigateToTab(2),
            ),
            _QuickActionCard(
              title: 'Mother List',
              icon: Icons.group,
              color: Colors.pink,
              onTap: () => _navigateToTab(1),
            ),
            _QuickActionCard(
              title: 'Health Reports',
              icon: Icons.assignment,
              color: Colors.blue,
              onTap: () => _navigateToTab(3),
            ),
            _QuickActionCard(
              title: 'Messages',
              icon: Icons.chat,
              color: Colors.green,
              onTap: () => _navigateToTab(4),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTodaysAppointments() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Today\'s Appointments',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: widget.physicianService.getTodayAppointments(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red[300]),
                      const SizedBox(height: 8),
                      const Text('Error loading appointments'),
                    ],
                  ),
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No appointments today'),
                ),
              );
            }

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: snapshot.data!.length,
              itemBuilder: (context, index) {
                final appointment = snapshot.data![index];
                final timestamp = appointment['appointmentDate'];
                final date = timestamp != null
                    ? (timestamp as Timestamp).toDate()
                    : DateTime.now();

                return _AppointmentPreviewCard(
                  motherId: appointment['motherId'] ?? '',
                  appointmentType: appointment['appointmentType'] ?? 'Checkup',
                  date: date,
                  physicianService: widget.physicianService,
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildRecentSymptoms() {
    if (_physicianId == null) {
      return const SizedBox();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Symptoms Needing Attention',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<Symptom>>(
          stream: widget.symptomService.getSymptomsForPhysician(_physicianId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red[300]),
                      const SizedBox(height: 8),
                      const Text('Error loading symptoms'),
                    ],
                  ),
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No symptoms requiring immediate attention'),
                ),
              );
            }

            final symptoms = snapshot.data!
                .where((symptom) => symptom.status == 'pending')
                .take(3)
                .toList();

            if (symptoms.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('All symptoms have been reviewed'),
                ),
              );
            }

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: symptoms.length,
              itemBuilder: (context, index) {
                final symptom = symptoms[index];
                return _SymptomPreviewCard(
                  symptom: symptom,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            GiveAdviceScreen(symptom: symptom),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }

  void _navigateToTab(int index) {
    final dashboardState =
        context.findAncestorStateOfType<_PhysicianDashboardState>();
    if (dashboardState != null) {
      dashboardState._onTabTapped(index);
    }
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String count;
  final Color color;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.count,
    required this.color,
    required this.icon,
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
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              count,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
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

class _QuickActionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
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
            title: Text(mother['fullName'] ?? 'Unknown Mother'),
            subtitle: Text('$appointmentType - ${_formatTime(date)}'),
            trailing: ElevatedButton(
              onPressed: () {
                _showAppointmentDetails(context, mother, date, appointmentType);
              },
              child: const Text('View'),
            ),
          ),
        );
      },
    );
  }

  String _formatTime(DateTime date) {
    return '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _showAppointmentDetails(BuildContext context,
      Map<String, dynamic> mother, DateTime date, String type) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title:
            Text('Appointment with ${mother['fullName'] ?? 'Unknown Mother'}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Date: ${date.day}/${date.month}/${date.year}'),
              Text('Time: ${_formatTime(date)}'),
              Text('Type: $type'),
              if (mother['pregnancyWeek'] != null)
                Text('Pregnancy Week: ${mother['pregnancyWeek']}'),
              if (mother['age'] != null) Text('Age: ${mother['age']}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to full appointment details or chat
            },
            child: const Text('Send Message'),
          ),
        ],
      ),
    );
  }
}

class _SymptomPreviewCard extends StatelessWidget {
  final Symptom symptom;
  final VoidCallback onTap;

  const _SymptomPreviewCard({
    required this.symptom,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          Icons.health_and_safety,
          color: _getSeverityColor(symptom.severity),
        ),
        title: Text(
          symptom.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'From: ${symptom.motherName}',
              style: const TextStyle(fontSize: 12),
            ),
            Text(
              'Severity: ${symptom.severity.toUpperCase()}',
              style: TextStyle(
                fontSize: 12,
                color: _getSeverityColor(symptom.severity),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        trailing: ElevatedButton(
          onPressed: onTap,
          child: const Text('Review'),
        ),
      ),
    );
  }

  Color _getSeverityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'severe':
        return Colors.red;
      case 'moderate':
        return Colors.orange;
      case 'mild':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}

// ==================== MOTHER CONTENT ====================

class _MotherContent extends StatelessWidget {
  final PhysicianService physicianService;

  const _MotherContent({required this.physicianService});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Mother',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: physicianService.getAssignedMothers(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline,
                            size: 64, color: Colors.red[300]),
                        const SizedBox(height: 16),
                        const Text('Error loading mother'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            // Retry logic
                          },
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.group, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No mother assigned'),
                        SizedBox(height: 8),
                        Text(
                          'Mother will appear here once assigned',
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
                    final data = mother.data() as Map<String, dynamic>? ?? {};

                    return _MotherCard(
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

class _MotherCard extends StatelessWidget {
  final String motherId;
  final String name;
  final int pregnancyWeek;
  final int age;
  final PhysicianService physicianService;

  const _MotherCard({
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
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Chip(label: Text('$pregnancyWeek weeks')),
              ],
            ),
            const SizedBox(height: 8),
            Text('Age: $age years'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showSymptomReports(context),
                    child: const Text('View Symptoms'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showAddNoteDialog(context),
                    child: const Text('Add Note'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showScheduleAppointmentDialog(context),
                    child: const Text('Schedule'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _sendTreatmentAdvice(context),
                    child: const Text('Send Advice'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _viewMedicalHistory(context),
                    child: const Text('History'),
                  ),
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
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Symptom Reports for $name',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: physicianService.getMotherSymptomReports(motherId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.error_outline, color: Colors.red[300]),
                          const SizedBox(height: 16),
                          const Text('Error loading symptom reports'),
                        ],
                      ),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(child: Text('No symptom reports'));
                  }

                  return ListView.builder(
                    itemCount: snapshot.data!.docs.length,
                    itemBuilder: (context, index) {
                      final report = snapshot.data!.docs[index];
                      final data = report.data() as Map<String, dynamic>? ?? {};

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: ListTile(
                          title: Text(
                            (data['symptoms'] as List?)?.join(', ') ??
                                'Unknown symptoms',
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  'Severity: ${data['severity'] ?? 'Unknown'}'),
                              if (data['description'] != null)
                                Text('Description: ${data['description']}'),
                              if (data['clinicalNote'] != null)
                                Text('Note: ${data['clinicalNote']}'),
                              Text(
                                  'Reported: ${_formatDate(data['reportedAt'])}'),
                            ],
                          ),
                          trailing: data['reviewed'] == true
                              ? const Icon(Icons.check, color: Colors.green)
                              : IconButton(
                                  icon: const Icon(Icons.notes),
                                  onPressed: () =>
                                      _addNoteToReport(context, report.id),
                                ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'Unknown date';
    if (timestamp is Timestamp) {
      final date = timestamp.toDate();
      return '${date.day}/${date.month}/${date.year}';
    }
    return 'Unknown date';
  }

  void _addNoteToReport(BuildContext context, String reportId) {
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Clinical Note'),
        content: TextField(
          controller: noteController,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'Enter your clinical notes...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (noteController.text.isNotEmpty) {
                try {
                  physicianService.addClinicalNote(
                      reportId, noteController.text);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Note added successfully')),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error adding note: ${e.toString()}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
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
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (noteController.text.isNotEmpty) {
                // You might want to create a general notes collection
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Note saved')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showScheduleAppointmentDialog(BuildContext context) {
    final notesController = TextEditingController();
    final typeController = TextEditingController(text: 'Checkup');
    DateTime selectedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Schedule Appointment'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('Select Date & Time'),
                subtitle: Text('${selectedDate.toLocal()}'.split(' ')[0]),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final DateTime? picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime(2101),
                  );
                  if (picked != null && picked != selectedDate) {
                    selectedDate = picked;
                    // Force rebuild
                    (context as Element).markNeedsBuild();
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: typeController,
                decoration: const InputDecoration(
                  labelText: 'Appointment Type',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Appointment Notes',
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
              try {
                physicianService.scheduleAppointment(
                  motherId: motherId,
                  date: selectedDate,
                  notes: notesController.text,
                  appointmentType: typeController.text,
                );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Appointment scheduled!')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content:
                        Text('Error scheduling appointment: ${e.toString()}'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Schedule'),
          ),
        ],
      ),
    );
  }

  void _sendTreatmentAdvice(BuildContext context) {
    final adviceController = TextEditingController();
    final typeController = TextEditingController(text: 'General');
    final diagnosisController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send Treatment Advice'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: typeController,
                decoration: const InputDecoration(
                  labelText: 'Advice Type',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: diagnosisController,
                decoration: const InputDecoration(
                  labelText: 'Diagnosis (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: adviceController,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Treatment Advice*',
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
              if (adviceController.text.isNotEmpty) {
                try {
                  physicianService.sendTreatmentAdvice(
                    motherId: motherId,
                    advice: adviceController.text,
                    type: typeController.text,
                    diagnosis: diagnosisController.text.isEmpty
                        ? null
                        : diagnosisController.text,
                  );
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Treatment advice sent!')),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error sending advice: ${e.toString()}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  void _viewMedicalHistory(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Medical History - $name',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: physicianService.getMotherTreatmentAdvice(motherId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.error_outline, color: Colors.red[300]),
                          const SizedBox(height: 16),
                          const Text('Error loading medical history'),
                        ],
                      ),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(
                      child: Text('No medical history available'),
                    );
                  }

                  return ListView.builder(
                    itemCount: snapshot.data!.docs.length,
                    itemBuilder: (context, index) {
                      final advice = snapshot.data!.docs[index];
                      final data = advice.data() as Map<String, dynamic>? ?? {};

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: ListTile(
                          title: Text(data['type'] ?? 'General Advice'),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(data['advice'] ?? ''),
                              if (data['diagnosis'] != null)
                                Text('Diagnosis: ${data['diagnosis']}'),
                              Text('Date: ${_formatDate(data['timestamp'])}'),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== REPORTS CONTENT ====================

class _ReportsContent extends StatefulWidget {
  final PhysicianService physicianService;

  const _ReportsContent({required this.physicianService});

  @override
  State<_ReportsContent> createState() => _ReportsContentState();
}

class _ReportsContentState extends State<_ReportsContent> {
  String? _selectedMotherId;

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
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showCreateReportDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('New Report'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Mother selection dropdown
          StreamBuilder<QuerySnapshot>(
            stream: widget.physicianService.getAssignedMothers(),
            builder: (context, snapshot) {
              if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                final mothers = snapshot.data!.docs;
                return DropdownButtonFormField<String>(
                  value: _selectedMotherId,
                  decoration: const InputDecoration(
                    labelText: 'Filter by Mother',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('All Mothers'),
                    ),
                    ...mothers.map((mother) {
                      final data = mother.data() as Map<String, dynamic>? ?? {};
                      return DropdownMenuItem(
                        value: mother.id,
                        child: Text(data['fullName'] ?? 'Unknown'),
                      );
                    }).toList(),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedMotherId = value;
                    });
                  },
                );
              }
              return const SizedBox();
            },
          ),
          const SizedBox(height: 16),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  widget.physicianService.getHealthReports(_selectedMotherId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline,
                            size: 64, color: Colors.red[300]),
                        const SizedBox(height: 16),
                        const Text('Error loading reports'),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.description, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No reports created'),
                        SizedBox(height: 8),
                        Text(
                          'Create your first health report',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final report = snapshot.data!.docs[index];
                    final data = report.data() as Map<String, dynamic>? ?? {};

                    return FutureBuilder<Map<String, dynamic>>(
                      future: widget.physicianService
                          .getMotherDetails(data['motherId'] ?? ''),
                      builder: (context, motherSnapshot) {
                        final mother = motherSnapshot.data ?? {};
                        return _ReportTile(
                          mother: mother['fullName'] ?? 'Unknown',
                          type: data['reportType'] ?? 'Report',
                          date: _getDateFromTimestamp(data['createdAt']),
                          findings: data['findings'] ?? '',
                          recommendations: data['recommendations'] ?? '',
                          diagnosis: data['diagnosis'] ?? '',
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
    final diagnosisController = TextEditingController();
    String? selectedMotherId;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Create Health Report'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Mother selection
                  StreamBuilder<QuerySnapshot>(
                    stream: widget.physicianService.getAssignedMothers(),
                    builder: (context, snapshot) {
                      if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                        final mothers = snapshot.data!.docs;
                        return DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            labelText: 'Select Mother*',
                          ),
                          items: mothers.map((mother) {
                            final data =
                                mother.data() as Map<String, dynamic>? ?? {};
                            return DropdownMenuItem(
                              value: mother.id,
                              child: Text(data['fullName'] ?? 'Unknown'),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setDialogState(() {
                              selectedMotherId = value;
                            });
                          },
                          value: selectedMotherId,
                        );
                      }
                      return const Text('No mothers available');
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: typeController,
                    decoration:
                        const InputDecoration(labelText: 'Report Type*'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: diagnosisController,
                    decoration: const InputDecoration(labelText: 'Diagnosis'),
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
                    decoration:
                        const InputDecoration(labelText: 'Recommendations'),
                    maxLines: 3,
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
                  if (selectedMotherId != null &&
                      typeController.text.isNotEmpty) {
                    try {
                      widget.physicianService.createHealthReport(
                        motherId: selectedMotherId!,
                        reportType: typeController.text,
                        findings: findingsController.text,
                        recommendations: recommendationsController.text,
                        diagnosis: diagnosisController.text,
                      );
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Report created successfully'),
                        ),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content:
                              Text('Error creating report: ${e.toString()}'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Please select a mother and enter report type',
                        ),
                      ),
                    );
                  }
                },
                child: const Text('Create'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  final String mother;
  final String type;
  final DateTime date;
  final String findings;
  final String recommendations;
  final String diagnosis;

  const _ReportTile({
    required this.mother,
    required this.type,
    required this.date,
    required this.findings,
    required this.recommendations,
    required this.diagnosis,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const Icon(Icons.description),
        title: Text(mother),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(type),
            Text(
              '${date.month}/${date.day}/${date.year}',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
            if (diagnosis.isNotEmpty)
              Text(
                'Diagnosis: $diagnosis',
                style: const TextStyle(fontSize: 12),
              ),
            if (findings.isNotEmpty)
              Text(
                'Findings: ${findings.length > 50 ? '${findings.substring(0, 50)}...' : findings}',
                style: const TextStyle(fontSize: 12),
              ),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward),
        onTap: () {
          _showReportDetails(context);
        },
      ),
    );
  }

  void _showReportDetails(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$type Report for $mother'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Date: ${date.toLocal()}'),
              const SizedBox(height: 16),
              if (diagnosis.isNotEmpty) ...[
                const Text(
                  'Diagnosis:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(diagnosis),
                const SizedBox(height: 16),
              ],
              const Text(
                'Findings:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(findings.isNotEmpty ? findings : 'No findings recorded'),
              const SizedBox(height: 16),
              const Text(
                'Recommendations:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(recommendations.isNotEmpty
                  ? recommendations
                  : 'No recommendations'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

// ==================== CHAT CONTENT ====================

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
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: physicianService.getAssignedMothers(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline,
                            size: 64, color: Colors.red[300]),
                        const SizedBox(height: 16),
                        const Text('Error loading mothers'),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No mothers to message'),
                        SizedBox(height: 8),
                        Text(
                          'Mothers will appear here once assigned',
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
                    final data = mother.data() as Map<String, dynamic>? ?? {};

                    return _ChatTile(
                      motherId: mother.id,
                      name: data['fullName'] ?? 'Unknown',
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

class _ChatTile extends StatelessWidget {
  final String motherId;
  final String name;
  final PhysicianService physicianService;

  const _ChatTile({
    required this.motherId,
    required this.name,
    required this.physicianService,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: () => _openChat(context),
        leading: CircleAvatar(
          child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?'),
        ),
        title: Text(name),
        subtitle: StreamBuilder<QuerySnapshot>(
          stream: physicianService.getLatestMessageWithMother(motherId),
          builder: (context, snapshot) {
            if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
              final latestMessage = snapshot.data!.docs.first;
              final data = latestMessage.data() as Map<String, dynamic>? ?? {};
              final message = data['message'] ?? '';
              return Text(
                message.length > 50
                    ? '${message.substring(0, 50)}...'
                    : message,
              );
            }
            return const Text('No messages yet');
          },
        ),
        trailing: StreamBuilder<QuerySnapshot>(
          stream: physicianService.getLatestMessageWithMother(motherId),
          builder: (context, snapshot) {
            if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
              final latestMessage = snapshot.data!.docs.first;
              final data = latestMessage.data() as Map<String, dynamic>? ?? {};
              final isUnread = data['read'] == false &&
                  data['senderId'] != FirebaseAuth.instance.currentUser?.uid;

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
            return const Icon(Icons.arrow_forward);
          },
        ),
      ),
    );
  }

  void _openChat(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _ChatScreen(
          motherId: motherId,
          motherName: name,
          physicianService: physicianService,
        ),
      ),
    );
  }
}

class _ChatScreen extends StatefulWidget {
  final String motherId;
  final String motherName;
  final PhysicianService physicianService;

  const _ChatScreen({
    required this.motherId,
    required this.motherName,
    required this.physicianService,
  });

  @override
  State<_ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<_ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    // Mark all messages as read when opening chat
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        widget.physicianService.markAllMessagesAsRead(widget.motherId);
      } catch (e) {
        print('❌ Error marking messages as read: $e');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.motherName),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showMotherInfo(context),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: widget.physicianService
                  .getMessagesWithMother(widget.motherId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, color: Colors.red[300]),
                        const SizedBox(height: 16),
                        const Text('Error loading messages'),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: Text('No messages'));
                }

                final messages = snapshot.data!.docs;

                // Auto scroll to bottom when new messages arrive
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_scrollController.hasClients) {
                    _scrollController.animateTo(
                      _scrollController.position.maxScrollExtent,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                    );
                  }
                });

                return ListView.builder(
                  controller: _scrollController,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final data = message.data() as Map<String, dynamic>? ?? {};
                    final isPhysician =
                        data['senderId'] == _auth.currentUser?.uid;

                    return Align(
                      alignment: isPhysician
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                          vertical: 4,
                          horizontal: 16,
                        ),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              isPhysician ? Colors.blue[100] : Colors.grey[200],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(data['message'] ?? ''),
                            const SizedBox(height: 4),
                            Text(
                              _formatTimestamp(data['timestamp']),
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (value) => _sendMessage(),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _sendMessage() {
    if (_messageController.text.trim().isNotEmpty) {
      try {
        widget.physicianService.sendMessageToMother(
            widget.motherId, _messageController.text.trim());
        _messageController.clear();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sending message: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'Unknown time';
    if (timestamp is Timestamp) {
      final date = timestamp.toDate();
      return '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    }
    return 'Unknown time';
  }

  void _showMotherInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => FutureBuilder<Map<String, dynamic>>(
        future: widget.physicianService.getMotherDetails(widget.motherId),
        builder: (context, snapshot) {
          final mother = snapshot.data ?? {};
          return AlertDialog(
            title: Text('Mother Info - ${mother['fullName'] ?? 'Unknown'}'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (mother['age'] != null)
                    Text('Age: ${mother['age']} years'),
                  if (mother['pregnancyWeek'] != null)
                    Text('Pregnancy Week: ${mother['pregnancyWeek']}'),
                  if (mother['phone'] != null)
                    Text('Phone: ${mother['phone']}'),
                  if (mother['email'] != null)
                    Text('Email: ${mother['email']}'),
                  if (mother['address'] != null)
                    Text('Address: ${mother['address']}'),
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
