import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

// ─────────────────────────────────────────────────────────────────────────────
// 1.  RAW AUTH STATE  — is anyone logged in right now?
//     Used by app_router.dart to guard protected routes.
// ─────────────────────────────────────────────────────────────────────────────

/// Emits the Firebase [User] when logged in, or null when logged out.
/// The router watches this to redirect between auth and app screens.
final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

/// Convenience: true when a user is currently signed in.
final isLoggedInProvider = Provider<bool>((ref) {
  return ref.watch(authStateProvider).valueOrNull != null;
});

/// The raw Firebase user (uid, email, displayName, photoURL).
/// Null when logged out.
final firebaseUserProvider = Provider<User?>((ref) {
  return ref.watch(authStateProvider).valueOrNull;
});

// ─────────────────────────────────────────────────────────────────────────────
// 2.  RICH USER PROFILE  — streams the Firestore /users/{uid} document
//     so the whole app always has fresh profile data.
// ─────────────────────────────────────────────────────────────────────────────

/// Streams the [UserModel] document from Firestore for the logged-in user.
/// Emits null when logged out or the document doesn't exist yet.
final userProfileProvider = StreamProvider<UserModel?>((ref) {
  final firebaseUser = ref.watch(firebaseUserProvider);
  if (firebaseUser == null) return Stream.value(null);

  return FirebaseFirestore.instance
      .collection('users')
      .doc(firebaseUser.uid)
      .withConverter<UserModel>(
        fromFirestore: (snap, _) => UserModel.fromDoc(snap),
        toFirestore:   (model, _) => model.toMap(),
      )
      .snapshots()
      .map((snap) => snap.exists ? snap.data() : null);
});

/// Quick access to just the first name — used in the home screen greeting.
/// Falls back to the Firebase displayName, then "there".
final userFirstNameProvider = Provider<String>((ref) {
  final profile = ref.watch(userProfileProvider).valueOrNull;
  if (profile != null) return profile.firstName;

  final fbUser = ref.watch(firebaseUserProvider);
  if (fbUser?.displayName != null && fbUser!.displayName!.isNotEmpty) {
    return fbUser.displayName!.split(' ').first;
  }
  return 'there';
});

// ─────────────────────────────────────────────────────────────────────────────
// 3.  AUTH ACTIONS  — sign out, profile update
// ─────────────────────────────────────────────────────────────────────────────

/// Notifier that exposes auth actions: signOut, updateProfile.
/// Screens call `ref.read(authActionsProvider).signOut()` etc.
class AuthActionsNotifier extends Notifier<void> {
  @override
  void build() {}

  /// Signs the user out of Firebase Auth.
  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
  }

  /// Updates the user's display name in both Firebase Auth and Firestore.
  Future<void> updateDisplayName(String newName) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Update Firebase Auth profile
    await user.updateDisplayName(newName.trim());

    // Update Firestore document
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .update({'fullName': newName.trim()});
  }

  /// Updates the user's phone number in Firestore.
  Future<void> updatePhone(String phone) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .update({'phone': phone.trim()});
  }

  /// Updates the photo URL in Firestore (call after uploading to Storage).
  Future<void> updatePhotoUrl(String url) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await user.updatePhotoURL(url);
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .update({'photoUrl': url});
  }

  /// Adds a saved address to the user's Firestore document.
  Future<void> addSavedAddress(SavedAddress address) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .update({
      'savedAddresses': FieldValue.arrayUnion([address.toMap()]),
    });
  }

  /// Removes a saved address by its id field.
  Future<void> removeSavedAddress(SavedAddress address) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .update({
      'savedAddresses': FieldValue.arrayRemove([address.toMap()]),
    });
  }
}

final authActionsProvider =
    NotifierProvider<AuthActionsNotifier, void>(AuthActionsNotifier.new);

// ─────────────────────────────────────────────────────────────────────────────
// 4.  CURRENT USER UID  — tiny helper used throughout the app
//     e.g. writing orders: /orders/{currentUidProvider}
// ─────────────────────────────────────────────────────────────────────────────

/// The current user's Firebase UID, or null when logged out.
/// Use this whenever you need to scope a Firestore query to the user.
///
/// Example:
///   final uid = ref.watch(currentUidProvider);
///   if (uid == null) return; // not logged in
///   FirebaseFirestore.instance.collection('orders').doc(uid)...
final currentUidProvider = Provider<String?>((ref) {
  return ref.watch(firebaseUserProvider)?.uid;
});