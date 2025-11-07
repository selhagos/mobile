import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    // If user is already logged in, show welcome message with dashboard option
    if (authProvider.isLoggedIn) {
      return _buildLoggedInView(context, authProvider);
    }

    // If user is not logged in, show role selection
    return _buildRoleSelectionView(context);
  }

  Widget _buildLoggedInView(BuildContext context, AuthProvider authProvider) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MAMHAS'),
        backgroundColor: const Color(0xFF2E7D32),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              try {
                await authProvider.logout();
                // Router will automatically redirect due to auth state change
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Logout failed: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.green[50]!,
              Colors.blue[50]!,
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 40),
                Container(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.favorite,
                        size: 60,
                        color: Colors.green[700],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Welcome Back!',
                        style:
                            Theme.of(context).textTheme.headlineLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green[700],
                                ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        authProvider.userData?['fullName'] ??
                            authProvider.user?.email ??
                            'User',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.black87,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Chip(
                        label: Text(
                          'Role: ${authProvider.userRole?.toUpperCase() ?? 'Unknown'}',
                          style: const TextStyle(color: Colors.white),
                        ),
                        backgroundColor: Colors.green[700],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _RoleButton(
                    icon: _getDashboardIcon(authProvider.userRole),
                    label: 'Go to Dashboard',
                    description:
                        'Access your ${authProvider.userRole} dashboard',
                    onTap: () {
                      _navigateToDashboard(context, authProvider.userRole);
                    },
                    color: Colors.green[700]!,
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextButton.icon(
                    onPressed: () async {
                      try {
                        await authProvider.logout();
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Logout failed: $e'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Logout'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey[700],
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleSelectionView(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.green[50]!,
              Colors.blue[50]!,
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 40),
                Container(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.favorite,
                        size: 60,
                        color: Colors.green[700],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'MAMHAS',
                        style:
                            Theme.of(context).textTheme.headlineLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green[700],
                                ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Mobile Assisted Maternal Health Advisor System',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      _RoleButton(
                        icon: Icons.admin_panel_settings,
                        label: 'Admin',
                        description: 'Manage system and users',
                        onTap: () {
                          print(
                              '[v0] Admin button tapped, navigating to /login/admin');
                          context.push('/login/admin');
                        },
                        color: Colors.purple,
                      ),
                      const SizedBox(height: 16),
                      _RoleButton(
                        icon: Icons.pregnant_woman,
                        label: 'Mother',
                        description: 'Get health advice and support',
                        onTap: () {
                          print(
                              '[v0] Mother button tapped, navigating to /login/mother');
                          context.push('/login/mother');
                        },
                        color: Colors.pink,
                      ),
                      const SizedBox(height: 16),
                      _RoleButton(
                        icon: Icons.local_hospital,
                        label: 'Physician',
                        description: 'Provide medical care',
                        onTap: () {
                          print(
                              '[v0] Physician button tapped, navigating to /login/physician');
                          context.push('/login/physician');
                        },
                        color: Colors.blue,
                      ),
                      const SizedBox(height: 16),
                      _RoleButton(
                        icon: Icons.people,
                        label: 'FP Worker',
                        description: 'Family planning services',
                        onTap: () {
                          print(
                              '[v0] FP Worker button tapped, navigating to /login/fpworker');
                          context.push('/login/fpworker');
                        },
                        color: Colors.orange,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                // Registration Section
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      Text(
                        'New to MAMHAS?',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: Colors.grey[700],
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          OutlinedButton(
                            onPressed: () => context.push('/mother-register'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.pink,
                              side: const BorderSide(color: Colors.pink),
                            ),
                            child: const Text('Mother Registration'),
                          ),
                          OutlinedButton(
                            onPressed: () =>
                                context.push('/physician-register'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.blue,
                              side: const BorderSide(color: Colors.blue),
                            ),
                            child: const Text('Physician Registration'),
                          ),
                          OutlinedButton(
                            onPressed: () => context.push('/fpworker-register'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.orange,
                              side: const BorderSide(color: Colors.orange),
                            ),
                            child: const Text('FP Worker Registration'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _navigateToDashboard(BuildContext context, String? userRole) {
    switch (userRole) {
      case 'admin':
        context.go('/admin-dashboard');
        break;
      case 'mother':
        context.go('/mother-dashboard');
        break;
      case 'physician':
        context.go('/physician-dashboard');
        break;
      case 'fpworker':
        context.go('/fpworker-dashboard');
        break;
      default:
        context.go('/');
    }
  }

  IconData _getDashboardIcon(String? userRole) {
    switch (userRole) {
      case 'admin':
        return Icons.admin_panel_settings;
      case 'mother':
        return Icons.pregnant_woman;
      case 'physician':
        return Icons.local_hospital;
      case 'fpworker':
        return Icons.people;
      default:
        return Icons.dashboard;
    }
  }
}

class _RoleButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final String description;
  final VoidCallback onTap;
  final Color color;

  const _RoleButton({
    required this.icon,
    required this.label,
    required this.description,
    required this.onTap,
    required this.color,
  });

  @override
  State<_RoleButton> createState() => _RoleButtonState();
}

class _RoleButtonState extends State<_RoleButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: widget.color.withOpacity(_isPressed ? 0.6 : 0.3),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: widget.color.withOpacity(_isPressed ? 0.2 : 0.1),
              blurRadius: _isPressed ? 12 : 8,
              offset: Offset(0, _isPressed ? 2 : 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: widget.color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(12),
              child: Icon(widget.icon, color: widget.color, size: 32),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.label,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey[600],
                        ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: widget.color,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
