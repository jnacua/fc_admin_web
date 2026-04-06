import 'package:flutter/material.dart';
import '../services/api_service.dart';

class UserProvider with ChangeNotifier {
  List<dynamic> _allUsers = [];
  bool _isLoading = false;

  List<dynamic> get allUsers => _allUsers;
  bool get isLoading => _isLoading;

  // Statistics for your Dashboard cards
  int get totalResidents => _allUsers.length;
  int get activeUsers => _allUsers.where((u) => u['status'] == 'ACTIVE').length;
  int get pendingApprovals =>
      _allUsers.where((u) => u['status'] == 'PENDING').length;

  Future<void> refreshUsers() async {
    _isLoading = true;
    notifyListeners();

    try {
      _allUsers = await ApiService.fetchAllUsers();
    } catch (e) {
      debugPrint("Provider Error: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // When you archive on Web, it updates the list immediately
  Future<void> archiveUserLocally(String userId) async {
    await ApiService.archiveUser(userId);
    await refreshUsers(); // Refresh the list so the UI updates
  }
}
