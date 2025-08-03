import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

class BackendService {
  static const String baseUrl = 'http://192.168.1.4:3004'; // Change to your backend URL
  
  // Get task statistics from backend
  static Future<Map<String, dynamic>> getTaskStatistics() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Get the user's ID token
      final idToken = await user.getIdToken();
      if (idToken == null) {
        throw Exception('Failed to get user token');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/task-statistics/${user.uid}'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['data'];
      } else {
        throw Exception(
          'Failed to load task statistics: ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Error getting task statistics: $e');
      // Return mock data if backend is not available
      return {
        'totalTasks': 0,
        'pendingTasks': 0,
        'completedTasks': 0,
        'completionRate': 0.0,
        'summary': {
          'total': 'Total Tasks: 0',
          'pending': 'Pending Tasks: 0',
          'completed': 'Completed Tasks: 0',
          'rate': 'Completion Rate: 0%',
        },
      };
    }
  }

  // Alternative method using POST request
  static Future<Map<String, dynamic>> getTaskStatisticsPost() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Get the user's ID token
      final idToken = await user.getIdToken();
      if (idToken == null) {
        throw Exception('Failed to get user token');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/api/task-statistics'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'userId': user.uid, 'idToken': idToken}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['data'];
      } else {
        throw Exception(
          'Failed to load task statistics: ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Error getting task statistics: $e');
      // Return mock data if backend is not available
      return {
        'totalTasks': 0,
        'pendingTasks': 0,
        'completedTasks': 0,
        'completionRate': 0.0,
        'summary': {
          'total': 'Total Tasks: 0',
          'pending': 'Pending Tasks: 0',
          'completed': 'Completed Tasks: 0',
          'rate': 'Completion Rate: 0%',
        },
      };
    }
  }

  // Check backend health
  static Future<bool> checkBackendHealth() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/health'),
        headers: {'Content-Type': 'application/json'},
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Backend health check failed: $e');
      return false;
    }
  }
}
