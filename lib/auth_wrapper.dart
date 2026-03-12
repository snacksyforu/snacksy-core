import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'landing_page.dart'; // Logged out View
import 'customer_dashboard.dart'; // Customer View
import 'firebase_service.dart';

class AuthWrapper extends StatelessWidget {
  final FirebaseService _firebaseService = FirebaseService();

  AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _firebaseService.authStateChanges,
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final user = authSnapshot.data;

        if (user == null) {
          // Logged out -> Show default Landing Page
          return const LandingPage();
        } else {
          // Logged in -> Fetch User Document to determine routing based on role
          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _firebaseService.getUserDataStream(user.uid),
            builder: (context, userSnapshot) {
              if (userSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(body: Center(child: CircularProgressIndicator()));
              }

              final userData = userSnapshot.data?.data();
              final role = userData?['role'] ?? 'customer';
              // final isApproved = userData?['isApproved'] ?? false; // To be used later for blocking unapproved partners

              // Role-based Router
              if (role == 'restaurant') {
                return const RestaurantDashboard();
              } else if (role == 'delivery') {
                return const DeliveryDashboard();
              } else if (role == 'admin') {
                return const AdminPanel();
              } else {
                // Default: Customer
                return const CustomerDashboard();
              }
            },
          );
        }
      },
    );
  }
}

// ---------------------------------------------------------------------------
// PLACEHOLDER DASHBOARDS (Will be implemented fully in subsequent steps)
// ---------------------------------------------------------------------------

class RestaurantDashboard extends StatelessWidget {
  const RestaurantDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Restaurant Manager', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFFFF8C00),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () => FirebaseService().signOut(),
          )
        ],
      ),
      body: const Center(
        child: Text('Restaurant Orders Dashboard Coming Soon...', style: TextStyle(fontSize: 24, color: Colors.black)),
      ),
    );
  }
}

class DeliveryDashboard extends StatelessWidget {
  const DeliveryDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Delivery Partner Map', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1E88E5), // Blue for delivery
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () => FirebaseService().signOut(),
          )
        ],
      ),
      body: const Center(
        child: Text('Live Map Tracking Coming Soon...', style: TextStyle(fontSize: 24, color: Colors.black)),
      ),
    );
  }
}

class AdminPanel extends StatefulWidget {
  const AdminPanel({super.key});

  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  final FirebaseService _firebaseService = FirebaseService();
  int _selectedIndex = 0; // 0 = Pending Partners, 1 = Live Orders, etc.

  // The sidebar nav items
  final List<String> _tabs = [
    'Pending Approvals',
    'Live Orders',
    'All Customers',
    'All Restaurants',
    'Delivery Agents',
    'Delivery History',
    'Revenue',
    'Complaints'
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212), // Executive Dark Theme
      appBar: AppBar(
        title: const Text('Snacksy Admin Dashboard', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        backgroundColor: Colors.black,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () => _firebaseService.signOut(),
          )
        ],
      ),
      body: Row(
        children: [
          // Sidebar
          Container(
            width: 250,
            color: const Color(0xFF1E1E1E),
            child: ListView.builder(
              itemCount: _tabs.length,
              itemBuilder: (context, index) {
                final isSelected = _selectedIndex == index;
                return ListTile(
                  title: Text(
                    _tabs[index],
                    style: TextStyle(
                      color: isSelected ? const Color(0xFFFF8C00) : Colors.grey,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  selected: isSelected,
                  selectedTileColor: Colors.black26,
                  onTap: () {
                    setState(() {
                      _selectedIndex = index;
                    });
                  },
                );
              },
            ),
          ),
          
          // Main Body Content
          Expanded(
            child: _buildCurrentTabContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentTabContent() {
    switch (_selectedIndex) {
      case 0:
        return _buildPendingApprovalsTab();
      case 1:
        return _buildLiveOrdersTab();
      case 2:
        return _buildRoleBasedListTab('customer', 'All Customers');
      case 3:
        return _buildRoleBasedListTab('restaurant', 'Approved Restaurants');
      case 4:
        return _buildRoleBasedListTab('delivery', 'Approved Delivery Agents');
      case 5:
        return _buildLiveOrdersTab(); // Reusing the same for now, can be filtered later.
      case 6:
        return _buildRevenueTab();
      case 7:
        return _buildComplaintsTab();
      default:
        return Center(
          child: Text(
            '\${_tabs[_selectedIndex]} Dashboard Coming Soon...',
            style: const TextStyle(fontSize: 24, color: Colors.grey),
          ),
        );
    }
  }

  // --- TAB 0: Pending Approvals (Moved from the old AdminPanel) ---
  Widget _buildPendingApprovalsTab() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firebaseService.getPendingApplications(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00)));
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error loading applications.', style: TextStyle(color: Colors.red.shade300)));
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return const Center(
            child: Text(
              'No pending partner applications.',
              style: TextStyle(color: Colors.grey, fontSize: 18),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(24),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data();
            final uid = doc.id; // Unique Document ID

            final String roleRequested = data['role_requested'] ?? 'Unknown';
            final String applicantName = data['display_name'] ?? 'Unknown User';
            final appData = data['partner_application_data'] as Map<String, dynamic>? ?? {};

            return Card(
              color: const Color(0xFF1A1A1A),
              margin: const EdgeInsets.only(bottom: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFF333333)), // Subtle border
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '\$applicantName - Requesting: \${roleRequested.toUpperCase()}',
                          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        Row(
                          children: [
                            Text(
                              'UID: \$uid', 
                              style: const TextStyle(color: Colors.grey, fontSize: 12),
                            ),
                            const SizedBox(width: 12),
                            const Chip(
                              label: Text('PENDING', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                              backgroundColor: Colors.orange,
                            ),
                          ],
                        )
                      ],
                    ),
                    const Divider(color: Colors.grey, height: 24),
                    
                    // Display dynamic application data
                    ...appData.entries.map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: RichText(
                          text: TextSpan(
                            text: '\${entry.key.toUpperCase()}: ',
                            style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                            children: [
                              TextSpan(
                                text: '\${entry.value}',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.normal),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),

                    const SizedBox(height: 16),
                    
                    // Action Buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () async {
                            await _firebaseService.rejectPartner(uid);
                          },
                          child: const Text('Reject', style: TextStyle(color: Colors.red)),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton.icon(
                          onPressed: () async {
                            await _firebaseService.approvePartner(uid, roleRequested);
                          },
                          icon: const Icon(Icons.check, color: Colors.white),
                          label: const Text('Approve', style: TextStyle(color: Colors.white)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF8C00), // Orange
                          ),
                        ),
                      ],
                    )
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // --- TAB 1: Live Orders ---
  Widget _buildLiveOrdersTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.all(24.0),
          child: Text(
            'Live Orders & History',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _firebaseService.getAllOrders(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00)));
              }

              final docs = snapshot.data?.docs ?? [];

              if (docs.isEmpty) {
                return const Center(child: Text('No orders found.', style: TextStyle(color: Colors.grey)));
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data();
                  final orderId = data['order_id'] ?? 'Unknown Order ID';
                  final customerId = data['customerId'] ?? 'Unknown Customer ID';
                  final restaurantId = data['restaurantId'] ?? 'Unknown Restaurant ID';
                  final status = data['status'] ?? 'unknown';
                  final total = data['total_payment'] ?? 0.0;
                  final restaurantName = data['restaurant_name'] ?? 'Unknown Restaurant';

                  return Card(
                    color: const Color(0xFF1E1E1E),
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Order: \$orderId', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                              Chip(
                                label: Text(status.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                backgroundColor: status == 'completed' ? Colors.green : (status == 'placed' ? Colors.orange : Colors.blue),
                              ),
                            ],
                          ),
                          const Divider(color: Colors.grey),
                          Text('From: \$restaurantName (Rest. UID: \$restaurantId)', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                          Text('To Customer UID: \$customerId', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                          const SizedBox(height: 8),
                          Text('Total: ₹\$total', style: const TextStyle(color: Color(0xFFFF8C00), fontWeight: FontWeight.bold, fontSize: 18)),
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
    );
  }

  // --- GENERIC TAB: Role Based List (Customers, Restaurants, Delivery) ---
  Widget _buildRoleBasedListTab(String role, String headerText) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            headerText,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _firebaseService.getUsersByRole(role),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00)));
              }

              final docs = snapshot.data?.docs ?? [];

              if (docs.isEmpty) {
                return Center(child: Text('No \$role records found.', style: const TextStyle(color: Colors.grey)));
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data();
                  final uid = doc.id;
                  final name = data['display_name'] ?? 'Unknown';
                  final email = data['user_gmail'] ?? 'No Email';
                  final bool isBlocked = data['isBlocked'] ?? false;
                  final String dateJoined = (data['created_at'] as Timestamp?)?.toDate().toString().split(' ')[0] ?? 'N/A';

                  return Card(
                    color: const Color(0xFF1E1E1E),
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: isBlocked ? Colors.red : const Color(0xFFFF8C00),
                        child: Icon(role == 'customer' ? Icons.person : (role == 'restaurant' ? Icons.store : Icons.delivery_dining), color: Colors.white),
                      ),
                      title: Text('\$name - UID: \$uid', style: TextStyle(color: isBlocked ? Colors.red : Colors.white, fontWeight: FontWeight.bold)),
                      subtitle: Text('Email: \$email | Joined: \$dateJoined', style: const TextStyle(color: Colors.grey)),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isBlocked ? Colors.green : Colors.red,
                        ),
                        onPressed: () => _firebaseService.blockUser(uid, !isBlocked),
                        child: Text(isBlocked ? 'Unblock' : 'Block', style: const TextStyle(color: Colors.white)),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // --- TAB 6: Revenue ---
  Widget _buildRevenueTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.all(24.0),
          child: Text(
            'Revenue & Metrics',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _firebaseService.getAllOrders(), // In production, filter by 'completed' and date range
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00)));
              }

              final docs = snapshot.data?.docs ?? [];
              double totalOrderValue = 0;
              
              for (var doc in docs) {
                final data = doc.data();
                if (data['status'] == 'completed') {
                   totalOrderValue += (data['total_payment'] ?? 0.0);
                }
              }

              // Assuming a 15% commission rate
              final double adminRevenue = totalOrderValue * 0.15;

              return Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildMetricCard('Total Processed Value', '₹\$totalOrderValue', Colors.blue),
                    const SizedBox(width: 32),
                    _buildMetricCard('Total Admin Revenue', '₹\${adminRevenue.toStringAsFixed(2)}', Colors.green),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard(String title, String value, Color color) {
    return Container(
      width: 300,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.5), width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 18)),
          const SizedBox(height: 16),
          Text(value, style: TextStyle(color: color, fontSize: 36, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  // --- TAB 7: Complaints Placeholder ---
  Widget _buildComplaintsTab() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.report_problem, size: 60, color: Colors.redAccent),
          SizedBox(height: 16),
          Text(
            'Support & Complaints',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          SizedBox(height: 8),
          Text(
            'User reports and tickets will be managed here.',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

