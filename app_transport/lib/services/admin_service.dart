import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';

class AdminService extends ChangeNotifier {
  final FirebaseDatabase _db = FirebaseDatabase.instance;
  List<UserModel> _users = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<UserModel> get users => List.unmodifiable(_users);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get adminCount => _users.where((user) => user.isAdmin).length;
  int get travelerCount => _users.length - adminCount;

  Future<void> loadUsers() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final snap = await _db
          .ref('users')
          .get()
          .timeout(const Duration(seconds: 10));

      if (snap.exists && snap.value != null) {
        final data = Map<String, dynamic>.from(snap.value as Map);
        final parsed = <UserModel>[];
        for (final entry in data.entries) {
          final raw = entry.value;
          if (raw is! Map) continue;
          try {
            final map = Map<String, dynamic>.from(raw);
            if ((map['uid']?.toString() ?? '').trim().isEmpty) {
              map['uid'] = entry.key;
            }
            parsed.add(UserModel.fromMap(map));
          } catch (e) {
            debugPrint('[AdminService] Skipped user ${entry.key}: $e');
          }
        }
        parsed.sort(
          (a, b) => a.email.toLowerCase().compareTo(b.email.toLowerCase()),
        );
        _users = parsed;
      } else {
        _users = [];
      }
    } catch (e) {
      debugPrint('[AdminService] Load users error: $e');
      _errorMessage = 'Could not load accounts. Pull down to try again.';
      if (_users.isEmpty) _users = [];
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Grants or revokes admin access for [uid].
  ///
  /// Guards against locking the dashboard out:
  /// - an admin cannot demote their own account;
  /// - the last remaining admin cannot be demoted.
  Future<void> setAdminRole({
    required String uid,
    required bool isAdmin,
    String? actingUid,
  }) async {
    final idx = _users.indexWhere((u) => u.uid == uid);
    if (idx == -1) {
      throw Exception('Account not found. Pull down to refresh.');
    }

    final target = _users[idx];
    if (target.isAdmin == isAdmin) return;

    if (!isAdmin) {
      if (actingUid != null && uid == actingUid) {
        throw Exception('You cannot remove your own admin access.');
      }
      if (adminCount <= 1) {
        throw Exception('At least one admin account must remain.');
      }
    }

    final previous = target;
    _users[idx] = previous.copyWith(isAdmin: isAdmin);
    notifyListeners();

    try {
      await _db
          .ref('users/$uid/isAdmin')
          .set(isAdmin)
          .timeout(const Duration(seconds: 8));
    } catch (e) {
      debugPrint('[AdminService] setAdminRole error: $e');
      final rollbackIdx = _users.indexWhere((u) => u.uid == uid);
      if (rollbackIdx != -1) {
        _users[rollbackIdx] = previous;
        notifyListeners();
      }
      throw Exception(
        'Could not update admin access. Check your connection and permissions.',
      );
    }
  }
}
