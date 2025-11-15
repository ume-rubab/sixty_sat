import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../url_tracking/data/models/visited_url_firebase.dart';
import '../../../app_limits/data/models/app_usage_firebase.dart';

class ParentDashboardFirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get visited URLs for a child
  Stream<List<VisitedUrlFirebase>> getVisitedUrlsStream({
    required String childId,
    required String parentId,
  }) {
    return _firestore
        .collection('parents')
        .doc(parentId)
        .collection('children')
        .doc(childId)
        .collection('visitedUrls')
        .orderBy('visitedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => VisitedUrlFirebase.fromJson(doc.data()))
          .toList();
    });
  }

  // Get app usage for a child
  Stream<List<AppUsageFirebase>> getAppUsageStream({
    required String childId,
    required String parentId,
  }) {
    return _firestore
        .collection('parents')
        .doc(parentId)
        .collection('children')
        .doc(childId)
        .collection('appUsage')
        .orderBy('lastUsed', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => AppUsageFirebase.fromJson(doc.data()))
          .toList();
    });
  }

  // Get today's app usage summary
  Future<Map<String, dynamic>> getTodayAppUsageSummary({
    required String childId,
    required String parentId,
  }) async {
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = startOfDay.add(Duration(days: 1));

      final snapshot = await _firestore
          .collection('parents')
          .doc(parentId)
          .collection('children')
          .doc(childId)
          .collection('appUsage')
          .where('lastUsed', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('lastUsed', isLessThan: Timestamp.fromDate(endOfDay))
          .get();

      int totalUsageMinutes = 0;
      int totalLaunches = 0;
      int totalApps = 0;

      for (final doc in snapshot.docs) {
        final data = doc.data();
        totalUsageMinutes += ((data['usageDuration'] ?? 0) as num).toInt();
        totalLaunches += ((data['launchCount'] ?? 0) as num).toInt();
        totalApps++;
      }

      return {
        'totalUsageMinutes': totalUsageMinutes,
        'totalLaunches': totalLaunches,
        'totalApps': totalApps,
        'screenTime': _formatDuration(totalUsageMinutes),
      };
    } catch (e) {
      print('❌ Error getting today app usage summary: $e');
      return {
        'totalUsageMinutes': 0,
        'totalLaunches': 0,
        'totalApps': 0,
        'screenTime': '0m',
      };
    }
  }

  // Get this week's app usage summary
  Future<Map<String, dynamic>> getWeekAppUsageSummary({
    required String childId,
    required String parentId,
  }) async {
    try {
      final now = DateTime.now();
      final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
      final startOfWeekDay = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);

      final snapshot = await _firestore
          .collection('parents')
          .doc(parentId)
          .collection('children')
          .doc(childId)
          .collection('appUsage')
          .where('lastUsed', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfWeekDay))
          .get();

      int totalUsageMinutes = 0;
      int totalLaunches = 0;
      int totalApps = 0;

      for (final doc in snapshot.docs) {
        final data = doc.data();
        totalUsageMinutes += ((data['usageDuration'] ?? 0) as num).toInt();
        totalLaunches += ((data['launchCount'] ?? 0) as num).toInt();
        totalApps++;
      }

      return {
        'totalUsageMinutes': totalUsageMinutes,
        'totalLaunches': totalLaunches,
        'totalApps': totalApps,
        'screenTime': _formatDuration(totalUsageMinutes),
      };
    } catch (e) {
      print('❌ Error getting week app usage summary: $e');
      return {
        'totalUsageMinutes': 0,
        'totalLaunches': 0,
        'totalApps': 0,
        'screenTime': '0m',
      };
    }
  }

  // Get daily screen time for the week
  Future<List<Map<String, dynamic>>> getDailyScreenTime({
    required String childId,
    required String parentId,
  }) async {
    try {
      final now = DateTime.now();
      final List<Map<String, dynamic>> dailyData = [];

      for (int i = 6; i >= 0; i--) {
        final date = now.subtract(Duration(days: i));
        final startOfDay = DateTime(date.year, date.month, date.day);
        final endOfDay = startOfDay.add(Duration(days: 1));

        final snapshot = await _firestore
            .collection('parents')
            .doc(parentId)
            .collection('children')
            .doc(childId)
            .collection('appUsage')
            .where('lastUsed', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
            .where('lastUsed', isLessThan: Timestamp.fromDate(endOfDay))
            .get();

        int totalMinutes = 0;
        for (final doc in snapshot.docs) {
          totalMinutes += ((doc.data()['usageDuration'] ?? 0) as num).toInt();
        }

        dailyData.add({
          'date': date,
          'dayName': _getDayName(date.weekday),
          'totalMinutes': totalMinutes,
          'totalHours': (totalMinutes / 60).toStringAsFixed(1),
        });
      }

      return dailyData;
    } catch (e) {
      print('❌ Error getting daily screen time: $e');
      return [];
    }
  }

  // Get most used apps
  Future<List<AppUsageFirebase>> getMostUsedApps({
    required String childId,
    required String parentId,
    int limit = 10,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('parents')
          .doc(parentId)
          .collection('children')
          .doc(childId)
          .collection('appUsage')
          .orderBy('usageDuration', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => AppUsageFirebase.fromJson(doc.data()))
          .toList();
    } catch (e) {
      print('❌ Error getting most used apps: $e');
      return [];
    }
  }

  // Update URL block status
  Future<void> updateUrlBlockStatus({
    required String childId,
    required String parentId,
    required String urlId,
    required bool isBlocked,
  }) async {
    try {
      await _firestore
          .collection('parents')
          .doc(parentId)
          .collection('children')
          .doc(childId)
          .collection('visitedUrls')
          .doc(urlId)
          .update({
        'isBlocked': isBlocked,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('❌ Error updating URL block status: $e');
      rethrow;
    }
  }

  // Helper methods
  String _formatDuration(int minutes) {
    if (minutes < 60) {
      return '${minutes}m';
    } else {
      final hours = minutes ~/ 60;
      final remainingMinutes = minutes % 60;
      if (remainingMinutes == 0) {
        return '${hours}h';
      } else {
        return '${hours}h ${remainingMinutes}m';
      }
    }
  }

  String _getDayName(int weekday) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[weekday - 1];
  }

  // Get current user info
  String? getCurrentUserId() {
    return _auth.currentUser?.uid;
  }
}
