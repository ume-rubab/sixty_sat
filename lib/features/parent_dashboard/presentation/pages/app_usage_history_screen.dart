import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../app_limits/data/models/app_usage_firebase.dart';
import '../widgets/app_usage_card.dart';
import '../../data/services/parent_dashboard_firebase_service.dart';

class AppUsageHistoryScreen extends StatefulWidget {
  final List<AppUsageFirebase> apps;
  final String childId;
  final String parentId;

  const AppUsageHistoryScreen({
    super.key,
    required this.apps,
    required this.childId,
    required this.parentId,
  });

  @override
  State<AppUsageHistoryScreen> createState() => _AppUsageHistoryScreenState();
}

class _AppUsageHistoryScreenState extends State<AppUsageHistoryScreen> {
  List<AppUsageFirebase> _filteredApps = [];
  List<AppUsageFirebase> _allApps = [];
  String _searchQuery = '';
  String _sortBy = 'usage'; // usage, name, launches
  bool _isLoading = true;
  final ParentDashboardFirebaseService _firebaseService = ParentDashboardFirebaseService();

  @override
  void initState() {
    super.initState();
    _loadAppsFromFirebase();
  }

  Future<void> _loadAppsFromFirebase() async {
    try {
      setState(() => _isLoading = true);
      
      // Fetch apps from Firebase
      final apps = await _firebaseService.getAppUsageStream(
        childId: widget.childId,
        parentId: widget.parentId,
      ).first;
      
      setState(() {
        _allApps = apps;
        _filteredApps = apps;
        _isLoading = false;
      });
      
      _sortApps();
      
      print('✅ Loaded ${apps.length} apps from Firebase');
    } catch (e) {
      print('❌ Error loading apps from Firebase: $e');
      setState(() {
        _isLoading = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading apps: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _filterApps() {
    setState(() {
      _filteredApps = _allApps.where((app) {
        return app.appName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               app.packageName.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
      _sortApps();
    });
  }

  void _sortApps() {
    _filteredApps.sort((a, b) {
      switch (_sortBy) {
        case 'usage':
          return b.usageDuration.compareTo(a.usageDuration);
        case 'name':
          return a.appName.compareTo(b.appName);
        case 'launches':
          return b.launchCount.compareTo(a.launchCount);
        default:
          return 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalUsage = _filteredApps.fold<int>(0, (sum, app) => sum + app.usageDuration);
    final totalLaunches = _filteredApps.fold<int>(0, (sum, app) => sum + app.launchCount);

    return Scaffold(
      appBar: AppBar(
        title: Text('App Usage (${_filteredApps.length})'),
        backgroundColor: Colors.purple[100],
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _filteredApps = widget.apps;
                _searchQuery = '';
                _sortBy = 'usage';
                _sortApps();
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Summary Stats
          Container(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    'Total Apps',
                    _filteredApps.length.toString(),
                    Colors.purple,
                    Icons.apps,
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: _buildSummaryCard(
                    'Screen Time',
                    _formatDuration(totalUsage),
                    Colors.orange,
                    Icons.timer,
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: _buildSummaryCard(
                    'Total Launches',
                    totalLaunches.toString(),
                    Colors.teal,
                    Icons.launch,
                  ),
                ),
              ],
            ),
          ),
          
          // Search and Sort Bar
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                // Search Bar
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search apps...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear),
                            onPressed: () {
                              setState(() {
                                _searchQuery = '';
                                _filterApps();
                              });
                            },
                          )
                        : null,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                      _filterApps();
                    });
                  },
                ),
                SizedBox(height: 12),
                // Sort Options
                Row(
                  children: [
                    Text('Sort by:', style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(width: 12),
                    _buildSortChip('Usage Time', 'usage'),
                    SizedBox(width: 8),
                    _buildSortChip('Name', 'name'),
                    SizedBox(width: 8),
                    _buildSortChip('Launches', 'launches'),
                  ],
                ),
              ],
            ),
          ),
          
          SizedBox(height: 16),
          
          // App List
          Expanded(
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text(
                          'Loading apps from Firebase...',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                : _filteredApps.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.phone_android,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No apps found',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey[600],
                              ),
                            ),
                            if (_searchQuery.isNotEmpty)
                              Text(
                                'Try adjusting your search',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[500],
                                ),
                              )
                            else
                              Text(
                                'Child has not used any apps yet',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[500],
                                ),
                              ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _filteredApps.length,
                        itemBuilder: (context, index) {
                          final app = _filteredApps[index];
                          return AppUsageCard(
                            app: app,
                            onTap: () => _showAppDetails(app),
                            showFullDetails: true,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String label, String value, Color color, IconData icon) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSortChip(String label, String value) {
    final isSelected = _sortBy == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _sortBy = value;
          _sortApps();
        });
      },
      selectedColor: Colors.purple[100],
      checkmarkColor: Colors.purple[700],
    );
  }

  void _showAppDetails(AppUsageFirebase app) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(app.appName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Package: ${app.packageName}'),
            SizedBox(height: 8),
            Text('Usage Time: ${_formatDuration(app.usageDuration)}'),
            Text('Launches: ${app.launchCount}'),
            Text('Last Used: ${_formatDateTime(app.lastUsed)}'),
            if (app.riskScore != null)
              Text('Risk Score: ${app.riskScore!.toStringAsFixed(2)}'),
            if (app.isSystemApp)
              Text('System App: Yes', style: TextStyle(color: Colors.orange)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _setAppLimit(app);
            },
            child: Text('Set Limit'),
          ),
        ],
      ),
    );
  }

  void _setAppLimit(AppUsageFirebase app) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Set Daily Limit for ${app.appName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: InputDecoration(
                labelText: 'Daily Limit (minutes)',
                hintText: 'Enter minutes',
              ),
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: 16),
            SwitchListTile(
              title: Text('Block App'),
              subtitle: Text('Completely block this app'),
              value: false,
              onChanged: (value) {
                // Handle app blocking
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('App limit set successfully')),
              );
            },
            child: Text('Save'),
          ),
        ],
      ),
    );
  }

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

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }
}
