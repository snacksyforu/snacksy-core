import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Sign In using Google
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // For Flutter Web, signInWithPopup is typically handled internally by GoogleAuthProvider
      GoogleAuthProvider googleProvider = GoogleAuthProvider();

      googleProvider.addScope('email');
      googleProvider.setCustomParameters({'login_hint': 'user@example.com'});

      // Initiate Web Sign In
      UserCredential userCredential = await _auth.signInWithPopup(googleProvider);

      if (userCredential.user != null) {
        await _checkAndCreateUser(userCredential.user!);
      }

      return userCredential;
    } catch (e) {
      print("Error during Google Sign In: \$e");
      return null;
    }
  }

  // Sign Out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Gets the current auth state stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Create document in "Users" collection if it doesn't exist
  Future<void> _checkAndCreateUser(User user) async {
    final userDocRef = _firestore.collection('Users').doc(user.uid);
    final docSnapshot = await userDocRef.get();

    // Auto-Admin Override
    final String userRole = (user.email == 'snacksyforu@gmail.com') ? 'admin' : 'customer';

    if (!docSnapshot.exists) {
      // First time login -> Create the schema
      await userDocRef.set({
        'uid': user.uid, // Explicitly store the Unique ID
        'user_gmail': user.email ?? '',
        'display_name': user.displayName ?? 'New User',
        'photo_url': user.photoURL ?? '',
        'order_count': 0,
        'order_history': [],
        'saved_addresses': [],
        'role': userRole, // customer, restaurant, delivery, admin
        'isApproved': false, // For professional roles
        'currentLocation': const GeoPoint(0, 0), // Default mapping
        'created_at': FieldValue.serverTimestamp(),
      });
    } else {
      // Ensure the admin retains their role even on subsequent logins
      if (userRole == 'admin') {
        await userDocRef.update({'role': 'admin'});
      }
    }
  }

  // Fetch User Document
  Future<DocumentSnapshot<Map<String, dynamic>>?> getUserData() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    return await _firestore.collection('Users').doc(user.uid).get();
  }

  // Fetch User Document Stream for real-time role updates
  Stream<DocumentSnapshot<Map<String, dynamic>>> getUserDataStream(String uid) {
    return _firestore.collection('Users').doc(uid).snapshots();
  }

  // Fetch pending applications for Admin Panel
  Stream<QuerySnapshot<Map<String, dynamic>>> getPendingApplications() {
    return _firestore
        .collection('Users')
        .where('application_status', isEqualTo: 'pending')
        .snapshots();
  }

  // Fetch users by specific role (Admin feature)
  Stream<QuerySnapshot<Map<String, dynamic>>> getUsersByRole(String role) {
    return _firestore
        .collection('Users')
        .where('role', isEqualTo: role)
        .snapshots();
  }

  // Fetch all orders (Admin feature)
  Stream<QuerySnapshot<Map<String, dynamic>>> getAllOrders() {
    return _firestore.collection('Orders').orderBy('timestamp', descending: true).snapshots();
  }

  // Admin: Block or Unblock a user
  Future<void> blockUser(String uid, bool isBlocked) async {
    final userDocRef = _firestore.collection('Users').doc(uid);
    await userDocRef.update({'isBlocked': isBlocked});
  }

  // Simulate an order placement and push to Database
  Future<void> simulateOrder() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final userDocRef = _firestore.collection('Users').doc(user.uid);
    final orderDocRef = _firestore.collection('Orders').doc();

    // Creates a simulated order object
    final orderObj = {
      'order_id': orderDocRef.id, // Explicit order ID
      'customerId': user.uid, // Explicit Customer ID
      'restaurantId': 'simulated_restaurant_id', // Would be actual rest UID
      'restaurant_name': 'Amritsari Kulcha Junction, Rajouri',
      'items': ['Kulcha Combo', 'Sweet Lassi'],
      'total_payment': 250.0,
      'delivery_address': 'Ward No. 5, Rajouri City',
      'status': 'placed', // placed, preparing, searching_for_delivery, out_for_delivery, completed
      'timestamp': FieldValue.serverTimestamp(),
    };

    // Update the Global Orders collection 
    await orderDocRef.set(orderObj);

    // Update the User document history
    await userDocRef.update({
      'order_count': FieldValue.increment(1),
      'order_history': FieldValue.arrayUnion([orderObj])
    });
  }

  // Submit Partner Application
  Future<void> submitPartnerApplication(String roleRequested, Map<String, dynamic> applicationData) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final userDocRef = _firestore.collection('Users').doc(user.uid);

    await userDocRef.update({
      'application_status': 'pending',
      'role_requested': roleRequested, // 'restaurant' or 'delivery'
      'partner_application_data': applicationData,
      'application_date': FieldValue.serverTimestamp(),
    });
  }

  // Admin: Approve Partner
  Future<void> approvePartner(String uid, String roleRequested) async {
    final userDocRef = _firestore.collection('Users').doc(uid);
    await userDocRef.update({
      'role': roleRequested,
      'isApproved': true,
      'application_status': FieldValue.delete(), // Remove pending status
    });
  }

  // Admin: Reject Partner
  Future<void> rejectPartner(String uid) async {
    final userDocRef = _firestore.collection('Users').doc(uid);
    await userDocRef.update({
      'application_status': 'rejected',
    });
  }
}
