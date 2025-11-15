import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../url_tracking/data/models/visited_url_firebase.dart';
import '../widgets/url_list_item.dart';
import '../../data/services/parent_dashboard_firebase_service.dart';

class UrlHistoryScreen extends StatefulWidget {
  final List<VisitedUrlFirebase> urls;
  final String childId;
  final String parentId;

  const UrlHistoryScreen({
    super.key,
    required this.urls,
    required this.childId,
    required this.parentId,
  });

  @override
  State<UrlHistoryScreen> createState() => _UrlHistoryScreenState();
}

class _UrlHistoryScreenState extends State<UrlHistoryScreen> {
  List<VisitedUrlFirebase> _filteredUrls = [];
  List<VisitedUrlFirebase> _allUrls = [];
  String _searchQuery = '';
  String _filterType = 'all'; // all, safe, blocked
  bool _isLoading = true;
  final ParentDashboardFirebaseService _firebaseService = ParentDashboardFirebaseService();

  @override
  void initState() {
    super.initState();
    _loadUrlsFromFirebase();
  }

  Future<void> _loadUrlsFromFirebase() async {
    try {
      setState(() => _isLoading = true);
      
      // Fetch URLs from Firebase
      final urls = await _firebaseService.getVisitedUrlsStream(
        childId: widget.childId,
        parentId: widget.parentId,
      ).first;
      
      setState(() {
        _allUrls = urls;
        _filteredUrls = urls;
        _isLoading = false;
      });
      
      print('✅ Loaded ${urls.length} URLs from Firebase');
    } catch (e) {
      print('❌ Error loading URLs from Firebase: $e');
      setState(() {
        _isLoading = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading URLs: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _filterUrls() {
    setState(() {
      _filteredUrls = _allUrls.where((url) {
        final matchesSearch = url.url.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                            url.title.toLowerCase().contains(_searchQuery.toLowerCase());
        
        final matchesFilter = _filterType == 'all' ||
                             (_filterType == 'safe' && !url.isBlocked) ||
                             (_filterType == 'blocked' && url.isBlocked);
        
        return matchesSearch && matchesFilter;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('URL History (${_filteredUrls.length})'),
        backgroundColor: Colors.blue[100],
                actions: [
                  IconButton(
                    icon: Icon(Icons.refresh),
                    onPressed: () {
                      _loadUrlsFromFirebase();
                      setState(() {
                        _searchQuery = '';
                        _filterType = 'all';
                      });
                    },
                  ),
                ],
      ),
      body: Column(
        children: [
          // Search and Filter Bar
          Container(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                // Search Bar
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search URLs...',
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
                                _filterUrls();
                              });
                            },
                          )
                        : null,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                      _filterUrls();
                    });
                  },
                ),
                SizedBox(height: 12),
                // Filter Chips
                Row(
                  children: [
                    _buildFilterChip('All', 'all'),
                    SizedBox(width: 8),
                    _buildFilterChip('Safe', 'safe'),
                    SizedBox(width: 8),
                    _buildFilterChip('Blocked', 'blocked'),
                    Spacer(),
                    // Bulk Actions
                    PopupMenuButton<String>(
                      icon: Icon(Icons.more_vert),
                      onSelected: (value) => _handleBulkAction(value),
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'block_all',
                          child: Row(
                            children: [
                              Icon(Icons.block, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Block All'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'unblock_all',
                          child: Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green),
                              SizedBox(width: 8),
                              Text('Unblock All'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete_all',
                          child: Row(
                            children: [
                              Icon(Icons.delete, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Delete All'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          
                  // URL List
                  Expanded(
                    child: _isLoading
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 16),
                                Text(
                                  'Loading URLs from Firebase...',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          )
                        : _filteredUrls.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.language,
                                      size: 64,
                                      color: Colors.grey[400],
                                    ),
                                    SizedBox(height: 16),
                                    Text(
                                      'No URLs found',
                                      style: TextStyle(
                                        fontSize: 18,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    if (_searchQuery.isNotEmpty || _filterType != 'all')
                                      Text(
                                        'Try adjusting your search or filter',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey[500],
                                        ),
                                      )
                                    else
                                      Text(
                                        'Child has not visited any URLs yet',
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
                                itemCount: _filteredUrls.length,
                                itemBuilder: (context, index) {
                                  final url = _filteredUrls[index];
                                  return UrlListItem(
                                    url: url,
                                    onTap: () => _launchUrl(url.url),
                                    onBlockToggle: (isBlocked) => _toggleUrlBlock(url, isBlocked),
                                    onDelete: () => _deleteUrl(url),
                                  );
                                },
                              ),
                  ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _filterType == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _filterType = value;
          _filterUrls();
        });
      },
      selectedColor: Colors.blue[100],
      checkmarkColor: Colors.blue[700],
    );
  }

  void _handleBulkAction(String action) {
    switch (action) {
      case 'block_all':
        _showBulkActionDialog('Block All URLs', 'Are you sure you want to block all URLs?', () {
          // Implement bulk block
          setState(() {
            for (var url in _filteredUrls) {
              url = url.copyWith(isBlocked: true);
            }
          });
        });
        break;
      case 'unblock_all':
        _showBulkActionDialog('Unblock All URLs', 'Are you sure you want to unblock all URLs?', () {
          // Implement bulk unblock
          setState(() {
            for (var url in _filteredUrls) {
              url = url.copyWith(isBlocked: false);
            }
          });
        });
        break;
      case 'delete_all':
        _showBulkActionDialog('Delete All URLs', 'Are you sure you want to delete all URLs? This action cannot be undone.', () {
          // Implement bulk delete
          setState(() {
            _filteredUrls.clear();
          });
        });
        break;
    }
  }

  void _showBulkActionDialog(String title, String message, VoidCallback onConfirm) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              onConfirm();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text('Confirm'),
          ),
        ],
      ),
    );
  }

  void _toggleUrlBlock(VisitedUrlFirebase url, bool isBlocked) {
    setState(() {
      final index = _filteredUrls.indexOf(url);
      if (index != -1) {
        _filteredUrls[index] = url.copyWith(isBlocked: isBlocked);
      }
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isBlocked ? 'URL blocked' : 'URL unblocked'),
        backgroundColor: isBlocked ? Colors.red : Colors.green,
      ),
    );
  }

  void _deleteUrl(VisitedUrlFirebase url) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete URL'),
        content: Text('Are you sure you want to delete this URL?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              setState(() {
                _filteredUrls.remove(url);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('URL deleted')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not launch URL: $url'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
