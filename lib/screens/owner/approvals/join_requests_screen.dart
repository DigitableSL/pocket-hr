import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';
import 'package:cn_pocket_hr/screens/owner/subscription/subscription_screen.dart';

class _JoinRequestItem {
  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String designation;
  final String department;
  final DateTime requestedAt;
  String status; // 'pending', 'active', 'rejected'

  _JoinRequestItem({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.designation,
    required this.department,
    required this.requestedAt,
    this.status = 'pending',
  });
}

class JoinRequestsScreen extends StatefulWidget {
  static const String routeName = '/join-requests';

  const JoinRequestsScreen({Key? key}) : super(key: key);

  @override
  State<JoinRequestsScreen> createState() => _JoinRequestsScreenState();
}

class _JoinRequestsScreenState extends State<JoinRequestsScreen> {
  // Mock data of employees who scanned the Company QR
  final List<_JoinRequestItem> _requests = [
    _JoinRequestItem(
      id: 'req_001',
      fullName: 'Kasun Perera',
      email: 'kasun.p@gmail.com',
      phone: '+94 77 345 6789',
      designation: 'Senior Logistics Coordinator',
      department: 'Operations',
      requestedAt: DateTime.now().subtract(const Duration(minutes: 35)),
    ),
    _JoinRequestItem(
      id: 'req_002',
      fullName: 'Dilani Fernando',
      email: 'dilani.f@yahoo.com',
      phone: '+94 71 890 1234',
      designation: 'HR Executive',
      department: 'Human Resources',
      requestedAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    _JoinRequestItem(
      id: 'req_003',
      fullName: 'Sahan Gunawardena',
      email: 'sahan.g@gmail.com',
      phone: '+94 76 567 8901',
      designation: 'Fleet Dispatcher',
      department: 'Transport',
      requestedAt: DateTime.now().subtract(const Duration(hours: 5)),
    ),
  ];

  int _occupiedSeats = 18;
  final int _maxSeats = 25; // Basic Plan

  void _acceptEmployee(_JoinRequestItem item) {
    if (_occupiedSeats >= _maxSeats) {
      _showUpgradeSeatDialog();
      return;
    }

    setState(() {
      item.status = 'active';
      _occupiedSeats++;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Approved ${item.fullName}! Membership status is now ACTIVE.',
        ),
        backgroundColor: const Color(0xFF16A34A),
      ),
    );
  }

  void _rejectEmployee(_JoinRequestItem item) {
    setState(() {
      item.status = 'rejected';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Rejected join request from ${item.fullName}.',
        ),
        backgroundColor: const Color(0xFFDC2626),
      ),
    );
  }

  void _showUpgradeSeatDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B)),
            SizedBox(width: 8),
            Text('Seat Limit Reached'),
          ],
        ),
        content: Text(
          'Your current plan allows up to $_maxSeats active employees. All $_occupiedSeats seats are currently occupied. Please upgrade your subscription to accept additional employees.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E88E5),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushNamed(context, SubscriptionScreen.routeName);
            },
            child: const Text('Upgrade Plan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tenant = context.watch<TenantThemeProvider>();
    final brandColor = tenant.primaryColor;

    final pendingList = _requests.where((r) => r.status == 'pending').toList();
    final processedList =
        _requests.where((r) => r.status != 'pending').toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Join Requests (QR Onboarding)',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Seat Occupancy Tracker
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.airline_seat_recline_normal_rounded,
                        color: brandColor, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Subscription Seats: $_occupiedSeats / $_maxSeats Used',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_maxSeats - _occupiedSeats} available spots remaining in your plan',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Pending Requests Section
              Row(
                children: [
                  const Text(
                    'PENDING APPROVALS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF64748B),
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${pendingList.length}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (pendingList.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Center(
                    child: Column(
                      children: [
                        Icon(Icons.check_circle_outline_rounded,
                            size: 40, color: Color(0xFF10B981)),
                        SizedBox(height: 10),
                        Text(
                          'No pending employee join requests',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...pendingList.map((item) => _buildRequestCard(item, brandColor)),

              if (processedList.isNotEmpty) ...[
                const SizedBox(height: 28),
                const Text(
                  'RECENTLY RESOLVED',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF64748B),
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 12),
                ...processedList.map((item) => _buildResolvedCard(item)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRequestCard(_JoinRequestItem item, Color brandColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: brandColor.withOpacity(0.12),
                child: Text(
                  item.fullName.substring(0, 1),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: brandColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.fullName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.designation} • ${item.department}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'PENDING',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFF59E0B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 12),

          // Contact details
          Row(
            children: [
              const Icon(Icons.mail_outline_rounded,
                  size: 15, color: Color(0xFF94A3B8)),
              const SizedBox(width: 6),
              Text(item.email,
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF475569))),
              const Spacer(),
              const Icon(Icons.phone_outlined,
                  size: 15, color: Color(0xFF94A3B8)),
              const SizedBox(width: 6),
              Text(item.phone,
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF475569))),
            ],
          ),
          const SizedBox(height: 16),

          // Action Buttons: Reject vs Accept
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _rejectEmployee(item),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    side: const BorderSide(color: Color(0xFFFCA5A5)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Reject',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _acceptEmployee(item),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Accept & Activate',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResolvedCard(_JoinRequestItem item) {
    final isAccepted = item.status == 'active';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Icon(
            isAccepted
                ? Icons.check_circle_rounded
                : Icons.cancel_outlined,
            color: isAccepted
                ? const Color(0xFF16A34A)
                : const Color(0xFFDC2626),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              item.fullName,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF334155),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isAccepted
                  ? const Color(0xFF16A34A).withOpacity(0.1)
                  : const Color(0xFFDC2626).withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              isAccepted ? 'ACTIVE' : 'REJECTED',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: isAccepted
                    ? const Color(0xFF16A34A)
                    : const Color(0xFFDC2626),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
