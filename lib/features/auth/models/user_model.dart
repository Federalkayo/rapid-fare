import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors the document written to /users/{uid} at sign-up.
///
/// Firestore shape:
/// {
///   uid:          String,
///   fullName:     String,
///   email:        String,
///   phone:        String,
///   photoUrl:     String?,        // set after profile photo upload
///   cravePoints:  int,            // loyalty points, starts at 0
///   totalOrders:  int,            // incremented on each order
///   savedAddresses: List<Map>,    // [{label, address, lat, lng}]
///   createdAt:    Timestamp,
/// }
class UserModel {
  final String uid;
  final String fullName;
  final String email;
  final String phone;
  final String? photoUrl;
  final int cravePoints;
  final int totalOrders;
  final List<SavedAddress> savedAddresses;
  final DateTime? createdAt;

  const UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.phone,
    this.photoUrl,
    this.cravePoints = 0,
    this.totalOrders = 0,
    this.savedAddresses = const [],
    this.createdAt,
  });

  // ── Convenience getters ────────────────────────────────────────────────────

  /// First name only — used in greeting "Welcome back, Alex"
  String get firstName {
    final parts = fullName.trim().split(' ');
    return parts.isNotEmpty ? parts.first : fullName;
  }

  /// Initials for avatar circle — "Alex Rivera" → "AR"
  String get initials {
    final parts = fullName.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return fullName.isNotEmpty ? fullName[0].toUpperCase() : '?';
  }

  /// Formatted crave points — 1250 → "1,250"
  String get formattedPoints {
    if (cravePoints >= 1000) {
      final thousands = cravePoints ~/ 1000;
      final remainder = cravePoints % 1000;
      return '$thousands,${remainder.toString().padLeft(3, '0')}';
    }
    return cravePoints.toString();
  }

  // ── Firestore serialisation ────────────────────────────────────────────────
  factory UserModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return UserModel(
      uid:          data['uid']       as String? ?? doc.id,
      fullName:     data['fullName']  as String? ?? '',
      email:        data['email']     as String? ?? '',
      phone:        data['phone']     as String? ?? '',
      photoUrl:     data['photoUrl']  as String?,
      cravePoints:  (data['cravePoints']  as num?)?.toInt() ?? 0,
      totalOrders:  (data['totalOrders']  as num?)?.toInt() ?? 0,
      savedAddresses: _parseAddresses(data['savedAddresses']),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  factory UserModel.fromMap(Map<String, dynamic> data) {
    return UserModel(
      uid:          data['uid']       as String? ?? '',
      fullName:     data['fullName']  as String? ?? '',
      email:        data['email']     as String? ?? '',
      phone:        data['phone']     as String? ?? '',
      photoUrl:     data['photoUrl']  as String?,
      cravePoints:  (data['cravePoints']  as num?)?.toInt() ?? 0,
      totalOrders:  (data['totalOrders']  as num?)?.toInt() ?? 0,
      savedAddresses: _parseAddresses(data['savedAddresses']),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
    'uid':            uid,
    'fullName':       fullName,
    'email':          email,
    'phone':          phone,
    if (photoUrl != null) 'photoUrl': photoUrl,
    'cravePoints':    cravePoints,
    'totalOrders':    totalOrders,
    'savedAddresses': savedAddresses.map((a) => a.toMap()).toList(),
    'createdAt':      FieldValue.serverTimestamp(),
  };

  UserModel copyWith({
    String? fullName,
    String? email,
    String? phone,
    String? photoUrl,
    int? cravePoints,
    int? totalOrders,
    List<SavedAddress>? savedAddresses,
  }) =>
      UserModel(
        uid:            uid,
        fullName:       fullName       ?? this.fullName,
        email:          email          ?? this.email,
        phone:          phone          ?? this.phone,
        photoUrl:       photoUrl       ?? this.photoUrl,
        cravePoints:    cravePoints    ?? this.cravePoints,
        totalOrders:    totalOrders    ?? this.totalOrders,
        savedAddresses: savedAddresses ?? this.savedAddresses,
        createdAt:      createdAt,
      );

  static List<SavedAddress> _parseAddresses(dynamic raw) {
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((m) => SavedAddress.fromMap(Map<String, dynamic>.from(m)))
        .toList();
  }

  @override
  String toString() =>
      'UserModel(uid: $uid, name: $fullName, points: $cravePoints)';
}

// ── Saved address model ────────────────────────────────────────────────────────
class SavedAddress {
  final String id;
  final String label;   // "Home", "Work", "Other"
  final String address; // Full street address string
  final double? lat;
  final double? lng;

  const SavedAddress({
    required this.id,
    required this.label,
    required this.address,
    this.lat,
    this.lng,
  });

  factory SavedAddress.fromMap(Map<String, dynamic> data) => SavedAddress(
        id:      data['id']      as String? ?? '',
        label:   data['label']   as String? ?? 'Home',
        address: data['address'] as String? ?? '',
        lat:     (data['lat'] as num?)?.toDouble(),
        lng:     (data['lng'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toMap() => {
        'id':      id,
        'label':   label,
        'address': address,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
      };
}