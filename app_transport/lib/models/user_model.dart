/// User data model for Flutter app
class UserModel {
  final String uid; // Firebase unique ID
  final String email; // User email
  final String name; // Full name
  final String phoneNumber; // Phone number (optional)
  final String photoUrl; // Profile photo URL
  final bool isAdmin; // Admin role flag
  final DateTime createdAt; // Account creation timestamp
  final DateTime lastLogin; // Last login timestamp

  UserModel({
    required this.uid,
    required this.email,
    required this.name,
    this.phoneNumber = '',
    this.photoUrl = '',
    this.isAdmin = false,
    required this.createdAt,
    required this.lastLogin,
  });

  /// Convert UserModel to JSON Map for database storage
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'phoneNumber': phoneNumber,
      'photoUrl': photoUrl,
      'isAdmin': isAdmin,
      'createdAt': createdAt.toIso8601String(),
      'lastLogin': lastLogin.toIso8601String(),
    };
  }

  /// Create UserModel from JSON Map
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: (map['uid'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      phoneNumber: (map['phoneNumber'] ?? '').toString(),
      photoUrl: (map['photoUrl'] ?? '').toString(),
      isAdmin: map['isAdmin'] == true,
      createdAt: _parseDate(map['createdAt']),
      lastLogin: _parseDate(map['lastLogin']),
    );
  }

  static DateTime _parseDate(dynamic raw) {
    if (raw is String && raw.trim().isNotEmpty) {
      return DateTime.tryParse(raw.trim()) ?? DateTime.now();
    }
    if (raw is num) {
      return DateTime.fromMillisecondsSinceEpoch(raw.toInt());
    }
    return DateTime.now();
  }

  /// Create a copy with updated fields
  UserModel copyWith({
    String? uid,
    String? email,
    String? name,
    String? phoneNumber,
    String? photoUrl,
    bool? isAdmin,
    DateTime? createdAt,
    DateTime? lastLogin,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      photoUrl: photoUrl ?? this.photoUrl,
      isAdmin: isAdmin ?? this.isAdmin,
      createdAt: createdAt ?? this.createdAt,
      lastLogin: lastLogin ?? this.lastLogin,
    );
  }
}
