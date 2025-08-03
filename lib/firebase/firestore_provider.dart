import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_service.dart';

class FirestoreProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  // User data
  Map<String, dynamic>? _userProfile;
  Map<String, dynamic>? _userSettings;
  Map<String, dynamic>? _studyStats;

  // Tasks
  List<Map<String, dynamic>> _tasks = [];
  bool _isLoading = false;
  String? _error;

  // Getters
  Map<String, dynamic>? get userProfile => _userProfile;
  Map<String, dynamic>? get userSettings => _userSettings;
  Map<String, dynamic>? get studyStats => _studyStats;
  List<Map<String, dynamic>> get tasks => _tasks;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _firestoreService.isAuthenticated;
  String? get currentUserId => _firestoreService.currentUserId;

  // Initialize user data when user logs in
  Future<void> initializeUserData() async {
    if (!isAuthenticated) return;

    final userId = currentUserId;
    if (userId == null) return;

    _setLoading(true);
    _clearError();

    try {
      // Load user profile and tasks in parallel
      await Future.wait([
        _loadUserProfile(userId),
        _loadTasks(userId),
      ]);
    } catch (e) {
      _setError('Failed to initialize user data: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Load user profile
  Future<void> _loadUserProfile(String userId) async {
    try {
      _userProfile = await _firestoreService.getUserProfile(userId);
      notifyListeners();
    } catch (e) {
      _setError('Failed to load user profile: $e');
    }
  }

  // Load tasks
  Future<void> _loadTasks(String userId) async {
    try {
      _tasks = await _firestoreService.getUserTasks(userId);
      notifyListeners();
    } catch (e) {
      _setError('Failed to load tasks: $e');
    }
  }

  // Create user profile after sign up
  Future<void> createUserProfile({
    required String userId,
    required String email,
    String? displayName,
    String? photoURL,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      await _firestoreService.createUserProfile(
        userId: userId,
        email: email,
        displayName: displayName,
        photoURL: photoURL,
      );

      // Reload user data
      await _loadUserProfile(userId);
    } catch (e) {
      _setError('Failed to create user profile: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Task operations
  Future<String?> createTask({
    required String title,
    required String description,
    required DateTime dueDate,
    String? priority,
    String? category,
  }) async {
    if (!isAuthenticated) return null;

    final userId = currentUserId;
    if (userId == null) return null;

    _setLoading(true);
    _clearError();

    try {
      final taskId = await _firestoreService.createTask(
        userId: userId,
        title: title,
        description: description,
        dueDate: dueDate,
        priority: priority,
        category: category,
      );

      // Reload tasks
      await _loadTasks(userId);
      return taskId;
    } catch (e) {
      _setError('Failed to create task: $e');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateTask({
    required String taskId,
    String? title,
    String? description,
    DateTime? dueDate,
    String? priority,
    String? category,
    bool? isCompleted,
  }) async {
    if (!isAuthenticated) return;

    final userId = currentUserId;
    if (userId == null) return;

    _setLoading(true);
    _clearError();

    try {
      await _firestoreService.updateTask(
        userId: userId,
        taskId: taskId,
        title: title,
        description: description,
        dueDate: dueDate,
        priority: priority,
        category: category,
        isCompleted: isCompleted,
      );

      // Reload tasks
      await _loadTasks(userId);
    } catch (e) {
      _setError('Failed to update task: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deleteTask(String taskId) async {
    if (!isAuthenticated) return;

    final userId = currentUserId;
    if (userId == null) return;

    _setLoading(true);
    _clearError();

    try {
      await _firestoreService.deleteTask(
        userId: userId,
        taskId: taskId,
      );

      // Reload tasks
      await _loadTasks(userId);
    } catch (e) {
      _setError('Failed to delete task: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Refresh data
  Future<void> refreshData() async {
    if (!isAuthenticated) return;

    final userId = currentUserId;
    if (userId == null) return;

    await initializeUserData();
  }

  // Clear data when user logs out
  void clearData() {
    _userProfile = null;
    _userSettings = null;
    _studyStats = null;
    _tasks = [];
    _error = null;
    notifyListeners();
  }

  // Helper methods
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
    notifyListeners();
  }

  // Get tasks by status
  List<Map<String, dynamic>> getTasksByStatus(bool isCompleted) {
    return _tasks.where((task) => task['isCompleted'] == isCompleted).toList();
  }

  // Get tasks by priority
  List<Map<String, dynamic>> getTasksByPriority(String priority) {
    return _tasks.where((task) => task['priority'] == priority).toList();
  }

  // Get tasks by category
  List<Map<String, dynamic>> getTasksByCategory(String category) {
    return _tasks.where((task) => task['category'] == category).toList();
  }

  // Get overdue tasks
  List<Map<String, dynamic>> getOverdueTasks() {
    final now = DateTime.now();
    return _tasks.where((task) {
      final dueDate = (task['dueDate'] as Timestamp).toDate();
      return dueDate.isBefore(now) && task['isCompleted'] == false;
    }).toList();
  }

  // Get today's tasks
  List<Map<String, dynamic>> getTodayTasks() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    return _tasks.where((task) {
      final dueDate = (task['dueDate'] as Timestamp).toDate();
      return dueDate.isAfter(today) &&
          dueDate.isBefore(tomorrow) &&
          task['isCompleted'] == false;
    }).toList();
  }
}
