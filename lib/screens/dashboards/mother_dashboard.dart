import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../services/mother_service.dart';
import '../../services/chat_service.dart';
import '../../services/symptom_service.dart';
import '../../screens/chat/chat_screen.dart';
import '../../screens/symptoms/symptom_report_screen.dart';
import '../../screens/symptoms/mother_advice_screen.dart';
import '../../screens/appointments/appointment_booking_screen.dart';
import '../../screens/advice/advice_request_screen.dart';

class MotherDashboard extends StatefulWidget {
  const MotherDashboard({super.key});

  @override
  State<MotherDashboard> createState() => _MotherDashboardState();
}

class _MotherDashboardState extends State<MotherDashboard> {
  int _selectedIndex = 0;
  late MotherService _motherService;
  late ChatService _chatService;
  late SymptomService _symptomService;
  String? _motherId;
  Map<String, dynamic> _assignedProviders = {};
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _motherService = MotherService();
    _chatService = ChatService();
    _symptomService = SymptomService();
    _loadMotherData();
  }

  Future<void> _loadMotherData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final authProvider = context.read<AuthProvider>();
      _motherId = authProvider.userId;

      if (_motherId == null) {
        throw Exception('User not authenticated');
      }

      await _loadAssignedProviders();

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Error loading mother data: $e');
      setState(() {
        _isLoading = false;
        _error = 'Failed to load dashboard data: ${e.toString()}';
      });
    }
  }

  Future<void> _loadAssignedProviders() async {
    try {
      final physicianDetails = await _motherService.getPhysicianDetails();
      final fpWorkerDetails = await _motherService.getFPWorkerDetails();

      setState(() {
        _assignedProviders = {
          'physicianId': physicianDetails['uid'],
          'physicianName': physicianDetails['name'],
          'physicianSpecialization': physicianDetails['specialization'],
          'physicianPhone': physicianDetails['phone'],
          'physicianEmail': physicianDetails['email'],
          'hasPhysician': physicianDetails['hasPhysician'] ?? false,
          'fpWorkerId': fpWorkerDetails['uid'],
          'fpWorkerName': fpWorkerDetails['name'],
          'fpWorkerPhone': fpWorkerDetails['phone'],
          'fpWorkerEmail': fpWorkerDetails['email'],
        };
      });
    } catch (e) {
      print('❌ Error loading assigned providers: $e');
      // Don't set error state here, just log and continue with empty providers
    }
  }

  void _onTabTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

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
      body: _buildContent(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today), label: 'Appointments'),
          BottomNavigationBarItem(
              icon: Icon(Icons.health_and_safety), label: 'Symptoms'),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat'),
          BottomNavigationBarItem(icon: Icon(Icons.lightbulb), label: 'Advice'),
        ],
      ),
      floatingActionButton:
          _selectedIndex == 1 ? _buildEmergencyButton() : null,
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading your dashboard...'),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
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
              onPressed: _loadMotherData,
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    return _buildTabContent(_selectedIndex);
  }

  Widget _buildTabContent(int index) {
    switch (index) {
      case 0:
        return _MotherHomeContent(
          motherService: _motherService,
          chatService: _chatService,
          symptomService: _symptomService,
          motherId: _motherId,
          assignedProviders: _assignedProviders,
        );
      case 1:
        return _AppointmentsContent(
          motherService: _motherService,
          motherId: _motherId,
          assignedProviders: _assignedProviders,
        );
      case 2:
        return _SymptomsContent(
          motherService: _motherService,
          symptomService: _symptomService,
          motherId: _motherId,
          assignedProviders: _assignedProviders,
        );
      case 3:
        return _MotherChatContent(
          motherService: _motherService,
          chatService: _chatService,
          motherId: _motherId,
          assignedProviders: _assignedProviders,
        );
      case 4:
        return _AdviceContent(
          motherService: _motherService,
          symptomService: _symptomService,
          motherId: _motherId,
          assignedProviders: _assignedProviders,
        );
      default:
        return const Center(child: Text('Page not found'));
    }
  }

  Widget _buildEmergencyButton() {
    return FloatingActionButton(
      onPressed: () => _showEmergencyAlertDialog(context),
      backgroundColor: Colors.red,
      child: const Icon(Icons.warning, color: Colors.white),
    );
  }

  void _showEmergencyAlertDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning, color: Colors.red),
              SizedBox(width: 8),
              Text('Emergency Alert'),
            ],
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Send emergency alert to healthcare providers:'),
              SizedBox(height: 16),
              Text(
                  'This will notify your assigned physician and FP worker immediately.'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await _motherService
                      .reportEmergency('Emergency assistance needed!');
                  if (mounted) Navigator.of(context).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text('Emergency alert sent to healthcare team!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error sending alert: ${e.toString()}'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Send Alert'),
            ),
          ],
        );
      },
    );
  }
}

// ==================== HOME CONTENT ====================

class _MotherHomeContent extends StatefulWidget {
  final MotherService motherService;
  final ChatService chatService;
  final SymptomService symptomService;
  final String? motherId;
  final Map<String, dynamic> assignedProviders;

  const _MotherHomeContent({
    required this.motherService,
    required this.chatService,
    required this.symptomService,
    required this.motherId,
    required this.assignedProviders,
  });

  @override
  State<_MotherHomeContent> createState() => _MotherHomeContentState();
}

class _MotherHomeContentState extends State<_MotherHomeContent> {
  Map<String, dynamic>? _dashboardStats;
  bool _isLoadingStats = true;
  String? _statsError;

  @override
  void initState() {
    super.initState();
    _loadDashboardStats();
  }

  Future<void> _loadDashboardStats() async {
    try {
      setState(() {
        _isLoadingStats = true;
        _statsError = null;
      });

      final stats = await widget.motherService.getDashboardStats();
      setState(() {
        _dashboardStats = stats;
        _isLoadingStats = false;
      });
    } catch (e) {
      print('❌ Error loading dashboard stats: $e');
      setState(() {
        _isLoadingStats = false;
        _statsError = 'Failed to load statistics';
        _dashboardStats = {
          'appointments': 0,
          'symptoms': 0,
          'unreadMessages': 0,
          'pendingAdvice': 0,
        };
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
            // Welcome and Stats
            _buildWelcomeSection(),
            const SizedBox(height: 24),

            // Stats Overview
            _buildStatsOverview(),
            const SizedBox(height: 24),

            // Emergency Alert Card
            _buildEmergencyCard(),
            const SizedBox(height: 24),

            // Assigned Providers
            _buildProvidersSection(),
            const SizedBox(height: 24),

            // Quick Actions
            _buildQuickActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeSection() {
    return FutureBuilder<Map<String, dynamic>>(
      future: widget.motherService.getMotherProfile(),
      builder: (context, snapshot) {
        final profile = snapshot.data ?? {};
        final name = profile['fullName'] ?? 'Mother';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome, $name!',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.pink[700],
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'How are you feeling today?',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatsOverview() {
    if (_isLoadingStats) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_statsError != null) {
      return Center(
        child: Column(
          children: [
            Icon(Icons.error_outline, size: 32, color: Colors.red[300]),
            const SizedBox(height: 8),
            Text(
              _statsError!,
              style: TextStyle(color: Colors.red[700], fontSize: 12),
            ),
          ],
        ),
      );
    }

    final stats = _dashboardStats ?? {};
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.2,
      children: [
        _StatCard(
          title: 'Appointments',
          count: '${stats['appointments'] ?? 0}',
          color: Colors.blue,
          icon: Icons.calendar_today,
        ),
        _StatCard(
          title: 'Symptoms',
          count: '${stats['symptoms'] ?? 0}',
          color: Colors.orange,
          icon: Icons.health_and_safety,
        ),
        _StatCard(
          title: 'Messages',
          count: '${stats['unreadMessages'] ?? 0}',
          color: Colors.green,
          icon: Icons.chat,
        ),
        _StatCard(
          title: 'Advice',
          count: '${stats['pendingAdvice'] ?? 0}',
          color: Colors.purple,
          icon: Icons.lightbulb,
        ),
      ],
    );
  }

  Widget _buildEmergencyCard() {
    return GestureDetector(
      onTap: () => _showEmergencyDialog(),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.red[400]!, Colors.red[700]!],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.warning, color: Colors.white, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Emergency Alert',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14),
                  ),
                  Text(
                    'Tap for immediate help',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProvidersSection() {
    final hasPhysician = widget.assignedProviders['hasPhysician'] ?? false;
    final hasFPWorker = widget.assignedProviders['fpWorkerName'] != null;

    if (!hasPhysician && !hasFPWorker) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Healthcare Team',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(Icons.person_search, size: 48, color: Colors.grey[400]),
                  const SizedBox(height: 8),
                  const Text(
                    'No healthcare providers assigned',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () => _requestProviderAssignment(),
                    child: const Text('Request Provider Assignment'),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your Healthcare Team',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Column(
          children: [
            if (hasPhysician)
              _ProviderCard(
                name: widget.assignedProviders['physicianName'] ?? 'Unknown',
                role: 'Physician',
                specialization:
                    widget.assignedProviders['physicianSpecialization'] ??
                        'Healthcare',
                color: Colors.blue,
                onChat: () => _startChatWithProvider(
                  widget.assignedProviders['physicianId'],
                  widget.assignedProviders['physicianName'],
                  'physician',
                ),
              ),
            if (hasPhysician && hasFPWorker) const SizedBox(height: 12),
            if (hasFPWorker)
              _ProviderCard(
                name: widget.assignedProviders['fpWorkerName'] ?? 'Unknown',
                role: 'FP Worker',
                specialization: 'Family Planning',
                color: Colors.orange,
                onChat: () => _startChatWithProvider(
                  widget.assignedProviders['fpWorkerId'],
                  widget.assignedProviders['fpWorkerName'],
                  'fpworker',
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.0,
          children: [
            _QuickActionCard(
              title: 'Book Appointment',
              icon: Icons.calendar_today,
              color: Colors.green,
              onTap: () {
                if (widget.motherId != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AppointmentBookingScreen(
                        motherId: widget.motherId!,
                        assignedProviders: widget.assignedProviders,
                      ),
                    ),
                  );
                } else {
                  _showErrorSnackbar('Please log in to book appointments');
                }
              },
            ),
            _QuickActionCard(
              title: 'Chat with Provider',
              icon: Icons.chat,
              color: Colors.blue,
              onTap: () {
                // Navigate to chat tab
                final dashboardState =
                    context.findAncestorStateOfType<_MotherDashboardState>();
                if (dashboardState != null) {
                  dashboardState._onTabTapped(3);
                }
              },
            ),
            _QuickActionCard(
              title: 'Report Symptoms',
              icon: Icons.health_and_safety,
              color: Colors.orange,
              onTap: () {
                if (widget.motherId != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SymptomReportScreen(),
                    ),
                  );
                } else {
                  _showErrorSnackbar('Please log in to report symptoms');
                }
              },
            ),
            _QuickActionCard(
              title: 'View Medical Advice',
              icon: Icons.assignment,
              color: Colors.purple,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MotherAdviceScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  void _showEmergencyDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report Emergency'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('This will immediately notify your healthcare team.'),
            SizedBox(height: 16),
            Text('Are you sure you want to send an emergency alert?'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                if (widget.motherId != null) {
                  await widget.motherService
                      .reportEmergency('Immediate medical assistance needed');
                  if (mounted) Navigator.pop(context);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text('Emergency alert sent to healthcare team'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error sending alert: ${e.toString()}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Send Alert'),
          ),
        ],
      ),
    );
  }

  Future<void> _startChatWithProvider(
    String? staffId,
    String? staffName,
    String staffType,
  ) async {
    if (widget.motherId == null || staffId == null || staffName == null) {
      _showErrorSnackbar('Cannot start chat: Missing provider information');
      return;
    }

    try {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(
            currentUserId: widget.motherId!,
            otherUserId: staffId,
            otherUserName: staffName,
            currentUserRole: 'mother',
            otherUserRole: staffType,
          ),
        ),
      );
    } catch (e) {
      _showErrorSnackbar('Failed to start chat: ${e.toString()}');
    }
  }

  void _requestProviderAssignment() {
    try {
      widget.motherService.requestProviderAssignment();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Provider assignment request sent to admin'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      _showErrorSnackbar(
          'Failed to request provider assignment: ${e.toString()}');
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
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
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 28, color: color),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                count,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProviderCard extends StatelessWidget {
  final String name;
  final String role;
  final String specialization;
  final Color color;
  final VoidCallback onChat;

  const _ProviderCard({
    required this.name,
    required this.role,
    required this.specialization,
    required this.color,
    required this.onChat,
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
              radius: 20,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  Text(
                    '$role • $specialization',
                    style: const TextStyle(fontSize: 11),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.chat, color: color, size: 20),
              onPressed: onChat,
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
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 28, color: color),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================== APPOINTMENTS CONTENT ====================

class _AppointmentsContent extends StatelessWidget {
  final MotherService motherService;
  final String? motherId;
  final Map<String, dynamic> assignedProviders;

  const _AppointmentsContent({
    required this.motherService,
    required this.motherId,
    required this.assignedProviders,
  });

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
                label: const Text('Book Appointment'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: motherId == null
                ? const Center(
                    child: Text('Please log in to view appointments'))
                : StreamBuilder<QuerySnapshot>(
                    stream: motherService.getAppointments(),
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
                              Text(
                                'Error loading appointments',
                                style: TextStyle(color: Colors.red[700]),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: () {
                                  // Retry logic if needed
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
                              Icon(Icons.calendar_today,
                                  size: 64, color: Colors.grey),
                              SizedBox(height: 16),
                              Text('No appointments booked'),
                              SizedBox(height: 8),
                              Text(
                                'Tap the "Book Appointment" button to schedule one',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        );
                      }

                      final appointments = snapshot.data!.docs;
                      return ListView.builder(
                        itemCount: appointments.length,
                        itemBuilder: (context, index) {
                          final appointment = appointments[index];
                          final data =
                              appointment.data() as Map<String, dynamic>? ?? {};
                          final timestamp = data['appointmentDate'];
                          final date = timestamp != null
                              ? (timestamp as Timestamp).toDate()
                              : DateTime.now();

                          return _AppointmentCard(
                            date: DateFormat('MMM dd, yyyy').format(date),
                            time: DateFormat('HH:mm').format(date),
                            type: data['appointmentType'] ?? 'Checkup',
                            status: data['status'] ?? 'pending',
                            notes: data['notes'] ?? 'No notes provided',
                            physicianName: data['physicianName'] ?? 'Physician',
                            appointmentId: appointment.id,
                            motherService: motherService,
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
    if (motherId != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AppointmentBookingScreen(
            motherId: motherId!,
            assignedProviders: assignedProviders,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in to book appointments'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

class _AppointmentCard extends StatefulWidget {
  final String date;
  final String time;
  final String type;
  final String status;
  final String notes;
  final String physicianName;
  final String appointmentId;
  final MotherService motherService;

  const _AppointmentCard({
    required this.date,
    required this.time,
    required this.type,
    required this.status,
    required this.notes,
    required this.physicianName,
    required this.appointmentId,
    required this.motherService,
  });

  @override
  State<_AppointmentCard> createState() => __AppointmentCardState();
}

class __AppointmentCardState extends State<_AppointmentCard> {
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(
          _getAppointmentIcon(widget.type),
          color: _getStatusColor(widget.status),
          size: 24,
        ),
        title: Text(
          '${widget.type} with ${widget.physicianName}',
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${widget.date} at ${widget.time}'),
            Text('Notes: ${widget.notes}',
                style: const TextStyle(fontSize: 12),
                overflow: TextOverflow.ellipsis,
                maxLines: 1),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Chip(
              label: Text(
                widget.status.toUpperCase(),
                style: const TextStyle(fontSize: 10),
              ),
              backgroundColor: _getStatusColor(widget.status).withOpacity(0.2),
              labelStyle: TextStyle(
                color: _getStatusColor(widget.status),
                fontSize: 10,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, size: 20),
              onSelected: (value) => _handleAppointmentAction(context, value),
              itemBuilder: (context) => [
                if (widget.status.toLowerCase() == 'pending' ||
                    widget.status.toLowerCase() == 'scheduled')
                  const PopupMenuItem(
                    value: 'cancel',
                    child: Row(
                      children: [
                        Icon(Icons.cancel, color: Colors.red, size: 18),
                        SizedBox(width: 8),
                        Text('Cancel'),
                      ],
                    ),
                  ),
                if (widget.status.toLowerCase() == 'pending' ||
                    widget.status.toLowerCase() == 'scheduled')
                  const PopupMenuItem(
                    value: 'reschedule',
                    child: Row(
                      children: [
                        Icon(Icons.schedule, color: Colors.blue, size: 18),
                        SizedBox(width: 8),
                        Text('Reschedule'),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _getAppointmentIcon(String type) {
    switch (type.toLowerCase()) {
      case 'emergency':
        return Icons.warning;
      case 'consultation':
        return Icons.people;
      case 'checkup':
        return Icons.medical_services;
      default:
        return Icons.calendar_today;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
      case 'scheduled':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      case 'completed':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  void _handleAppointmentAction(BuildContext context, String action) {
    switch (action) {
      case 'cancel':
        _cancelAppointment(context);
        break;
      case 'reschedule':
        // TODO: Implement reschedule functionality
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reschedule feature coming soon')),
        );
        break;
    }
  }

  void _cancelAppointment(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Appointment'),
        content:
            const Text('Are you sure you want to cancel this appointment?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await widget.motherService
                    .cancelAppointment(widget.appointmentId);
                if (mounted) Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Appointment cancelled successfully'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content:
                          Text('Error cancelling appointment: ${e.toString()}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
  }
}

// ==================== SYMPTOMS CONTENT ====================

class _SymptomsContent extends StatelessWidget {
  final MotherService motherService;
  final SymptomService symptomService;
  final String? motherId;
  final Map<String, dynamic> assignedProviders;

  const _SymptomsContent({
    required this.motherService,
    required this.symptomService,
    required this.motherId,
    required this.assignedProviders,
  });

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          bottom: TabBar(
            labelColor: Colors.pink[600],
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.pink[600],
            tabs: const [
              Tab(text: 'Report Symptoms'),
              Tab(text: 'View Medical Advice'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            // These will be implemented in separate widgets
            Center(child: Text('Symptom Reporting Tab')),
            Center(child: Text('Medical Advice Tab')),
          ],
        ),
      ),
    );
  }
}

// ==================== MOTHER CHAT CONTENT ====================

class _MotherChatContent extends StatefulWidget {
  final MotherService motherService;
  final ChatService chatService;
  final String? motherId;
  final Map<String, dynamic> assignedProviders;

  const _MotherChatContent({
    required this.motherService,
    required this.chatService,
    required this.motherId,
    required this.assignedProviders,
  });

  @override
  State<_MotherChatContent> createState() => _MotherChatContentState();
}

class _MotherChatContentState extends State<_MotherChatContent> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chat with Healthcare Team',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<Map<String, dynamic>>(
              stream: widget.motherService.getMotherAssignedStaff(),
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
                        const Text('Error loading assigned staff'),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: Text('No assigned staff found'),
                  );
                }

                final assignedStaff = snapshot.data!;
                final physicianId = assignedStaff['physicianId'];
                final fpWorkerId = assignedStaff['fpWorkerId'];

                return ListView(
                  children: [
                    if (physicianId != null)
                      _StaffChatTile(
                        staffId: physicianId,
                        staffType: 'Physician',
                        motherService: widget.motherService,
                      ),
                    if (fpWorkerId != null)
                      _StaffChatTile(
                        staffId: fpWorkerId,
                        staffType: 'FP Worker',
                        motherService: widget.motherService,
                      ),
                    if (physicianId == null && fpWorkerId == null)
                      const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.group, size: 64, color: Colors.grey),
                            SizedBox(height: 16),
                            Text('No staff assigned yet'),
                            SizedBox(height: 8),
                            Text(
                              'You will be able to chat once staff is assigned',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StaffChatTile extends StatelessWidget {
  final String staffId;
  final String staffType;
  final MotherService motherService;

  const _StaffChatTile({
    required this.staffId,
    required this.staffType,
    required this.motherService,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: motherService.getStaffDetails(staffId, staffType),
      builder: (context, staffSnapshot) {
        final staff = staffSnapshot.data ?? {};
        final staffName = staff['fullName'] ?? 'Unknown $staffType';

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            onTap: () => _openChat(context, staffId, staffName, staffType),
            leading: CircleAvatar(
              backgroundColor:
                  staffType == 'Physician' ? Colors.blue : Colors.green,
              child: Text(
                staffName.isNotEmpty ? staffName[0].toUpperCase() : '?',
                style: const TextStyle(color: Colors.white),
              ),
            ),
            title: Text(staffName),
            subtitle: Text(staffType),
            trailing: StreamBuilder<QuerySnapshot>(
              stream: motherService.getLatestMessageWithStaff(staffId),
              builder: (context, messageSnapshot) {
                if (messageSnapshot.hasData &&
                    messageSnapshot.data!.docs.isNotEmpty) {
                  final latestMessage = messageSnapshot.data!.docs.first;
                  final data =
                      latestMessage.data() as Map<String, dynamic>? ?? {};
                  final isUnread = data['read'] == false &&
                      data['senderId'] !=
                          staffId; // Message from staff is unread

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
      },
    );
  }

  void _openChat(BuildContext context, String staffId, String staffName,
      String staffType) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          currentUserId: motherService.getCurrentUserId() ?? '',
          otherUserId: staffId,
          otherUserName: staffName,
          currentUserRole: 'mother',
          otherUserRole: staffType.toLowerCase(),
        ),
      ),
    );
  }
}

// ==================== ADVICE CONTENT ====================

class _AdviceContent extends StatelessWidget {
  final MotherService motherService;
  final SymptomService symptomService;
  final String? motherId;
  final Map<String, dynamic> assignedProviders;

  const _AdviceContent({
    required this.motherService,
    required this.symptomService,
    required this.motherId,
    required this.assignedProviders,
  });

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
                'Medical Advice',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              ElevatedButton.icon(
                onPressed: () => _navigateToAdviceRequest(context),
                icon: const Icon(Icons.add),
                label: const Text('Request Advice'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Advice Tabs
          Expanded(
            child: DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  const TabBar(
                    tabs: [
                      Tab(text: 'Medical Advice'),
                      Tab(text: 'Family Planning'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        // Medical Advice Tab
                        _buildMedicalAdviceList(),
                        // Family Planning Advice Tab
                        _buildFamilyPlanningAdviceList(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicalAdviceList() {
    return motherId == null
        ? const Center(child: Text('Please log in to view advice'))
        : StreamBuilder<QuerySnapshot>(
            stream: motherService.getTreatmentAdvice(),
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
                      Text(
                        'Error loading medical advice',
                        style: TextStyle(color: Colors.red[700]),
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
                      Icon(Icons.medical_services,
                          size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('No medical advice yet'),
                      SizedBox(height: 8),
                      Text(
                        'Your physician will provide medical advice here',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                );
              }

              final adviceList = snapshot.data!.docs;
              return ListView.builder(
                itemCount: adviceList.length,
                itemBuilder: (context, index) {
                  final advice = adviceList[index];
                  final data = advice.data() as Map<String, dynamic>? ?? {};
                  final timestamp = data['timestamp'];
                  final date = timestamp != null
                      ? DateFormat('MMM dd, HH:mm')
                          .format((timestamp as Timestamp).toDate())
                      : 'Unknown date';

                  return _MedicalAdviceCard(
                    type: data['type'] ?? 'General',
                    advice: data['advice'] ?? 'No advice provided',
                    diagnosis: data['diagnosis'],
                    physicianName: data['physicianName'] ?? 'Physician',
                    date: date,
                    isRead: data['read'] ?? false,
                    adviceId: advice.id,
                    motherService: motherService,
                  );
                },
              );
            },
          );
  }

  Widget _buildFamilyPlanningAdviceList() {
    return motherId == null
        ? const Center(child: Text('Please log in to view advice'))
        : StreamBuilder<QuerySnapshot>(
            stream: motherService.getFamilyPlanningAdvice(),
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
                      Text(
                        'Error loading family planning advice',
                        style: TextStyle(color: Colors.red[700]),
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
                      Icon(Icons.family_restroom, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('No family planning advice yet'),
                      SizedBox(height: 8),
                      Text(
                        'Your FP worker will provide family planning advice here',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                );
              }

              final adviceList = snapshot.data!.docs;
              return ListView.builder(
                itemCount: adviceList.length,
                itemBuilder: (context, index) {
                  final advice = adviceList[index];
                  final data = advice.data() as Map<String, dynamic>? ?? {};
                  final timestamp = data['timestamp'];
                  final date = timestamp != null
                      ? DateFormat('MMM dd, HH:mm')
                          .format((timestamp as Timestamp).toDate())
                      : 'Unknown date';

                  return _FamilyPlanningAdviceCard(
                    type: data['type'] ?? 'General',
                    advice: data['advice'] ?? 'No advice provided',
                    method: data['method'],
                    duration: data['duration'],
                    fpWorkerName: data['fpWorkerName'] ?? 'FP Worker',
                    date: date,
                    isRead: data['read'] ?? false,
                    adviceId: advice.id,
                    motherService: motherService,
                  );
                },
              );
            },
          );
  }

  void _navigateToAdviceRequest(BuildContext context) {
    if (motherId != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AdviceRequestScreen(
            motherId: motherId!,
            assignedProviders: assignedProviders,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in to request advice'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

class _MedicalAdviceCard extends StatelessWidget {
  final String type;
  final String advice;
  final String? diagnosis;
  final String physicianName;
  final String date;
  final bool isRead;
  final String adviceId;
  final MotherService motherService;

  const _MedicalAdviceCard({
    required this.type,
    required this.advice,
    required this.diagnosis,
    required this.physicianName,
    required this.date,
    required this.isRead,
    required this.adviceId,
    required this.motherService,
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
                Chip(
                  label: Text(
                    type.toUpperCase(),
                    style: const TextStyle(fontSize: 10),
                  ),
                  backgroundColor: Colors.blue[100],
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                ),
                if (!isRead)
                  GestureDetector(
                    onTap: () => _markAsRead(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'NEW',
                        style: TextStyle(color: Colors.white, fontSize: 8),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'From: Dr. $physicianName',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
            if (diagnosis != null && diagnosis!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Diagnosis: $diagnosis',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.green,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
              ),
            ],
            const SizedBox(height: 8),
            Text(
              advice,
              style: const TextStyle(fontSize: 13),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  date,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
                if (isRead)
                  const Text(
                    'READ',
                    style: TextStyle(
                      fontSize: 9,
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _markAsRead(BuildContext context) {
    try {
      motherService.markAdviceAsRead(adviceId, 'medical');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Marked as read'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error marking as read: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

class _FamilyPlanningAdviceCard extends StatelessWidget {
  final String type;
  final String advice;
  final String? method;
  final String? duration;
  final String fpWorkerName;
  final String date;
  final bool isRead;
  final String adviceId;
  final MotherService motherService;

  const _FamilyPlanningAdviceCard({
    required this.type,
    required this.advice,
    required this.method,
    required this.duration,
    required this.fpWorkerName,
    required this.date,
    required this.isRead,
    required this.adviceId,
    required this.motherService,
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
                Chip(
                  label: Text(
                    type.toUpperCase(),
                    style: const TextStyle(fontSize: 10),
                  ),
                  backgroundColor: Colors.orange[100],
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                ),
                if (!isRead)
                  GestureDetector(
                    onTap: () => _markAsRead(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'NEW',
                        style: TextStyle(color: Colors.white, fontSize: 8),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'From: $fpWorkerName',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
            if (method != null && method!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Method: $method',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ],
            if (duration != null && duration!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Duration: $duration',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ],
            const SizedBox(height: 8),
            Text(
              advice,
              style: const TextStyle(fontSize: 13),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  date,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
                if (isRead)
                  const Text(
                    'READ',
                    style: TextStyle(
                      fontSize: 9,
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _markAsRead(BuildContext context) {
    try {
      motherService.markAdviceAsRead(adviceId, 'family_planning');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Marked as read'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error marking as read: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
