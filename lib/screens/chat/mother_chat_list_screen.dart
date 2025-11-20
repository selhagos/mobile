// lib/screens/chat/mother_chat_list_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../services/chat_service.dart';
import '../../services/mother_service.dart';
import 'chat_screen.dart';

class MotherChatListScreen extends StatefulWidget {
  const MotherChatListScreen({Key? key}) : super(key: key);

  @override
  State<MotherChatListScreen> createState() => _MotherChatListScreenState();
}

class _MotherChatListScreenState extends State<MotherChatListScreen> {
  final ChatService _chatService = ChatService();
  final MotherService _motherService = MotherService();
  Map<String, dynamic> _assignedProviders = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAssignedProviders();
  }

  Future<void> _loadAssignedProviders() async {
    final authProvider = context.read<AuthProvider>();
    final currentUserId = authProvider.userId;

    if (currentUserId != null) {
      try {
        final physicianDetails = await _motherService.getPhysicianDetails();
        final fpWorkerDetails = await _motherService.getFPWorkerDetails();

        setState(() {
          _assignedProviders = {
            'physicianId': physicianDetails['uid'],
            'physicianName': physicianDetails['name'],
            'physicianSpecialization': physicianDetails['specialization'],
            'fpWorkerId': fpWorkerDetails['uid'],
            'fpWorkerName': fpWorkerDetails['name'],
          };
          _isLoading = false;
        });
      } catch (e) {
        print('❌ Error loading assigned providers: $e');
        setState(() {
          _isLoading = false;
        });
      }
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.read<AuthProvider>();
    final currentUserId = authProvider.userId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat with Healthcare Team'),
        backgroundColor: Colors.pink,
        foregroundColor: Colors.white,
      ),
      body: currentUserId == null
          ? _buildNotAuthenticated()
          : _isLoading
              ? _buildLoading()
              : _buildHealthcareTeamList(currentUserId!),
    );
  }

  Widget _buildNotAuthenticated() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.red),
          SizedBox(height: 16),
          Text('Please log in to access chats'),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading healthcare team...'),
        ],
      ),
    );
  }

  Widget _buildHealthcareTeamList(String currentUserId) {
    final hasPhysician = _assignedProviders['physicianId'] != null &&
        _assignedProviders['physicianId'].toString().isNotEmpty;
    final hasFPWorker = _assignedProviders['fpWorkerId'] != null &&
        _assignedProviders['fpWorkerId'].toString().isNotEmpty;

    if (!hasPhysician && !hasFPWorker) {
      return _buildNoProvidersAssigned();
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (hasPhysician)
          _buildProviderCard(
            name: _assignedProviders['physicianName'] ?? 'Physician',
            role: 'Physician',
            specialization:
                _assignedProviders['physicianSpecialization'] ?? 'Healthcare',
            color: Colors.blue,
            providerId: _assignedProviders['physicianId'].toString(),
            providerName: _assignedProviders['physicianName'].toString(),
            providerType: 'physician',
            currentUserId: currentUserId,
          ),
        if (hasPhysician && hasFPWorker) const SizedBox(height: 16),
        if (hasFPWorker)
          _buildProviderCard(
            name: _assignedProviders['fpWorkerName'] ?? 'FP Worker',
            role: 'Family Planning Worker',
            specialization: 'Family Planning',
            color: Colors.orange,
            providerId: _assignedProviders['fpWorkerId'].toString(),
            providerName: _assignedProviders['fpWorkerName'].toString(),
            providerType: 'fpworker',
            currentUserId: currentUserId,
          ),
      ],
    );
  }

  Widget _buildNoProvidersAssigned() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'No Healthcare Providers Assigned',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'Please contact administrator to get assigned healthcare providers.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProviderCard({
    required String name,
    required String role,
    required String specialization,
    required Color color,
    required String providerId,
    required String providerName,
    required String providerType,
    required String currentUserId,
  }) {
    return Card(
      elevation: 2,
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: color,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(color: Colors.white),
            ),
          ),
          title: Text(
            name,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text('$role • $specialization'),
          trailing: IconButton(
            icon: Icon(Icons.chat, color: color),
            onPressed: () => _startChatWithProvider(
              providerId,
              providerName,
              providerType,
              currentUserId,
            ),
          ),
          onTap: () => _startChatWithProvider(
            providerId,
            providerName,
            providerType,
            currentUserId,
          ),
        ),
      ),
    );
  }

  void _startChatWithProvider(
    String providerId,
    String providerName,
    String providerType,
    String currentUserId,
  ) async {
    try {
      // Ensure chat exists before navigating
      await _chatService.getOrCreateChat(
        motherId: currentUserId,
        staffId: providerId,
        staffName: providerName,
        staffType: providerType,
      );

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(
            currentUserId: currentUserId,
            otherUserId: providerId,
            otherUserName: providerName,
            currentUserRole: 'mother',
            otherUserRole: providerType,
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to start chat: $e')),
      );
    }
  }
}
