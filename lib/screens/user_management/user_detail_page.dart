// screens/user_management/user_detail_page.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import '../../services/user_service.dart';

class UserDetailPage extends StatefulWidget {
  final String userId;
  final String collection;

  const UserDetailPage({
    super.key,
    required this.userId,
    required this.collection,
  });

  @override
  State<UserDetailPage> createState() => _UserDetailPageState();
}

class _UserDetailPageState extends State<UserDetailPage> {
  final UserService _userService = UserService();
  Map<String, dynamic>? _userData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserDetails();
  }

  Future<void> _loadUserDetails() async {
    try {
      final userData =
          await _userService.getUserDetails(widget.userId, widget.collection);
      setState(() {
        _userData = userData;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading user details: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Details'),
        backgroundColor: Colors.purple[700],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              // TODO: Implement edit functionality
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _userData == null
              ? const Center(child: Text('User not found'))
              : _buildUserDetails(),
    );
  }

  Widget _buildUserDetails() {
    final user = _userData!;
    final role = user['role'] ?? 'Unknown';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile Header
          _buildProfileHeader(user, role),

          const SizedBox(height: 24),

          // Personal Information
          _buildSection(
            title: 'Personal Information',
            icon: Icons.person,
            children: [
              _buildDetailItem('Full Name', user['fullName'] ?? 'Not provided'),
              _buildDetailItem('Email', user['email'] ?? 'Not provided'),
              _buildDetailItem('Phone', user['phone'] ?? 'Not provided'),
              _buildDetailItem('Role', role.toUpperCase()),
              if (user['dateOfBirth'] != null)
                _buildDetailItem('Date of Birth', user['dateOfBirth']),
            ],
          ),

          // Role-specific Information
          if (role == 'mother') _buildMotherDetails(user),
          if (role == 'physician') _buildPhysicianDetails(user),
          if (role == 'fpworker') _buildFPWorkerDetails(user),

          // System Information
          _buildSection(
            title: 'System Information',
            icon: Icons.settings,
            children: [
              _buildDetailItem('User ID', widget.userId),
              _buildDetailItem('Collection', widget.collection),
              _buildDetailItem(
                'Status',
                (user['isActive'] ?? true) ? 'Active' : 'Inactive',
                color: (user['isActive'] ?? true) ? Colors.green : Colors.red,
              ),
              if (user['createdAt'] != null)
                _buildDetailItem(
                    'Registered', _formatTimestamp(user['createdAt'])),
            ],
          ),

          const SizedBox(height: 20),
          _buildActionButtons(),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(Map<String, dynamic> user, String role) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: _getRoleColor(role),
              child: Text(
                user['fullName'] != null && user['fullName'].isNotEmpty
                    ? user['fullName'][0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  fontSize: 24,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user['fullName'] ?? 'Unknown User',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Chip(
                    label: Text(
                      role.toUpperCase(),
                      style: const TextStyle(color: Colors.white),
                    ),
                    backgroundColor: _getRoleColor(role),
                  ),
                  if (user['email'] != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      user['email'],
                      style: TextStyle(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMotherDetails(Map<String, dynamic> user) {
    return _buildSection(
      title: 'Mother Details',
      icon: Icons.family_restroom,
      children: [
        _buildDetailItem(
            'Gestational Age', user['gestationalAge'] ?? 'Not provided'),
        _buildDetailItem('Due Date', user['dueDate'] ?? 'Not provided'),
        _buildDetailItem('Blood Type', user['bloodType'] ?? 'Not provided'),
        if (user['assignedPhysician'] != null &&
            user['assignedPhysician'].isNotEmpty)
          FutureBuilder<String>(
            future: _userService.getPhysicianName(user['assignedPhysician']),
            builder: (context, snapshot) {
              return _buildDetailItem(
                  'Assigned Physician', snapshot.data ?? 'Loading...');
            },
          ),
        if (user['assignedFPWorker'] != null &&
            user['assignedFPWorker'].isNotEmpty)
          FutureBuilder<String>(
            future: _userService.getFPWorkerName(user['assignedFPWorker']),
            builder: (context, snapshot) {
              return _buildDetailItem(
                  'Assigned FP Worker', snapshot.data ?? 'Loading...');
            },
          ),
      ],
    );
  }

  Widget _buildPhysicianDetails(Map<String, dynamic> user) {
    return _buildSection(
      title: 'Physician Details',
      icon: Icons.medical_services,
      children: [
        _buildDetailItem(
            'Specialization', user['specialization'] ?? 'Not provided'),
        _buildDetailItem(
            'License Number', user['licenseNumber'] ?? 'Not provided'),
        _buildDetailItem('Hospital', user['hospital'] ?? 'Not provided'),
      ],
    );
  }

  Widget _buildFPWorkerDetails(Map<String, dynamic> user) {
    return _buildSection(
      title: 'FP Worker Details',
      icon: Icons.people_alt,
      children: [
        _buildDetailItem('Area', user['area'] ?? 'Not provided'),
        _buildDetailItem(
            'Qualifications', user['qualifications'] ?? 'Not provided'),
      ],
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Colors.purple),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildDetailItem(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: color ?? Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Back to Users'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () {
              // TODO: Implement message/contact functionality
            },
            icon: const Icon(Icons.message),
            label: const Text('Contact'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp is Timestamp) {
      return '${timestamp.toDate().day}/${timestamp.toDate().month}/${timestamp.toDate().year}';
    }
    return 'Unknown';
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
