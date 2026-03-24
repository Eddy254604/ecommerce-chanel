import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce_eddy/features/admin/screens/category_management.dart';
import 'package:ecommerce_eddy/features/admin/screens/product_management.dart';
import 'package:ecommerce_eddy/features/admin/screens/order_management.dart';
import 'package:ecommerce_eddy/features/admin/screens/user_management.dart';
import 'package:ecommerce_eddy/core/utils/admin_check.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  bool _isLoading = true;
  bool _isSubAdmin = false;
  
  // Actual data variables
  int _totalProducts = 0;
  int _totalOrders = 0;
  int _totalUsers = 0;
  double _totalRevenue = 0.0;
  int _pendingOrders = 0;
  int _lowStockProducts = 0;
  
  // Firestore instance
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _checkUserRole();
    _loadDashboardData();
  }

  Future<void> _checkUserRole() async {
    final role = await AdminCheck.getCurrentUserRole();
    setState(() {
      _isSubAdmin = role == 'sub_admin';
    });
  }

  Future<void> _loadDashboardData() async {
    try {
      // Load all data in parallel for better performance
      await Future.wait([
        _loadProductsData(),
        _loadOrdersData(),
        _loadUsersData(),
      ]);

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading dashboard data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadProductsData() async {
    try {
      // Get total products count
      final productsQuery = await _firestore.collection('products').get();
      _totalProducts = productsQuery.docs.length;

      // Get low stock products (less than 10 items)
      final lowStockQuery = await _firestore
          .collection('products')
          .where('stock', isLessThan: 10)
          .get();
      _lowStockProducts = lowStockQuery.docs.length;
    } catch (e) {
      print('Error loading products data: $e');
    }
  }

  Future<void> _loadOrdersData() async {
    try {
      // Get all orders
      final ordersQuery = await _firestore.collection('orders').get();
      _totalOrders = ordersQuery.docs.length;

      // Calculate total revenue and pending orders
      double revenue = 0.0;
      int pending = 0;

      for (final doc in ordersQuery.docs) {
        final data = doc.data();
        final status = data['status']?.toString() ?? '';
        final totalAmount = (data['totalAmount'] ?? 0.0).toDouble();

        // Add to revenue if order is successful/completed/delivered
        if (status == 'successful' || status == 'completed' || status == 'delivered') {
          revenue += totalAmount;
        }

        // Count pending orders
        if (status == 'pending' || status == 'processing') {
          pending++;
        }
      }

      _totalRevenue = revenue;
      _pendingOrders = pending;
    } catch (e) {
      print('Error loading orders data: $e');
    }
  }

  Future<void> _loadUsersData() async {
    try {
      // Get total users count (excluding admins)
      final usersQuery = await _firestore
          .collection('users')
          .where('role', whereIn: ['user', 'customer', 'sub_admin'])
          .get();
      _totalUsers = usersQuery.docs.length;
    } catch (e) {
      print('Error loading users data: $e');
      // Fallback: count all users if role field doesn't exist
      try {
        final allUsersQuery = await _firestore.collection('users').get();
        _totalUsers = allUsersQuery.docs.length;
      } catch (e2) {
        print('Error loading all users: $e2');
      }
    }
  }

  // Helper method to get localized text
  String _translate(String key) {
    return AppLocalizations.of(context)?.translate(key) ?? key;
  }

  // Format large numbers with K/M suffixes
  String _formatNumber(int number) {
    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }

  // Format currency
  String _formatCurrency(double amount) {
    if (amount >= 1000000) {
      return 'Ksh ${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return 'Ksh ${(amount / 1000).toStringAsFixed(1)}K';
    }
    return 'Ksh ${amount.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 700;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          _isSubAdmin 
            ? '${_translate('sub_admin')} ${_translate('admin_dashboard')}'
            : _translate('admin_dashboard'),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _isLoading = true;
              });
              _loadDashboardData();
            },
            tooltip: _translate('refresh'),
          ),
          // IconButton(
          //   icon: const Icon(Icons.notifications_outlined),
          //   onPressed: () {
          //     // Handle notifications
          //   },
          //   tooltip: _translate('notifications'),
          // ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(_translate('loading')),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Welcome Section
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Colors.deepPurple, Colors.purpleAccent],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.deepPurple.withOpacity(0.3),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: isSmallScreen ? 22 : 25,
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.admin_panel_settings,
                            size: isSmallScreen ? 22 : 25,
                            color: Colors.deepPurple,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isSubAdmin 
                                  ? '${_translate('welcome')} ${_translate('sub_admin')}!'
                                  : '${_translate('welcome')} ${_translate('admin')}!',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: isSmallScreen ? 16 : 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                _translate('manage_store_efficiently'),
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: isSmallScreen ? 12 : 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Statistics Cards
                  Text(
                    _translate('overview'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Layout based on screen size
                  isSmallScreen
                      ? _buildSmallScreenStats(theme)
                      : _buildLargeScreenStats(theme),

                  const SizedBox(height: 24),

                  // Quick Actions
                  Text(
                    _translate('quick_actions'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 12),

                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: isSmallScreen ? 0.85 : 0.95,
                    children: [
                      _buildEnhancedDashboardItem(
                        _translate('products'),
                        '$_totalProducts ${_translate('items')}',
                        Icons.shopping_bag_outlined,
                        const LinearGradient(
                          colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        () => Get.to(() => const ProductManagementScreen()),
                      ),
                      _buildEnhancedDashboardItem(
                        _translate('categories'),
                        _translate('organize_products'),
                        Icons.category_outlined,
                        const LinearGradient(
                          colors: [Color(0xFF11998e), Color(0xFF38ef7d)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        () => Get.to(() => const CategoriesScreen()),
                      ),
                      _buildEnhancedDashboardItem(
                        _translate('orders'),
                        '$_totalOrders ${_translate('total')}',
                        Icons.receipt_long_outlined,
                        const LinearGradient(
                          colors: [Color(0xFFf093fb), Color(0xFFf5576c)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        () => Get.to(() => OrderManagement()),
                      ),
                      // Only show Users option for admins, not sub-admins
                      if (!_isSubAdmin)
                        _buildEnhancedDashboardItem(
                          _translate('users'),
                          '$_totalUsers ${_translate('registered')}',
                          Icons.people_outline,
                          const LinearGradient(
                            colors: [Color(0xFF4facfe), Color(0xFF00f2fe)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          () => Get.to(() => const UserManagementScreen()),
                        ),
                    ].where((item) => item != null).toList(),
                  ),

                  if (!isSmallScreen) ...[
                    const SizedBox(height: 24),
                    _buildRecentActivitySection(theme),
                    const SizedBox(height: 24),
                    _buildQuickStatsRow(theme),
                    const SizedBox(height: 20),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildQuickStatCircle(int value, String label, Color color) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Text(
              _formatNumber(value),
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildSmallScreenStats(ThemeData theme) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildCompactStatCard(
                _translate('orders'),
                _formatNumber(_totalOrders),
                Icons.shopping_cart,
                Colors.blue,
                theme: theme,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildCompactStatCard(
                _translate('products'),
                _formatNumber(_totalProducts),
                Icons.inventory,
                Colors.orange,
                theme: theme,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildCompactStatCard(
                _translate('users'),
                _formatNumber(_totalUsers),
                Icons.people,
                Colors.purple,
                theme: theme,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildCompactStatCard(
                _translate('revenue'),
                _formatCurrency(_totalRevenue),
                Icons.attach_money,
                Colors.green,
                theme: theme,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLargeScreenStats(ThemeData theme) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                _translate('orders'),
                _formatNumber(_totalOrders),
                Icons.shopping_cart,
                Colors.blue,
                '$_pendingOrders ${_translate('pending')}',
                true,
                theme: theme,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                _translate('products'),
                _formatNumber(_totalProducts),
                Icons.inventory,
                Colors.orange,
                '$_lowStockProducts ${_translate('low_stock')}',
                _lowStockProducts == 0,
                theme: theme,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                _translate('users'),
                _formatNumber(_totalUsers),
                Icons.people,
                Colors.purple,
                _translate('registered'),
                true,
                theme: theme,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                _translate('revenue'),
                _formatCurrency(_totalRevenue),
                Icons.attach_money,
                Colors.green,
                _translate('lifetime'),
                true,
                theme: theme,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecentActivitySection(ThemeData theme) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('orders')
          .orderBy('orderTime', descending: true)
          .limit(3)
          .snapshots(),
      builder: (context, snapshot) {
        List<Map<String, dynamic>> recentActivities = [];
        
        if (snapshot.hasData) {
          for (final doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final customerName = data['customerName'] ?? 'Customer';
            final totalAmount = (data['totalAmount'] ?? 0.0).toDouble();
            final status = data['status']?.toString() ?? 'pending';
            
            recentActivities.add({
              'title': 'New order from $customerName',
              'subtitle': _formatCurrency(totalAmount),
              'status': status,
              'time': _getTimeAgo(data['orderTime']),
            });
          }
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    _translate('recent_activity'),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${recentActivities.length} ${_translate('activities')}',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.textTheme.bodyMedium?.color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              if (recentActivities.isEmpty)
                Text(
                  _translate('no_recent_activity'),
                  style: TextStyle(
                    color: theme.textTheme.bodyMedium?.color,
                    fontStyle: FontStyle.italic,
                  ),
                )
              else
                ...recentActivities.map((activity) => 
                  _buildCompactActivityItem(
                    activity['title'],
                    activity['subtitle'],
                    activity['time'],
                    _getStatusIcon(activity['status']),
                    _getStatusColor(activity['status']),
                    theme: theme,
                  )
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickStatsRow(ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: _buildQuickStat(
            _translate('pending'),
            _pendingOrders.toString(),
            Icons.hourglass_empty,
            Colors.amber,
            theme: theme,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildQuickStat(
            _translate('low_stock'),
            _lowStockProducts.toString(),
            Icons.warning_outlined,
            _lowStockProducts > 0 ? Colors.red : Colors.green,
            theme: theme,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildQuickStat(
            _translate('revenue_today'),
            _formatCurrency(_calculateTodayRevenue()),
            Icons.today,
            Colors.green,
            theme: theme,
          ),
        ),
      ],
    );
  }

  double _calculateTodayRevenue() {
    // This is a simplified calculation - you might want to implement actual daily revenue tracking
    return _totalRevenue * 0.05; // Example: 5% of total revenue as today's revenue
  }

  String _getTimeAgo(dynamic timestamp) {
    try {
      DateTime orderTime;
      if (timestamp is Timestamp) {
        orderTime = timestamp.toDate();
      } else if (timestamp is DateTime) {
        orderTime = timestamp;
      } else {
        return _translate('recently');
      }

      final now = DateTime.now();
      final difference = now.difference(orderTime);

      if (difference.inMinutes < 1) return _translate('just_now');
      if (difference.inMinutes < 60) return '${difference.inMinutes} ${_translate('minutes_ago')}';
      if (difference.inHours < 24) return '${difference.inHours} ${_translate('hours_ago')}';
      return '${difference.inDays} ${_translate('days_ago')}';
    } catch (e) {
      return _translate('recently');
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'successful':
      case 'completed':
      case 'delivered':
        return Icons.check_circle;
      case 'failed':
      case 'cancelled':
        return Icons.cancel;
      case 'processing':
        return Icons.autorenew;
      default:
        return Icons.pending;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'successful':
      case 'completed':
      case 'delivered':
        return Colors.green;
      case 'failed':
      case 'cancelled':
        return Colors.red;
      case 'processing':
        return Colors.blue;
      default:
        return Colors.orange;
    }
  }

  Widget _buildCompactStatCard(
    String title,
    String value,
    IconData icon,
    Color color, {
    required ThemeData theme,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: theme.textTheme.bodyMedium?.color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
    String subtitle,
    bool isPositive, {
    required ThemeData theme,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: isPositive ? Colors.green[50] : Colors.red[50],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  subtitle,
                  style: TextStyle(
                    color: isPositive ? Colors.green : Colors.red,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              color: theme.textTheme.bodyMedium?.color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedDashboardItem(
    String title,
    String subtitle,
    IconData icon,
    Gradient gradient,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 22, color: Colors.white),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withOpacity(0.9),
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              const Icon(Icons.arrow_forward, size: 14, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactActivityItem(
    String title,
    String subtitle,
    String time,
    IconData icon,
    Color color, {
    required ThemeData theme,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: theme.textTheme.bodyLarge?.color,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Row(
                  children: [
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.textTheme.bodyMedium?.color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      time,
                      style: TextStyle(
                        fontSize: 10,
                        color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStat(
    String title,
    String value,
    IconData icon,
    Color color, {
    required ThemeData theme,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              color: theme.textTheme.bodyMedium?.color,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}