import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:html' as html;
import 'firebase_service.dart';
import 'main.dart'; // To access themeNotifier


class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  late VideoPlayerController _controller;
  int _selectedIndex = 0;
  final FirebaseService _firebaseService = FirebaseService();

  // Dynamic pages based on index
  Widget _getPage(int index, User? user) {
    switch (index) {
      case 0:
        return const _HomeContent();
      case 1:
        return const _PlaceholderContent(title: 'Snacksy AI Coming Soon', icon: Icons.auto_awesome_rounded);
      case 2:
        return const _PlaceholderContent(title: 'Restaurants Coming Soon', icon: Icons.storefront_rounded);
      case 3:
        return const _PlaceholderContent(title: 'Food Items Coming Soon', icon: Icons.fastfood_rounded);
      case 4:
        return const _PlaceholderContent(title: 'Snacksy Rides Coming Soon', icon: Icons.electric_rickshaw_rounded);
      case 5:
        return _MySectionContent(user: user, firebaseService: _firebaseService);
      case 6:
        return _PartnerRegistrationContent(user: user, firebaseService: _firebaseService);
      case 7:
        return const _SettingsContent();
      default:
        return const _HomeContent();
    }
  }

  @override
  void initState() {
    super.initState();
    // Initialize the video controller with the local asset
    _controller = VideoPlayerController.asset('assets/background.mp4')
      ..initialize().then((_) {
        // Ensure the first frame is shown after the video is initialized
        setState(() {});
        _controller.setVolume(0.0); // Mute the background video to allow autoplay on web
        _controller.setLooping(true);
        _controller.play();
      });
  }

  @override
  void dispose() {
    super.dispose();
    _controller.dispose();
  }

  void _onNavTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _firebaseService.authStateChanges,
      builder: (context, snapshot) {
        final user = snapshot.data;

        return Scaffold(
          body: Stack(
            children: [
              // 1. Background Video
              SizedBox.expand(
                child: _controller.value.isInitialized
                    ? FittedBox(
                        fit: BoxFit.cover,
                        child: SizedBox(
                          width: _controller.value.size.width,
                          height: _controller.value.size.height,
                          child: VideoPlayer(_controller),
                        ),
                      )
                    : Container(color: Colors.black),
              ),

              // 2. Gradient Overlay
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFFFF8C00).withOpacity(0.3),
                      const Color(0xFFFF4B2B).withOpacity(0.3),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),

              // 3. Main Content
              SafeArea(
                child: Column(
                  children: [
                    // Top Header (Dynamic)
                    _TopHeader(
                      user: user,
                      firebaseService: _firebaseService,
                      onProfileTap: () => _onNavTapped(5), // Navigate to My Section
                    ),

                    // Dynamic Body
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: _getPage(_selectedIndex, user),
                      ),
                    ),

                    // Bottom Navigation Bar
                    _BottomNav(
                      selectedIndex: _selectedIndex,
                      onTap: _onNavTapped,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }
    );
  }
}


// ---------------------------------------------------------------------------
// PAGE CONTENTS
// ---------------------------------------------------------------------------

class _HomeContent extends StatelessWidget {
  const _HomeContent();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      key: ValueKey('home_content'),
      children: [
        _HeroHeading(),
        SizedBox(height: 32),
        _SearchBar(),
        SizedBox(height: 32),
        _ActionButtons(),
      ],
    );
  }
}

class _PlaceholderContent extends StatelessWidget {
  final String title;
  final IconData icon;

  const _PlaceholderContent({required this.title, required this.icon, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      key: ValueKey(title),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 80, color: Colors.white),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(color: Colors.black45, blurRadius: 10)],
            ),
          ),
        ],
      ),
    );
  }
}

class _MySectionContent extends StatelessWidget {
  final User? user;
  final FirebaseService firebaseService;

  const _MySectionContent({required this.user, required this.firebaseService, super.key});

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return Center(
        key: const ValueKey('my_section_logged_out'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.person_off, size: 80, color: Colors.white),
            const SizedBox(height: 16),
            const Text(
              'Please Login',
              style: TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
                shadows: [Shadow(color: Colors.black45, blurRadius: 10)],
              ),
            ),
            const SizedBox(height: 16),
            const Text('Login to view your Order History and manage your account.', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => firebaseService.signInWithGoogle(),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF8C00)),
              child: const Text('Login with Google', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }

    return Center(
      key: const ValueKey('my_section_logged_in'),
      child: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
        future: firebaseService.getUserData(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const CircularProgressIndicator(color: Colors.white);
          }

          final data = snapshot.data?.data();
          final orderHistory = (data?['order_history'] as List<dynamic>?) ?? [];

          return Container(
            width: 500,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface.withOpacity(0.9),
              borderRadius: BorderRadius.circular(20),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 40, // Reduced slightly to save vertical space
                    backgroundImage: user!.photoURL != null ? NetworkImage(user!.photoURL!) : null,
                    backgroundColor: const Color(0xFFFF8C00),
                    child: user!.photoURL == null ? const Icon(Icons.person, size: 40, color: Colors.white) : null,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user!.displayName ?? 'Snacksy User',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                  ),
                  Text(
                    user!.email ?? '',
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const Divider(height: 32),
                  Text(
                    "Order History (" + orderHistory.length.toString() + ")",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                  ),
                  const SizedBox(height: 12),
                  
                  if (orderHistory.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24.0),
                      child: Text('No orders yet. Start snacking!', style: TextStyle(color: Colors.grey)),
                    )
                  else
                    SizedBox(
                      height: 150, // Reduced height for the list view
                      child: ListView.builder(
                        itemCount: orderHistory.length,
                        itemBuilder: (context, i) {
                          final order = orderHistory[i];
                          return ListTile(
                            leading: const Icon(Icons.fastfood, color: Color(0xFFFF8C00)),
                            title: Text(order['restaurant_name'] ?? 'Unknown', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                            subtitle: Text(order['items'].join(', ')),
                            trailing: Text("₹" + order['total_payment'].toString()),
                          );
                        },
                      ),
                    ),
  
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () async {
                      await firebaseService.simulateOrder();
                      // Forces a rebuild to fetch updated data
                      html.window.location.reload(); 
                    },
                    icon: const Icon(Icons.add_shopping_cart, color: Colors.white),
                    label: const Text('Simulate Order', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF4B2B),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {
                      firebaseService.signOut();
                      html.window.location.reload();
                    },
                    child: const Text('Sign Out', style: TextStyle(color: Colors.red)),
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SettingsContent extends StatelessWidget {
  const _SettingsContent({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const ValueKey('settings'),
      child: Container(
        width: 400,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface.withOpacity(0.9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Settings', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
            const SizedBox(height: 32),
            ValueListenableBuilder<ThemeMode>(
              valueListenable: themeNotifier,
              builder: (context, currentMode, _) {
                bool isDark = currentMode == ThemeMode.dark;
                return SwitchListTile(
                  title: Text('Dark Mode', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                  value: isDark,
                  onChanged: (val) {
                    themeNotifier.value = val ? ThemeMode.dark : ThemeMode.light;
                  },
                  activeColor: const Color(0xFFFF8C00),
                  secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode, color: Theme.of(context).colorScheme.onSurface),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PartnerRegistrationContent extends StatefulWidget {
  final User? user;
  final FirebaseService firebaseService;
  
  const _PartnerRegistrationContent({super.key, this.user, required this.firebaseService});

  @override
  State<_PartnerRegistrationContent> createState() => _PartnerRegistrationContentState();
}

class _PartnerRegistrationContentState extends State<_PartnerRegistrationContent> {
  // Common Controllers
  final TextEditingController _phoneController = TextEditingController();
  
  // Restaurant Specific
  final TextEditingController _restaurantNameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _timingsController = TextEditingController();

  // Delivery Specific
  final TextEditingController _vehicleController = TextEditingController();
  final TextEditingController _idProofController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    _restaurantNameController.dispose();
    _addressController.dispose();
    _timingsController.dispose();
    _vehicleController.dispose();
    _idProofController.dispose();
    super.dispose();
  }

  void _enforceLoginBeforeApplying() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Login Required'),
        content: const Text('You must sign in with Gmail before applying to be a partner.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await widget.firebaseService.signInWithGoogle();
              html.window.location.reload(); // Reload after login
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF8C00)),
            child: const Text('Sign In', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showRestaurantForm() {
    if (widget.user == null) {
      _enforceLoginBeforeApplying();
      return;
    }
    
    // Reset controllers
    _restaurantNameController.clear();
    _phoneController.clear();
    _addressController.clear();
    _timingsController.clear();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restaurant Application', style: TextStyle(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _restaurantNameController, decoration: const InputDecoration(labelText: 'Restaurant Name')),
              TextField(controller: _phoneController, decoration: const InputDecoration(labelText: 'Contact Number')),
              TextField(controller: _addressController, decoration: const InputDecoration(labelText: 'Full Address')),
              TextField(controller: _timingsController, decoration: const InputDecoration(labelText: 'Operating Timings (e.g., 9AM - 10PM)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (_restaurantNameController.text.isEmpty || _phoneController.text.isEmpty) return;
              
              await widget.firebaseService.submitPartnerApplication('restaurant', {
                'restaurant_name': _restaurantNameController.text,
                'phone': _phoneController.text,
                'address': _addressController.text,
                'timings': _timingsController.text,
              });
              
              Navigator.pop(context);
              _showSuccessDialog();
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF8C00)),
            child: const Text('Submit Application', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  void _showDeliveryForm() {
    if (widget.user == null) {
      _enforceLoginBeforeApplying();
      return;
    }

    _phoneController.clear();
    _vehicleController.clear();
    _idProofController.clear();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delivery Partner Application', style: TextStyle(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _phoneController, decoration: const InputDecoration(labelText: 'Contact Number')),
              TextField(controller: _vehicleController, decoration: const InputDecoration(labelText: 'Vehicle Type (Bike, Scooter, etc.)')),
              TextField(controller: _idProofController, decoration: const InputDecoration(labelText: 'ID Proof Number (Aadhar / Driving License)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (_phoneController.text.isEmpty || _idProofController.text.isEmpty) return;

              await widget.firebaseService.submitPartnerApplication('delivery', {
                'phone': _phoneController.text,
                'vehicle': _vehicleController.text,
                'id_proof': _idProofController.text,
              });

              Navigator.pop(context);
              _showSuccessDialog();
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF8C00)),
            child: const Text('Submit Application', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Application Submitted!'),
        content: const Text('Thank you! Our Admin team will review your application and upgrade your account within 24 hours.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK', style: TextStyle(color: Color(0xFFFF8C00))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const ValueKey('partner_registration'),
      child: Container(
        width: 500,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface.withOpacity(0.95),
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.handshake_rounded, size: 60, color: Color(0xFFFF8C00)),
              const SizedBox(height: 16),
              Text(
                'Partner with Snacksy',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
              ),
              const SizedBox(height: 8),
              const Text(
                'Grow your business or earn on your own schedule.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const Divider(height: 48),
              
              // Restaurant Option
              ListTile(
                leading: const Icon(Icons.storefront_rounded, size: 40, color: Color(0xFFFF4B2B)),
                title: Text('Register as a Restaurant', style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
                subtitle: const Text('Reach more customers in Rajouri.'),
                trailing: ElevatedButton(
                  onPressed: _showRestaurantForm,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF8C00)),
                  child: const Text('Apply', style: TextStyle(color: Colors.white)),
                ),
              ),
              const SizedBox(height: 16),
              
              // Delivery Option
              ListTile(
                leading: const Icon(Icons.delivery_dining_rounded, size: 40, color: Color(0xFFFF4B2B)),
                title: Text('Register as Delivery Partner', style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
                subtitle: const Text('Earn money delivering food.'),
                trailing: ElevatedButton(
                  onPressed: _showDeliveryForm,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF8C00)),
                  child: const Text('Apply', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


// ---------------------------------------------------------------------------
// WIDGET COMPONENTS
// ---------------------------------------------------------------------------

class _TopHeader extends StatelessWidget {
  final User? user;
  final FirebaseService firebaseService;
  final VoidCallback? onProfileTap;

  const _TopHeader({this.user, required this.firebaseService, this.onProfileTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left: Logo text (Reloads page on click)
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () {
                html.window.location.reload();
              },
              child: const Text(
                'SNACKSY',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2.0,
                ),
              ),
            ),
          ),

          // Right: Navigation Links & Profile
          Row(
            children: [
              _HoverLink(text: 'Home', onTap: () {}),
              const SizedBox(width: 32),
              _HoverLink(text: 'Discover', onTap: () {}),
              const SizedBox(width: 32),
              _HoverLink(text: 'About', onTap: () {}),
              const SizedBox(width: 48),

              // Dynamic Header Profile / Login Button
              if (user != null)
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: onProfileTap,
                    child: Row(
                      children: [
                        Text(
                          user?.displayName?.split(' ').first ?? 'User',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 16),
                        CircleAvatar(
                          radius: 20,
                          backgroundImage: user!.photoURL != null ? NetworkImage(user!.photoURL!) : null,
                          backgroundColor: const Color(0xFFFF8C00),
                          child: user!.photoURL == null ? const Icon(Icons.person, color: Colors.white) : null,
                        ),
                      ],
                    ),
                  ),
                )
              else
                 _HoverButton(
                  onTap: () => firebaseService.signInWithGoogle(),
                  isGradient: true,
                  text: 'Login',
                ),
            ],
          )
        ],
      ),
    );
  }
}

class _HoverLink extends StatefulWidget {
  final String text;
  final VoidCallback onTap;

  const _HoverLink({required this.text, required this.onTap});

  @override
  State<_HoverLink> createState() => _HoverLinkState();
}

class _HoverLinkState extends State<_HoverLink> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          style: TextStyle(
            color: _isHovered ? const Color(0xFFFF8C00) : Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          child: Text(widget.text),
        ),
      ),
    );
  }
}

class _HeroHeading extends StatelessWidget {
  const _HeroHeading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.0),
      child: Text(
        'Great Food,\nDelivered to Rajouri.',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white,
          fontSize: 64, // Elegant, large heading
          fontWeight: FontWeight.bold,
          height: 1.1,
          shadows: [
            Shadow(
              color: Colors.black26,
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchBar extends StatefulWidget {
  const _SearchBar();

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  final TextEditingController _controller = TextEditingController();

  void _submitSearch(String query) {
    if (query.trim().isEmpty) return;
    
    // Unfocus keyboard
    FocusScope.of(context).unfocus();

    // Show a snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Searching for "$query" in Rajouri...'),
        backgroundColor: const Color(0xFFFF8C00),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
    _controller.clear();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 600, // Fixed max-width for web/desktop feel
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.9),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(50),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: Colors.grey, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _controller,
              onSubmitted: _submitSearch,
              decoration: const InputDecoration(
                hintText: 'Search for restaurants or snacks in Rajouri district...',
                hintStyle: TextStyle(color: Colors.grey, fontSize: 16),
                border: InputBorder.none,
              ),
              style: const TextStyle(color: Colors.black87, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButtons extends StatelessWidget {
  const _ActionButtons();

  void _showContactDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Contact Us'),
        content: const Text('Reach us at support@snacksy.com\nPhone: +91 9906XXXXXX'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close', style: TextStyle(color: Color(0xFFFF8C00))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Contact Button (Skinny Outline + Hover)
        _HoverButton(
          onTap: () => _showContactDialog(context),
          isGradient: false,
          text: 'Contact Support',
        ),
      ],
    );
  }
}

class _HoverButton extends StatefulWidget {
  final VoidCallback onTap;
  final bool isGradient;
  final String text;

  const _HoverButton({
    required this.onTap,
    required this.isGradient,
    required this.text,
  });

  @override
  State<_HoverButton> createState() => _HoverButtonState();
}

class _HoverButtonState extends State<_HoverButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: widget.isGradient
              ? BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF4B2B), Color(0xFFFF8C00)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: _isHovered
                      ? [
                          BoxShadow(
                            color: const Color(0xFFFF4B2B).withOpacity(0.5),
                            blurRadius: 15,
                            spreadRadius: 2,
                          )
                        ]
                      : [],
                )
              : BoxDecoration(
                  color: _isHovered ? Colors.white.withOpacity(0.1) : Colors.transparent,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
          child: Text(
            widget.text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onTap;

  const _BottomNav({required this.selectedIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0, top: 16.0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _NavIcon(
                icon: Icons.home_rounded,
                label: 'Home',
                isSelected: selectedIndex == 0,
                onTap: () => onTap(0),
              ),
              _NavIcon(
                icon: Icons.auto_awesome_rounded,
                label: 'AI',
                isSelected: selectedIndex == 1,
                onTap: () => onTap(1),
              ),
              _NavIcon(
                icon: Icons.storefront_rounded,
                label: 'Restaurants',
                isSelected: selectedIndex == 2,
                onTap: () => onTap(2),
              ),
              _NavIcon(
                icon: Icons.fastfood_rounded,
                label: 'Food',
                isSelected: selectedIndex == 3,
                onTap: () => onTap(3),
              ),
              _NavIcon(
                icon: Icons.electric_rickshaw_rounded,
                label: 'Rides',
                isSelected: selectedIndex == 4,
                onTap: () => onTap(4),
              ),
              _NavIcon(
                icon: Icons.person_outline_rounded,
                label: 'My Section',
                isSelected: selectedIndex == 5,
                onTap: () => onTap(5),
              ),
              _NavIcon(
                icon: Icons.handshake_rounded,
                label: 'Partner',
                isSelected: selectedIndex == 6,
                onTap: () => onTap(6),
              ),
            ],
          ),
          Positioned(
            right: 20.0,
            child: _NavIcon(
              icon: Icons.settings_outlined,
              label: 'Settings',
              isSelected: selectedIndex == 7,
              onTap: () => onTap(7),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavIcon({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white.withOpacity(0.2) : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: isSelected ? const Color(0xFFFF8C00) : Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(height: 4),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  color: isSelected ? const Color(0xFFFF8C00) : Colors.white70,
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
