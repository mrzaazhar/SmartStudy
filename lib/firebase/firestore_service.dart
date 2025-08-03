import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user ID
  String? get currentUserId => _auth.currentUser?.uid;

  // Check if user is authenticated
  bool get isAuthenticated => _auth.currentUser != null;

  // Profile Management - Only in profile subcollection
  Future<void> createUserProfile({
    required String userId,
    required String email,
    String? displayName,
    String? photoURL,
  }) async {
    try {
      // Create profile subcollection document only
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('profile')
          .doc('main')
          .set({
            'email': email,
            'displayName': displayName ?? '',
            'photoURL': photoURL ?? '',
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
            'bio': '',
            'preferences': {
              'theme': 'system',
              'notifications': true,
              'soundEnabled': true,
            },
          });
    } catch (e) {
      throw Exception('Failed to create user profile: $e');
    }
  }

  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      final doc =
          await _firestore
              .collection('users')
              .doc(userId)
              .collection('profile')
              .doc('main')
              .get();
      return doc.data();
    } catch (e) {
      throw Exception('Failed to get user profile: $e');
    }
  }

  // Profile Subcollection Management
  Future<Map<String, dynamic>?> getProfileData(String userId) async {
    try {
      final doc =
          await _firestore
              .collection('users')
              .doc(userId)
              .collection('profile')
              .doc('main')
              .get();
      return doc.data();
    } catch (e) {
      throw Exception('Failed to get profile data: $e');
    }
  }

  Future<void> updateProfileData({
    required String userId,
    String? displayName,
    String? photoURL,
    String? bio,
    Map<String, dynamic>? preferences,
  }) async {
    try {
      final updates = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (displayName != null) updates['displayName'] = displayName;
      if (photoURL != null) updates['photoURL'] = photoURL;
      if (bio != null) updates['bio'] = bio;
      if (preferences != null) updates['preferences'] = preferences;

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('profile')
          .doc('main')
          .update(updates);
    } catch (e) {
      throw Exception('Failed to update profile data: $e');
    }
  }

  // Tasks Management - Using subcollection structure
  Future<String> createTask({
    required String userId,
    required String title,
    required String description,
    required DateTime dueDate,
    String? priority,
    String? category,
  }) async {
    try {
      final docRef = await _firestore
          .collection('users')
          .doc(userId)
          .collection('tasks')
          .add({
            'title': title,
            'description': description,
            'dueDate': Timestamp.fromDate(dueDate),
            'priority': priority ?? 'medium',
            'category': category ?? 'general',
            'isCompleted': false,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create task: $e');
    }
  }

  Future<void> updateTask({
    required String userId,
    required String taskId,
    String? title,
    String? description,
    DateTime? dueDate,
    String? priority,
    String? category,
    bool? isCompleted,
  }) async {
    try {
      final updates = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (title != null) updates['title'] = title;
      if (description != null) updates['description'] = description;
      if (dueDate != null) updates['dueDate'] = Timestamp.fromDate(dueDate);
      if (priority != null) updates['priority'] = priority;
      if (category != null) updates['category'] = category;
      if (isCompleted != null) updates['isCompleted'] = isCompleted;

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('tasks')
          .doc(taskId)
          .update(updates);
    } catch (e) {
      throw Exception('Failed to update task: $e');
    }
  }

  Future<void> deleteTask({
    required String userId,
    required String taskId,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('tasks')
          .doc(taskId)
          .delete();
    } catch (e) {
      throw Exception('Failed to delete task: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getUserTasks(String userId) async {
    try {
      final querySnapshot =
          await _firestore
              .collection('users')
              .doc(userId)
              .collection('tasks')
              .get();

      // Sort the results in memory to avoid index requirements
      final tasks =
          querySnapshot.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return data;
          }).toList();

      // Sort by dueDate in memory
      tasks.sort((a, b) {
        final aDate = a['dueDate'] as Timestamp?;
        final bDate = b['dueDate'] as Timestamp?;
        if (aDate == null && bDate == null) return 0;
        if (aDate == null) return 1;
        if (bDate == null) return -1;
        return aDate.compareTo(bDate);
      });

      return tasks;
    } catch (e) {
      throw Exception('Failed to get user tasks: $e');
    }
  }

  // Real-time listeners
  Stream<QuerySnapshot> getUserTasksStream(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('tasks')
        .snapshots();
  }

  Stream<DocumentSnapshot> getProfileDataStream(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('profile')
        .doc('main')
        .snapshots();
  }
}
