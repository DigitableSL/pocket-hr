import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';

class _EmployeeModel {
  final String id;
  String name;
  String email;
  String phone;
  String designation;
  String department;
  bool isActive;

  _EmployeeModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.designation,
    required this.department,
    this.isActive = true,
  });
}

class EmployeeManagementScreen extends StatefulWidget {
  static const String routeName = '/employee-management';

  const EmployeeManagementScreen({Key? key}) : super(key: key);

  @override
  State<EmployeeManagementScreen> createState() =>
      _EmployeeManagementScreenState();
}

class _EmployeeManagementScreenState extends State<EmployeeManagementScreen> {
  final List<_EmployeeModel> _employees = [
    _EmployeeModel(
      id: 'EMP001',
      name: 'Nimal Jayawardena',
      email: 'nimal.j@acme.com',
      phone: '+94 77 111 2233',
      designation: 'Operations Lead',
      department: 'Logistics',
    ),
    _EmployeeModel(
      id: 'EMP002',
      name: 'Chathuri Senanayake',
      email: 'chathuri.s@acme.com',
      phone: '+94 71 222 3344',
      designation: 'Senior Accountant',
      department: 'Finance',
    ),
    _EmployeeModel(
      id: 'EMP003',
      name: 'Ruwani Wijesinghe',
      email: 'ruwani.w@acme.com',
      phone: '+94 76 333 4455',
      designation: 'HR Coordinator',
      department: 'Human Resources',
    ),
    _EmployeeModel(
      id: 'EMP004',
      name: 'Mahesh Bandara',
      email: 'mahesh.b@acme.com',
      phone: '+94 72 444 5566',
      designation: 'Fleet Supervisor',
      department: 'Transport',
    ),
  ];

  String _searchQuery = '';

  void _showAddEmployeeDialog() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final desigCtrl = TextEditingController();
    final deptCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Add Employee Manually',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'An invitation link will be sent to the employee to link their account.',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: desigCtrl,
                decoration: const InputDecoration(
                  labelText: 'Designation',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: deptCtrl,
                decoration: const InputDecoration(
                  labelText: 'Department',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  if (nameCtrl.text.isNotEmpty) {
                    setState(() {
                      _employees.add(_EmployeeModel(
                        id: 'EMP${_employees.length + 1}'.padLeft(6, '0'),
                        name: nameCtrl.text.trim(),
                        email: emailCtrl.text.trim(),
                        phone: phoneCtrl.text.trim(),
                        designation: desigCtrl.text.trim(),
                        department: deptCtrl.text.trim(),
                      ));
                    });
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Employee added and invite sent!'),
                        backgroundColor: Color(0xFF16A34A),
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E88E5),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Add & Send Invite'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEmployeeActions(_EmployeeModel emp) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(emp.name),
              subtitle: Text('${emp.designation} • ${emp.department}'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.badge_outlined, color: Color(0xFF1E88E5)),
              title: const Text('Change Designation / Department'),
              onTap: () {
                Navigator.pop(ctx);
                _showEditDesignationDialog(emp);
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.calendar_today_outlined, color: Color(0xFF10B981)),
              title: const Text('View Leave History'),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Viewing leave history for ${emp.name}')),
                );
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.access_time_rounded, color: Color(0xFF0284C7)),
              title: const Text('View Attendance Records'),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Viewing attendance for ${emp.name}')),
                );
              },
            ),
            ListTile(
              leading: Icon(
                emp.isActive ? Icons.block_rounded : Icons.check_circle_outline,
                color: emp.isActive ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
              ),
              title: Text(
                emp.isActive ? 'Deactivate Employee' : 'Activate Employee',
                style: TextStyle(
                  color:
                      emp.isActive ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
                ),
              ),
              onTap: () {
                setState(() => emp.isActive = !emp.isActive);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '${emp.name} is now ${emp.isActive ? 'Active' : 'Deactivated'}',
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showEditDesignationDialog(_EmployeeModel emp) {
    final desigCtrl = TextEditingController(text: emp.designation);
    final deptCtrl = TextEditingController(text: emp.department);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit Role: ${emp.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: desigCtrl,
              decoration: const InputDecoration(labelText: 'Designation'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: deptCtrl,
              decoration: const InputDecoration(labelText: 'Department'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                emp.designation = desigCtrl.text.trim();
                emp.department = deptCtrl.text.trim();
              });
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Role updated successfully!')),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tenant = context.watch<TenantThemeProvider>();
    final brandColor = tenant.primaryColor;

    final filtered = _employees.where((e) {
      final q = _searchQuery.toLowerCase();
      return e.name.toLowerCase().contains(q) ||
          e.designation.toLowerCase().contains(q) ||
          e.department.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Employee Directory',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddEmployeeDialog,
        backgroundColor: brandColor,
        icon: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white),
        label: const Text(
          'Add Employee',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: 'Search by name, designation, or department...',
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: Color(0xFF94A3B8)),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
              ),
            ),

            // Employee List
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final emp = filtered[index];
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      leading: CircleAvatar(
                        radius: 22,
                        backgroundColor: emp.isActive
                            ? brandColor.withOpacity(0.12)
                            : const Color(0xFFE2E8F0),
                        child: Text(
                          emp.name.substring(0, 1),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: emp.isActive
                                ? brandColor
                                : const Color(0xFF94A3B8),
                          ),
                        ),
                      ),
                      title: Text(
                        emp.name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: emp.isActive
                              ? const Color(0xFF0F172A)
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                      subtitle: Text(
                        '${emp.designation} • ${emp.department}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.more_vert_rounded,
                            color: Color(0xFF94A3B8)),
                        onPressed: () => _showEmployeeActions(emp),
                      ),
                    ),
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
