import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../services/user_service.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;
  late UserService _userService;

  @override
  void initState() {
    super.initState();
    _userService = UserService();
  }

  final List<AdminTab> _tabs = [
    AdminTab(label: 'Dashboard', icon: Icons.dashboard),
    AdminTab(label: 'Users', icon: Icons.people),
    AdminTab(label: 'Assignments', icon: Icons.assignment),
    AdminTab(label: 'Alerts', icon: Icons.notifications),
    AdminTab(label: 'Settings', icon: Icons.settings),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: Colors.purple[700],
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
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            labelType: NavigationRailLabelType.all,
            destinations: _tabs
                .map((tab) => NavigationRailDestination(
                      icon: Icon(tab.icon),
                      label: Text(tab.label),
                    ))
                .toList(),
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(
            child: _buildContent(_selectedIndex),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(int index) {
    switch (index) {
      case 0:
        return _DashboardContent(userService: _userService);
      case 1:
        return _UsersContent(userService: _userService);
      case 2:
        return _AssignmentsContent(userService: _userService);
      case 3:
        return _AlertsContent(userService: _userService);
      case 4:
        return _SettingsContent();
      default:
        return const Center(child: Text('Select a tab'));
    }
  }
}

class AdminTab {
  final String label;
  final IconData icon;
  AdminTab({required this.label, required this.icon});
}

// ==================== DASHBOARD CONTENT ====================

class _DashboardContent extends StatelessWidget {
  final UserService userService;

  const _DashboardContent({required this.userService});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'System Overview',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 20),
          FutureBuilder<Map<String, dynamic>>(
            future: userService.getDashboardStats(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    children: [
                      Icon(Icons.error, size: 64, color: Colors.red[300]),
                      const SizedBox(height: 16),
                      Text(
                        'Error loading stats',
                        style: TextStyle(color: Colors.red[700]),
                      ),
                    ],
                  ),
                );
              }

              final stats = snapshot.data ?? {};
              return GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  _StatCard(
                    title: 'Total Mothers',
                    count: '${stats['totalMothers'] ?? 0}',
                    color: Colors.pink,
                    icon: Icons.family_restroom,
                  ),
                  _StatCard(
                    title: 'Physicians',
                    count: '${stats['totalPhysicians'] ?? 0}',
                    color: Colors.blue,
                    icon: Icons.medical_services,
                  ),
                  _StatCard(
                    title: 'FP Workers',
                    count: '${stats['totalFPWorkers'] ?? 0}',
                    color: Colors.orange,
                    icon: Icons.people_alt,
                  ),
                  _StatCard(
                    title: 'Active Alerts',
                    count: '${stats['activeAlerts'] ?? 0}',
                    color: Colors.red,
                    icon: Icons.warning,
                  ),
                ],
              );
            },
          ),
        ],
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
      elevation: 2,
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
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 8),
            Text(
              count,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== USERS CONTENT ====================

class _UsersContent extends StatelessWidget {
  final UserService userService;

  const _UsersContent({required this.userService});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Manage Users',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: () => context.push('/physician-register'),
                icon: const Icon(Icons.add),
                label: const Text('Register Physician'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () => context.push('/fpworker-register'),
                icon: const Icon(Icons.add),
                label: const Text('Register FP Worker'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: userService.getAllUsers(),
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
                          'Error loading users',
                          style: TextStyle(color: Colors.red[700]),
                        ),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.people_outline,
                            size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No users found'),
                      ],
                    ),
                  );
                }

                final users = snapshot.data!;
                return ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];
                    return _UserTile(user: user);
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

class _UserTile extends StatelessWidget {
  final Map<String, dynamic> user;

  const _UserTile({required this.user});

  @override
  Widget build(BuildContext context) {
    final name = user['fullName'] ?? 'Unknown';
    final role = user['role'] ?? 'Unknown';
    final email = user['email'] ?? 'No email';
    final isActive = user['isActive'] ?? true;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getRoleColor(role),
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: const TextStyle(color: Colors.white),
          ),
        ),
        title: Text(name),
        subtitle: Text('${role.toUpperCase()} • $email'),
        trailing: Icon(
          isActive ? Icons.check_circle : Icons.remove_circle,
          color: isActive ? Colors.green : Colors.grey,
        ),
      ),
    );
  }

  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return Colors.purple;
      case 'physician':
        return Colors.blue;
      case 'fpworker':
        return Colors.orange;
      case 'mother':
        return Colors.pink;
      default:
        return Colors.grey;
    }
  }
}

// ==================== ASSIGNMENTS CONTENT ====================

class _AssignmentsContent extends StatelessWidget {
  final UserService userService;

  const _AssignmentsContent({required this.userService});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Assign Providers to Mothers',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: userService.getMothers(),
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
                          'Error loading mothers',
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
                        Icon(Icons.people_outline,
                            size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No mothers registered yet'),
                      ],
                    ),
                  );
                }

                final mothers = snapshot.data!.docs;
                return ListView.builder(
                  itemCount: mothers.length,
                  itemBuilder: (context, index) {
                    final mother = mothers[index];
                    final data = mother.data() as Map<String, dynamic>;
                    return _AssignmentTile(
                      motherId: mother.id,
                      motherName: data['fullName'] ?? 'Unknown Mother',
                      physicianId: data['assignedPhysician'],
                      fpWorkerId: data['assignedFPWorker'],
                      userService: userService,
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

// ==================== ASSIGNMENT TILE ====================

class _AssignmentTile extends StatefulWidget {
  final String motherId;
  final String motherName;
  final String? physicianId;
  final String? fpWorkerId;
  final UserService userService;

  const _AssignmentTile({
    required this.motherId,
    required this.motherName,
    required this.physicianId,
    required this.fpWorkerId,
    required this.userService,
  });

  @override
  State<_AssignmentTile> createState() => _AssignmentTileState();
}

class _AssignmentTileState extends State<_AssignmentTile> {
  String? _selectedPhysician;
  String? _selectedFPWorker;

  @override
  void initState() {
    super.initState();
    _selectedPhysician = widget.physicianId;
    _selectedFPWorker = widget.fpWorkerId;
  }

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
              children: [
                const Icon(Icons.person, size: 20, color: Colors.pink),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.motherName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _AssignmentDropdown(
                    label: 'Physician',
                    currentId: _selectedPhysician,
                    onAssign: (physicianId) async {
                      setState(() => _selectedPhysician = physicianId);
                      if (physicianId.isNotEmpty) {
                        try {
                          await widget.userService.assignPhysicianToMother(
                            widget.motherId,
                            physicianId,
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Physician assigned successfully'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: ${e.toString()}'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                    stream: widget.userService.getPhysicians(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _AssignmentDropdown(
                    label: 'FP Worker',
                    currentId: _selectedFPWorker,
                    onAssign: (fpWorkerId) async {
                      setState(() => _selectedFPWorker = fpWorkerId);
                      if (fpWorkerId.isNotEmpty) {
                        try {
                          await widget.userService.assignFPWorkerToMother(
                            widget.motherId,
                            fpWorkerId,
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('FP Worker assigned successfully'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: ${e.toString()}'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                    stream: widget.userService.getFPWorkers(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== ASSIGNMENT DROPDOWN ====================

class _AssignmentDropdown extends StatelessWidget {
  final String label;
  final String? currentId;
  final Function(String) onAssign;
  final Stream<QuerySnapshot> stream;

  const _AssignmentDropdown({
    required this.label,
    required this.currentId,
    required this.onAssign,
    required this.stream,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        // Show loading state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return TextField(
            decoration: InputDecoration(
              labelText: 'Loading $label...',
              border: const OutlineInputBorder(),
            ),
            enabled: false,
          );
        }

        // Show error state
        if (snapshot.hasError) {
          return TextField(
            decoration: InputDecoration(
              labelText: 'Error loading $label',
              border: const OutlineInputBorder(),
            ),
            enabled: false,
          );
        }

        // Show empty state
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return TextField(
            decoration: InputDecoration(
              labelText: 'No $label available',
              border: const OutlineInputBorder(),
            ),
            enabled: false,
          );
        }

        final items = snapshot.data!.docs;

        return DropdownButtonFormField<String>(
          value: currentId?.isEmpty ?? true ? null : currentId,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
          items: [
            const DropdownMenuItem<String>(
              value: '',
              child: Text('Select...'),
            ),
            ...items.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final name = data['fullName'] ?? 'Unknown';
              return DropdownMenuItem<String>(
                value: doc.id,
                child: Text(name),
              );
            }).toList(),
          ],
          onChanged: (value) {
            if (value != null) {
              onAssign(value);
            }
          },
        );
      },
    );
  }
}

// ==================== ALERTS CONTENT ====================

class _AlertsContent extends StatelessWidget {
  final UserService userService;

  const _AlertsContent({required this.userService});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Emergency Alerts',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: userService.getAlerts(),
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
                          'Error loading alerts',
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
                        Icon(Icons.notifications_none,
                            size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No alerts at this time'),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final alert = snapshot.data!.docs[index];
                    final data = alert.data() as Map<String, dynamic>;
                    return _AlertTile(
                      alertId: alert.id,
                      message: data['message'] ?? 'Unknown alert',
                      severity: data['severity'] ?? 'Normal',
                      isResolved: data['isResolved'] ?? false,
                      onResolve: () {
                        userService.resolveAlert(alert.id);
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

class _AlertTile extends StatelessWidget {
  final String alertId;
  final String message;
  final String severity;
  final bool isResolved;
  final VoidCallback onResolve;

  const _AlertTile({
    required this.alertId,
    required this.message,
    required this.severity,
    required this.isResolved,
    required this.onResolve,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(
          Icons.warning,
          color: isResolved
              ? Colors.grey
              : (severity == 'Critical' ? Colors.red : Colors.orange),
        ),
        title: Text(message),
        subtitle: Text('Severity: $severity'),
        trailing: isResolved
            ? const Chip(
                label: Text('Resolved'),
                backgroundColor: Colors.green,
                labelStyle: TextStyle(color: Colors.white),
              )
            : ElevatedButton(
                onPressed: onResolve,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Resolve'),
              ),
      ),
    );
  }
}

// ==================== SETTINGS CONTENT ====================

class _SettingsContent extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'System Settings',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Enable Notifications'),
                  value: true,
                  onChanged: (value) {},
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.backup),
                  title: const Text('Backup Data'),
                  trailing: const Icon(Icons.arrow_forward),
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
