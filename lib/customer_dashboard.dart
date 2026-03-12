import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:video_player/video_player.dart';
import 'dart:html' as html;
import 'firebase_service.dart';
import 'main.dart';

class CustomerDashboard extends StatefulWidget {
  const CustomerDashboard({super.key});

  @override
  State<CustomerDashboard> createState() => _CustomerDashboardState();
}

class _CustomerDashboardState extends State<CustomerDashboard> {
  int _selectedIndex = 0;
  final PageController _pageController = PageController();
  final FirebaseService _firebaseService = FirebaseService();
  User? _user;

  // New Global States
  final TextEditingController _searchController = TextEditingController();
  final SpeechToText _speechToText = SpeechToText();
  bool _speechEnabled = false;
  List<Map<String, dynamic>> _cartItems = [];

  @override
  void initState() {
    super.initState();
    _user = FirebaseAuth.instance.currentUser;
    _initSpeech();
  }

  void _initSpeech() async {
    _speechEnabled = await _speechToText.initialize();
    setState(() {});
  }

  void _startListening() async {
    await _speechToText.listen(onResult: _onSpeechResult);
    setState(() {});
  }

  void _stopListening() async {
    await _speechToText.stop();
    setState(() {});
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    setState(() {
      _searchController.text = result.recognizedWords;
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onTabTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    // Instant switch instead of animation to feel like Zomato
    _pageController.jumpToPage(index);
  }

  void _addToCart(Map<String, dynamic> dish) {
    setState(() {
      _cartItems.add(dish);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Item added to your Snacksy cart!'),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Theme colors
    const Color primaryOrange = Color(0xFFFF8C00);
    const Color primaryRed = Color(0xFFFF4B2B);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // 1. Zomato-style Header (Gradient & White Text)
            _buildHeader(primaryOrange, primaryRed),
            
            // 2. Search Bar
            if (_selectedIndex < 3)
              _buildSearchBar(),
            
            // 3. Main Content (PageView for instant tab switching)
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(), // Disable swipe to force using tabs
                children: [
                  const _HomeSection(),
                  const _RestaurantsSection(),
                  _DishesSection(onAddToCart: _addToCart),
                  const _AISection(),
                  _OrdersSection(user: _user, firebaseService: _firebaseService),
                  _ProfileSection(user: _user),
                  _SettingsSection(firebaseService: _firebaseService),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- HEADER WIDGET ---
  Widget _buildHeader(Color primaryOrange, Color primaryRed) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primaryOrange, primaryRed],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.2), offset: const Offset(0, 2), blurRadius: 10)
        ],
      ),
      child: Row(
        children: [
          // Logo Left with onClick reset
          InkWell(
            onTap: () => _onTabTapped(0),
            child: Text(
              'SNACKSY',
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: -1.0,
              ),
            ),
          ),
          const Spacer(),
          // Tabs Right (Horizontally scrollable for mobile)
          Expanded(
            flex: 4,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true, // Align items to the right naturally when enough space
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _buildTabItem(Icons.home_rounded, 'Home', 0),
                  const SizedBox(width: 8),
                  _buildTabItem(Icons.storefront_rounded, 'Restaurants', 1),
                  const SizedBox(width: 8),
                  _buildTabItem(Icons.fastfood_rounded, 'Dishes', 2),
                  const SizedBox(width: 8),
                  _buildTabItem(Icons.auto_awesome_rounded, 'AI Assistant', 3),
                  const SizedBox(width: 8),
                  _buildTabItem(Icons.receipt_long_rounded, 'My Orders', 4),
                  const SizedBox(width: 8),
                  
                  // Cart Interactive Tab
                  InkWell(
                    onTap: _showCartDialog,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(Icons.shopping_cart, color: Colors.white, size: 24),
                          if (_cartItems.isNotEmpty)
                            Positioned(
                              right: -6,
                              top: -4,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
                                child: Text(
                                  '${_cartItems.length}',
                                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                            )
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),
                  _buildProfileTab(5),
                  const SizedBox(width: 8),
                  _buildTabItem(Icons.settings_rounded, 'Settings', 6),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem(IconData icon, String label, int index) {
    final bool isSelected = _selectedIndex == index;
    return InkWell(
      onTap: () => _onTabTapped(index),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: Colors.white),
            if (isSelected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildProfileTab(int index) {
    final bool isSelected = _selectedIndex == index;
    return InkWell(
      onTap: () => _onTabTapped(index),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? Colors.white : Colors.transparent),
        ),
        child: CircleAvatar(
          radius: 14,
          backgroundColor: Colors.grey[300],
          backgroundImage: _user?.photoURL != null ? NetworkImage(_user!.photoURL!) : null,
          child: _user?.photoURL == null ? const Icon(Icons.person, size: 16, color: Colors.grey) : null,
        ),
      ),
    );
  }

  // --- SEARCH BAR ---
  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      color: Colors.white,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Row(
          children: [
            const Icon(Icons.search, color: Color(0xFFFF4B2B)),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _searchController,
                onSubmitted: (value) {
                  if (value.trim().isNotEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('No results found in Rajouri'), backgroundColor: Color(0xFFFF8C00)),
                    );
                  }
                },
                decoration: InputDecoration(
                  hintText: 'Search for "Rajouri Special Pizza"...',
                  hintStyle: GoogleFonts.poppins(color: Colors.grey[500], fontSize: 14),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
                style: GoogleFonts.poppins(color: Colors.black87),
              ),
            ),
            Container(width: 1, height: 20, color: Colors.grey[300], margin: const EdgeInsets.symmetric(horizontal: 8)),
            InkWell(
              onTap: () {
                if (_speechToText.isNotListening) {
                  _startListening();
                } else {
                  _stopListening();
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Icon(
                   _speechToText.isListening ? Icons.mic : Icons.mic_none, 
                   color: _speechToText.isListening ? Colors.red : Colors.grey[600],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  void _showCartDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Your Snacksy Cart', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: _cartItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.shopping_cart_outlined, size: 60, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text('Your cart is empty.', style: GoogleFonts.poppins(color: Colors.grey[600])),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _cartItems.length,
                    itemBuilder: (context, index) {
                      final item = _cartItems[index];
                      return ListTile(
                        leading: const Icon(Icons.fastfood, color: Color(0xFFFF8C00)),
                        title: Text(item['name'], style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                        subtitle: Text(item['restaurant'], style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
                        trailing: Text("₹${item['price']}", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.black87)),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Close', style: GoogleFonts.poppins(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Checkout coming soon!'), backgroundColor: Color(0xFFFF8C00)),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF4B2B), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
              child: Text('Checkout', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold)),
            )
          ],
        );
      },
    );
  }

}

// ============================================================================
// WIDGET HELPERS
// ============================================================================

class _FooterSection extends StatefulWidget {
  const _FooterSection();

  @override
  State<_FooterSection> createState() => _FooterSectionState();
}

class _FooterSectionState extends State<_FooterSection> {
  late VideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    // 1. Initialize the Controller (assets/background.mp4)
    _controller = VideoPlayerController.asset('assets/background.mp4');
    _controller.initialize().then((_) {
      // 2. Refresh once loaded
      setState(() {});
      // 3. Autoplay Settings (Muted, Looping, Play)
      _controller.setVolume(0.0);
      _controller.setLooping(true);
      _controller.play();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showComingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Coming Soon!'),
        backgroundColor: Color(0xFFFF8C00),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Container(
        height: 300,
        width: double.infinity,
        child: Stack(
          children: [
            // 4. Stack Order: Video is FIRST
            // 5. Visibility Check: Use SizedBox.expand or AspectRatio
            SizedBox.expand(
              child: _controller.value.isInitialized
                  ? FittedBox(
                      fit: BoxFit.cover,
                      clipBehavior: Clip.hardEdge,
                      child: SizedBox(
                        width: _controller.value.size.width,
                        height: _controller.value.size.height,
                        child: VideoPlayer(_controller),
                      ),
                    )
                  : Container(color: Colors.black),
            ),
            // 2. Orange-Red Gradient Overlay (Exactly 300px high)
            Container(
              height: 300,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFFFF4B2B).withOpacity(0.7),
                    const Color(0xFFFF8C00).withOpacity(0.7),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            // 3. Content
            SizedBox(
              height: 300,
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 32),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Column 1: Brand
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              onTap: () => html.window.location.reload(),
                              child: Text(
                                'SNACKSY',
                                style: GoogleFonts.poppins(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: -1.0,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Delivering joy in Rajouri.',
                              style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                            ),
                          ],
                        ),
                        // Column 2: Company
                        _FooterColumn(
                          title: 'COMPANY',
                          links: const ['About', 'Vision', 'Discover'],
                          onTap: _showComingSoon,
                        ),
                        // Column 3: Help
                        _FooterColumn(
                          title: 'HELP',
                          links: const ['Customer Care', 'Settings'],
                          onTap: _showComingSoon,
                        ),
                      ],
                    ),
                    const Spacer(),
                    const Divider(color: Colors.white24, height: 1),
                    const SizedBox(height: 16),
                    Text(
                      '© 2026 Snacksy. All rights reserved.',
                      style: GoogleFonts.poppins(color: Colors.white, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FooterColumn extends StatelessWidget {
  final String title;
  final List<String> links;
  final VoidCallback onTap;

  const _FooterColumn({required this.title, required this.links, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 16),
        ...links.map((link) => InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  link,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
                ),
              ),
            )),
      ],
    );
  }
}

// ============================================================================
// CONTENT SECTIONS (TABS)
// ============================================================================

// 1. HOME SECTION
class _HomeSection extends StatelessWidget {
  const _HomeSection();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFFF8C00), Color(0xFFFF4B2B)]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Welcome to Snacksy, Rajouri!', style: GoogleFonts.poppins(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('Order from the best local restaurants & bakeries.', style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          
          // Rajouri Specialties
          Text('Rajouri Specialties', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 12),
          SizedBox(
            height: 120,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildSpecial(context, Icons.cake, 'Local Bakery', 'Fresh Kulchas'),
                _buildSpecial(context, Icons.kebab_dining, 'Street Food', 'Seekh Kebab'),
                _buildSpecial(context, Icons.local_cafe, 'Morning Deals', 'Chai & Mathri'),
                _buildSpecial(context, Icons.icecream, 'Sweets', 'Desi Ghee Barfi'),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Top Rated
          Text('Top Rated Restaurants', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 12),
          _buildTopRatedCard(context, 'The Royal Grill', '4.8', 'North Indian, Mughlai'),
          _buildTopRatedCard(context, 'Bake House Rajouri', '4.5', 'Bakery, Fast Food'),
          _buildTopRatedCard(context, 'Spicy Bites', '4.2', 'Chinese, Momos'),
          
          const SizedBox(height: 48),
          const _FooterSection(),
        ],
      ),
    );
  }

  Widget _buildSpecial(BuildContext context, IconData icon, String title, String subTitle) {
    return InkWell(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Coming Soon to Rajouri!'), backgroundColor: Color(0xFFFF8C00)),
        );
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 100,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFFFF8C00), size: 32),
            const SizedBox(height: 8),
            Text(title, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87), textAlign: TextAlign.center),
            Text(subTitle, style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey[600]), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildTopRatedCard(BuildContext context, String name, String rating, String tags) {
    return InkWell(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This restaurant is coming soon to Snacksy!'), backgroundColor: Color(0xFFFF8C00)),
        );
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
          boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))],
        ),
        child: Row(
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.restaurant, color: Colors.grey),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                  Text(tags, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(4)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(rating, style: GoogleFonts.poppins(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 2),
                        const Icon(Icons.star, color: Colors.white, size: 12),
                      ],
                    ),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

// 2. RESTAURANTS SECTION
class _RestaurantsSection extends StatelessWidget {
  const _RestaurantsSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Small internal search logic requirement
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: TextField(
            onSubmitted: (value) {
              if (value.trim().isNotEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('No results found in Rajouri'), backgroundColor: Color(0xFFFF8C00)),
                );
              }
            },
            decoration: InputDecoration(
              hintText: 'Search within restaurants...',
              prefixIcon: const Icon(Icons.store),
              filled: true,
              fillColor: Colors.grey[100],
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 250,
                    childAspectRatio: 0.8,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: 6,
                  itemBuilder: (context, index) {
                    return InkWell(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('This restaurant is coming soon to Snacksy!'), backgroundColor: Color(0xFFFF8C00)),
                        );
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey[200]!),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 4))],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Color(0xFFEEEEEE),
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                                ),
                                child: const Center(child: Icon(Icons.image, size: 40, color: Colors.grey)),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Restaurant ${index + 1}', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)),
                                    Text('North Indian, Multi-cuisine', style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[600]), maxLines: 1, overflow: TextOverflow.ellipsis),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(Icons.star, color: Colors.green, size: 14),
                                            Text(' 4.$index', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87)),
                                          ],
                                        ),
                                        Text('₹200 for one', style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[500])),
                                      ],
                                    )
                                  ],
                                ),
                              ),
                            )
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const _FooterSection(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// 3. DISHES SECTION
class _DishesSection extends StatelessWidget {
  final Function(Map<String, dynamic>) onAddToCart;
  const _DishesSection({required this.onAddToCart});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, String>> dishes = [
      {'name': 'Rogan Josh', 'price': '350', 'restaurant': 'The Royal Grill'},
      {'name': 'Paneer Tikka', 'price': '220', 'restaurant': 'Spicy Bites'},
      {'name': 'Rajouri Special Burger', 'price': '150', 'restaurant': 'Bake House'},
      {'name': 'Chicken Biryani', 'price': '280', 'restaurant': 'Biryani Hub'},
      {'name': 'Butter Naan', 'price': '40', 'restaurant': 'The Royal Grill'},
      {'name': 'Cold Coffee', 'price': '110', 'restaurant': 'Cafe local'},
    ];

    return SingleChildScrollView(
      child: Column(
        children: [
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: dishes.length,
            itemBuilder: (context, index) {
              final dish = dishes[index];
              return InkWell(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('This dish is coming soon to Snacksy!'), backgroundColor: Color(0xFFFF8C00)),
                  );
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: Row(
                    children: [
                      Container(width: 80, height: 80, decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.fastfood, color: Colors.grey)),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(dish['name']!, style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                            Text("By ${dish['restaurant']}", style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
                            const SizedBox(height: 8),
                            Text("₹${dish['price']}", style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87)),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () => onAddToCart(dish),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF8C00),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text('ADD', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const _FooterSection(),
        ],
      ),
    );
  }
}

// 4. AI SECTION (CHAT INTERFACE)
class _AISection extends StatefulWidget {
  const _AISection();

  @override
  State<_AISection> createState() => _AISectionState();
}

class _AISectionState extends State<_AISection> {
  final TextEditingController _aiController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [
    {'text': 'Hello! I am Snacksy AI. What are you craving today in Rajouri?', 'isMe': false}
  ];

  void _sendMessage(String text) {
    if (text.trim().isEmpty) return;
    setState(() {
      _messages.add({'text': text, 'isMe': true});
      _aiController.clear();
      // Fake loading reply
      _messages.add({'text': 'Snacksy AI is thinking...', 'isMe': false});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // AI Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.grey[50], border: Border(bottom: BorderSide(color: Colors.grey[200]!))),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFFFF8C00), Color(0xFFFF4B2B)])),
                child: const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Snacksy AI', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                  Text('Powered by Google Gemini', style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey[600])),
                ],
              )
            ],
          ),
        ),
        
        // Chat Area
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final msg = _messages[index];
              return _buildChatBubble(msg['text'], isMe: msg['isMe']);
            },
          ),
        ),
        
        // Input Area
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.grey[200]!))),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _aiController,
                  onSubmitted: _sendMessage,
                  decoration: InputDecoration(
                    hintText: 'e.g. Find me the best spicy non-veg near me...',
                    hintStyle: GoogleFonts.poppins(color: Colors.grey[500], fontSize: 13),
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              CircleAvatar(
                radius: 24,
                backgroundColor: const Color(0xFFFF4B2B),
                child: IconButton(
                  icon: const Icon(Icons.send, color: Colors.white, size: 20), 
                  onPressed: () => _sendMessage(_aiController.text),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChatBubble(String text, {required bool isMe}) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFFFF4B2B) : Colors.grey[200],
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMe ? 16 : 0),
            bottomRight: Radius.circular(isMe ? 0 : 16),
          ),
        ),
        child: Text(
          text,
          style: GoogleFonts.poppins(color: isMe ? Colors.white : Colors.black87, fontSize: 14),
        ),
      ),
    );
  }
}

// 5. ORDERS SECTION
class _OrdersSection extends StatelessWidget {
  final User? user;
  final FirebaseService firebaseService;
  const _OrdersSection({required this.user, required this.firebaseService});

  @override
  Widget build(BuildContext context) {
    if (user == null) return Center(child: Text('Please login to view orders.', style: GoogleFonts.poppins(color: Colors.black87)));

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text('Your Orders', style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
        ),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('orders').where('customerId', isEqualTo: user!.uid).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00)));
            
            final docs = snapshot.data?.docs ?? [];
            if (docs.isEmpty) return Center(child: Padding(padding: const EdgeInsets.all(40), child: Text('No orders found. Time to eat!', style: GoogleFonts.poppins(color: Colors.grey))));

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: docs.length,
              itemBuilder: (context, index) {
                final data = docs[index].data();
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey[200]!)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(data['restaurant_name'] ?? 'Unknown Restaurant', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                          Text("₹${data['total_payment']}", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: const Color(0xFFFF8C00))),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text((data['items'] as List<dynamic>?)?.join(', ') ?? '', style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[600])),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(data['status']?.toUpperCase() ?? 'UNKNOWN', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green)),
                          TextButton(
                            onPressed: () {},
                            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 0), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                            child: Text('Reorder', style: GoogleFonts.poppins(color: const Color(0xFFFF4B2B), fontWeight: FontWeight.bold)),
                          )
                        ],
                      )
                    ],
                  ),
                );
              },
            );
          },
        ),
        const _FooterSection(),
      ],
    );
  }
}

// 6. PROFILE SECTION
class _ProfileSection extends StatelessWidget {
  final User? user;
  const _ProfileSection({required this.user});

  @override
  Widget build(BuildContext context) {
    if (user == null) return const Center(child: Text('Not logged in'));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Abstract Header
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 50,
                backgroundImage: user!.photoURL != null ? NetworkImage(user!.photoURL!) : null,
                backgroundColor: const Color(0xFFFF8C00),
                child: user!.photoURL == null ? const Icon(Icons.person, size: 50, color: Colors.white) : null,
              ),
              const SizedBox(height: 16),
              Text('My Account', style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87)),
            ],
          ),
        ),
        const SizedBox(height: 32),

        // 1. Details
        Text('Personal Details', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey[200]!)),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.person, color: Colors.black87),
                title: Text('Name', style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
                subtitle: Text(user!.displayName ?? 'Customer', style: GoogleFonts.poppins(fontSize: 16, color: Colors.black87)),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.email, color: Colors.black87),
                title: Text('Email', style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
                subtitle: Text(user!.email ?? '', style: GoogleFonts.poppins(fontSize: 16, color: Colors.black87)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // 2. Security
        Text('Security', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey[200]!)),
          child: ListTile(
            leading: const Icon(Icons.lock, color: Colors.black87),
            title: Text('Password', style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
            subtitle: Text('••••••••', style: GoogleFonts.poppins(fontSize: 16, color: Colors.black87)),
            trailing: TextButton(
              onPressed: () {
                 if (user?.email != null) {
                    FirebaseAuth.instance.sendPasswordResetEmail(email: user!.email!);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Password reset email sent!'), backgroundColor: Colors.green),
                    );
                 }
              },
              child: Text('Change Password', style: GoogleFonts.poppins(color: const Color(0xFFFF8C00), fontWeight: FontWeight.bold)),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // 3. Vouchers & Orders
        Text('My Activities', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey[200]!)),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.receipt, color: Colors.black87),
                title: Text('My Orders', style: GoogleFonts.poppins(color: Colors.black87)),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () {},
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.confirmation_number, color: Colors.grey),
                title: Text('Vouchers', style: GoogleFonts.poppins(color: Colors.black87)),
                trailing: Text('Coming Soon', style: GoogleFonts.poppins(color: Colors.grey, fontSize: 12)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 48),
        const _FooterSection(),
      ],
    );
  }
}

// 7. SETTINGS SECTION
class _SettingsSection extends StatelessWidget {
  final FirebaseService firebaseService;
  const _SettingsSection({required this.firebaseService});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('App Settings', style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey[200]!)),
          child: Column(
            children: [
              ValueListenableBuilder<ThemeMode>(
                valueListenable: themeNotifier,
                builder: (context, currentMode, _) {
                  bool isDark = currentMode == ThemeMode.dark;
                  return ListTile(
                    leading: Icon(isDark ? Icons.dark_mode : Icons.light_mode, color: Colors.black87),
                    title: Text('Dark Mode', style: GoogleFonts.poppins(color: Colors.black87)),
                    trailing: Switch(
                      value: isDark,
                      onChanged: (val) {
                        themeNotifier.value = val ? ThemeMode.dark : ThemeMode.light;
                      },
                      activeColor: const Color(0xFFFF8C00),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        
        Text('Advanced', style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey[200]!)),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline, color: Colors.black87),
                title: Text('About Snacksy', style: GoogleFonts.poppins(color: Colors.black87)),
                subtitle: Text('Rajouri\'s Premium Food Delivery Network', style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.support_agent, color: Colors.black87),
                title: Text('Customer Care', style: GoogleFonts.poppins(color: Colors.black87)),
                subtitle: Text('+91 9906XXXXXX | support@snacksy.com', style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: Text('Sign Out', style: GoogleFonts.poppins(color: Colors.red, fontWeight: FontWeight.bold)),
                onTap: () => firebaseService.signOut(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 48),
        const _FooterSection(),
      ],
    );
  }
}
