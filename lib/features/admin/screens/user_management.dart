import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce_eddy/core/models/user_model.dart';
import 'package:ecommerce_eddy/core/utils/admin_check.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:ecommerce_eddy/shared/providers/language_notifier.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({Key? key}) : super(key: key);

  @override
  _UserManagementScreenState createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isAdmin = false;
  bool _isSubAdmin = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _checkAdminStatus();
  }

  Future<void> _checkAdminStatus() async {
    final userRole = await AdminCheck.getCurrentUserRole();
    setState(() {
      _isAdmin = userRole == 'admin';
      _isSubAdmin = userRole == 'sub_admin';
      _loading = false;
    });
  }

  // Loading animation similar to CategoriesScreen
  Widget _buildLoadingScreen(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(localizations?.translate('User Management') ?? 'User Management'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Search bar placeholder
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(10.0),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: 6, // Number of skeleton items
              itemBuilder: (context, index) {
                return _buildUserCardSkeleton();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCardSkeleton() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 8.0),
      elevation: 2.0,
      child: Container(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Skeleton avatar
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 16.0),
            // Skeleton text content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    height: 16,
                    color: Colors.grey[300],
                    margin: const EdgeInsets.only(bottom: 8.0),
                  ),
                  Container(
                    width: 150,
                    height: 14,
                    color: Colors.grey[300],
                    margin: const EdgeInsets.only(bottom: 8.0),
                  ),
                  Container(
                    width: 80,
                    height: 20,
                    color: Colors.grey[300],
                  ),
                ],
              ),
            ),
            // Skeleton menu button
            Container(
              width: 30,
              height: 30,
              color: Colors.grey[300],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final languageNotifier = Provider.of<LanguageNotifier>(context, listen: true);
    
    if (_loading) {
      return _buildLoadingScreen(context);
    }

    if (!_isAdmin && !_isSubAdmin) {
      return Scaffold(
        appBar: AppBar(
          title: Text(localizations?.translate('User Management') ?? 'User Management'),
          backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        ),
        body: Center(
          child: Text(
            localizations?.translate('access_denied_admin') ?? 'Access Denied: Admin privileges required',
            style: const TextStyle(fontSize: 18, color: Colors.red),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations?.translate('user_management') ?? 'User Management'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_isAdmin) // Only show add sub-admin button for full admins
            IconButton(
              icon: const Icon(Icons.person_add),
              onPressed: () => _showAddSubAdminDialog(context),
            ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(context),
          Expanded(
            child: _buildUserList(context),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: localizations?.translate('search_users') ?? 'Search users by name or email...',
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.0),
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                    });
                  },
                )
              : null,
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value.toLowerCase();
          });
        },
      ),
    );
  }

  Widget _buildUserList(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    // Determine which roles to exclude based on current user's role
    List<String> excludedRoles = [];
    
    if (_isSubAdmin) {
      // Sub-admins can't see admins or other sub-admins
      excludedRoles = ['admin', 'sub_admin'];
    } else if (_isAdmin) {
      // Admins can see everyone except other admins
      excludedRoles = ['admin'];
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('${localizations?.translate('error') ?? 'Error'}: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(child: Text(localizations?.translate('no_users_found') ?? 'No users found'));
        }

        // Apply role filter and search filter
        final users = snapshot.data!.docs.where((doc) {
          final user = UserModel.fromDocument(
            doc.id,
            doc.data() as Map<String, dynamic>,
          );
          
          // Exclude users with specified roles
          if (excludedRoles.contains(user.role)) {
            return false;
          }
          
          // Apply search filter
          return user.username.toLowerCase().contains(_searchQuery) ||
              user.email.toLowerCase().contains(_searchQuery);
        }).toList();

        if (users.isEmpty) {
          return Center(child: Text(localizations?.translate('no_matching_users') ?? 'No matching users found'));
        }

        return ListView.builder(
          itemCount: users.length,
          itemBuilder: (context, index) {
            final doc = users[index];
            final user = UserModel.fromDocument(
              doc.id,
              doc.data() as Map<String, dynamic>,
            );

            return _buildUserCard(user, context);
          },
        );
      },
    );
  }

  Widget _buildUserCard(UserModel user, BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      elevation: 2.0,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blueGrey[100],
          backgroundImage: user.profileImageUrl != null
              ? NetworkImage(user.profileImageUrl!)
              : null,
          child: user.profileImageUrl == null
              ? Text(user.username[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white))
              : null,
        ),
        title: Text(
          user.username,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user.email),
            const SizedBox(height: 4.0),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8.0, vertical: 4.0),
                  decoration: BoxDecoration(
                    color: _getRoleColor(user.role),
                    borderRadius: BorderRadius.circular(4.0),
                  ),
                  child: Text(
                    _getRoleDisplayName(user.role, localizations).toUpperCase(),
                    style: TextStyle(
                      color: _getRoleTextColor(user.role),
                      fontSize: 12.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8.0),
                if (user.emailVerified)
                  const Icon(Icons.verified, color: Colors.green, size: 16.0),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) => _handleMenuSelection(value, user, context),
          itemBuilder: (BuildContext context) => _buildMenuItems(user, context),
        ),
        onTap: () => _showUserDetails(user, context),
      ),
    );
  }

  String _getRoleDisplayName(String role, AppLocalizations? localizations) {
    switch (role) {
      case 'admin':
        return localizations?.translate('admin') ?? 'Admin';
      case 'sub_admin':
        return localizations?.translate('sub_admin') ?? 'Sub-Admin';
      default:
        return localizations?.translate('user') ?? 'User';
    }
  }

  List<PopupMenuEntry<String>> _buildMenuItems(UserModel user, BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final items = <PopupMenuEntry<String>>[];
    
    // All users can view details
    items.add(PopupMenuItem(value: 'view', child: Text(localizations?.translate('view_details') ?? 'View Details')));
    
    // Only admins can edit users (sub-admins can't edit)
    if (_isAdmin) {
      items.add(PopupMenuItem(value: 'edit', child: Text(localizations?.translate('edit_user') ?? 'Edit User')));
    }
    
    // Only admins can delete users (sub-admins can't delete)
    if (_isAdmin) {
      items.add(PopupMenuItem(value: 'delete', child: Text(localizations?.translate('delete_user') ?? 'Delete User')));
    }
    
    // Only admins can promote/demote users
    if (_isAdmin) {
      if (user.role == 'user') {
        items.add(PopupMenuItem(value: 'promote', child: Text(localizations?.translate('promote_sub_admin') ?? 'Promote to Sub-Admin')));
      } else if (user.role == 'sub_admin') {
        items.add(PopupMenuItem(value: 'demote', child: Text(localizations?.translate('demote_user') ?? 'Demote to User')));
      }
    }
    
    return items;
  }

  void _handleMenuSelection(String value, UserModel user, BuildContext context) {
    switch (value) {
      case 'view':
        _showUserDetails(user, context);
        break;
      case 'edit':
        _showEditUserDialog(user, context);
        break;
      case 'delete':
        _showDeleteConfirmation(user, context);
        break;
      case 'promote':
        _promoteToSubAdmin(user, context);
        break;
      case 'demote':
        _demoteToUser(user, context);
        break;
    }
  }

  void _showUserDetails(UserModel user, BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('${localizations?.translate('user_details') ?? 'User Details'}: ${user.username}'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDetailRow(localizations?.translate('user_id') ?? 'User ID', user.uid),
                _buildDetailRow(localizations?.translate('username') ?? 'Username', user.username),
                _buildDetailRow(localizations?.translate('email') ?? 'Email', user.email),
                _buildDetailRow(localizations?.translate('role') ?? 'Role', _getRoleDisplayName(user.role, localizations)),
                _buildDetailRow(
                    localizations?.translate('phone') ?? 'Phone', user.phoneNumber ?? localizations?.translate('not_provided') ?? 'Not provided'),
                _buildDetailRow(
                    localizations?.translate('email_verified') ?? 'Email Verified', user.emailVerified ? localizations?.translate('yes') ?? 'Yes' : localizations?.translate('no') ?? 'No'),
                _buildDetailRow(
                    localizations?.translate('loyalty_points') ?? 'Loyalty Points', user.loyaltyPoints.toString()),
                if (user.createdAt != null)
                  _buildDetailRow(
                      localizations?.translate('created') ?? 'Created', user.createdAt!.toLocal().toString()),
                if (user.lastLogin != null)
                  _buildDetailRow(
                      localizations?.translate('last_login') ?? 'Last Login', user.lastLogin!.toLocal().toString()),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(localizations?.translate('close') ?? 'Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  void _showEditUserDialog(UserModel user, BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final TextEditingController usernameController =
        TextEditingController(text: user.username);
    final TextEditingController emailController =
        TextEditingController(text: user.email);
    String selectedRole = user.role;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(localizations?.translate('edit_user') ?? 'Edit User'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: usernameController,
                      decoration:
                          InputDecoration(labelText: localizations?.translate('username') ?? 'Username'),
                    ),
                    TextField(
                      controller: emailController,
                      decoration:
                          InputDecoration(labelText: localizations?.translate('email') ?? 'Email'),
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 16.0),
                    DropdownButtonFormField<String>(
                      value: selectedRole,
                      items: [
                        DropdownMenuItem(value: 'user', child: Text(localizations?.translate('user') ?? 'User')),
                        if (_isAdmin) // Only admins can set sub-admin role
                          DropdownMenuItem(value: 'sub_admin', child: Text(localizations?.translate('sub_admin') ?? 'Sub-Admin')),
                        // REMOVED: Admin option to prevent making users admins
                      ],
                      onChanged: (value) {
                        setState(() {
                          selectedRole = value!;
                        });
                      },
                      decoration:
                          InputDecoration(labelText: localizations?.translate('role') ?? 'Role'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(localizations?.translate('cancel') ?? 'Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => _updateUser(user, usernameController.text,
                      emailController.text, selectedRole, context),
                  child: Text(localizations?.translate('save_changes') ?? 'Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _updateUser(
      UserModel user, String newUsername, String newEmail, String newRole, BuildContext context) async {
    final localizations = AppLocalizations.of(context);
    
    try {
      await _firestore.collection('users').doc(user.uid).update({
        'username': newUsername,
        'email': newEmail,
        'role': newRole,
        'updatedAt': Timestamp.now(),
      });

      Navigator.of(context).pop(); // Close the dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localizations?.translate('user_updated') ?? 'User updated successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${localizations?.translate('error_updating_user') ?? 'Error updating user'}: $e')),
      );
    }
  }

  void _showDeleteConfirmation(UserModel user, BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(localizations?.translate('confirm_delete') ?? 'Confirm Delete'),
          content: Text(
              '${localizations?.translate('confirm_delete_user') ?? 'Are you sure you want to delete'} ${user.username}? ${localizations?.translate('action_cannot_undone') ?? 'This action cannot be undone.'}'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(localizations?.translate('cancel') ?? 'Cancel'),
            ),
            ElevatedButton(
              onPressed: () => _deleteUser(user, context),
              style:
                  ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: Text(localizations?.translate('delete') ?? 'Delete'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteUser(UserModel user, BuildContext context) async {
    final localizations = AppLocalizations.of(context);
    
    Navigator.of(context).pop(); // Close the confirmation dialog

    try {
      await _firestore.collection('users').doc(user.uid).delete();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${user.username} ${localizations?.translate('has_been_deleted') ?? 'has been deleted'}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${localizations?.translate('error_deleting_user') ?? 'Error deleting user'}: $e')),
      );
    }
  }

  void _showAddSubAdminDialog(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final TextEditingController emailController = TextEditingController();
    final TextEditingController usernameController = TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(localizations?.translate('add_sub_admin') ?? 'Add Sub-Admin'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: emailController,
                  decoration: InputDecoration(labelText: localizations?.translate('email') ?? 'Email'),
                  keyboardType: TextInputType.emailAddress,
                ),
                TextField(
                  controller: usernameController,
                  decoration: InputDecoration(labelText: localizations?.translate('username') ?? 'Username'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(localizations?.translate('cancel') ?? 'Cancel'),
            ),
            ElevatedButton(
              onPressed: () => _createSubAdmin(
                emailController.text,
                usernameController.text,
                context,
              ),
              child: Text(localizations?.translate('create') ?? 'Create'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _createSubAdmin(String email, String username, BuildContext context) async {
    final localizations = AppLocalizations.of(context);
    
    if (email.isEmpty || username.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localizations?.translate('fill_all_fields') ?? 'Please fill all fields')),
      );
      return;
    }

    try {
      // Check if user already exists
      final query = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .get();

      if (query.docs.isNotEmpty) {
        // Update existing user to sub-admin (NOT admin)
        await _firestore.collection('users').doc(query.docs.first.id).update({
          'role': 'sub_admin', // Only set to sub_admin, not admin
          'updatedAt': Timestamp.now(),
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$username ${localizations?.translate('is_now_sub_admin') ?? 'is now a sub-admin'}')),
        );
      } else {
        // Create new sub-admin user (NOT admin)
        await _firestore.collection('users').add({
          'username': username,
          'email': email,
          'role': 'sub_admin', // Only set to sub_admin, not admin
          'createdAt': Timestamp.now(),
          'emailVerified': false,
          'loyaltyPoints': 0,
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${localizations?.translate('sub_admin') ?? 'Sub-admin'} $username ${localizations?.translate('created') ?? 'created'}')),
        );
      }

      Navigator.of(context).pop(); // Close the dialog
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${localizations?.translate('error_creating_sub_admin') ?? 'Error creating sub-admin'}: $e')),
      );
    }
  }

  Future<void> _promoteToSubAdmin(UserModel user, BuildContext context) async {
    final localizations = AppLocalizations.of(context);
    
    try {
      // Only promote to sub_admin, not admin
      await _firestore.collection('users').doc(user.uid).update({
        'role': 'sub_admin',
        'updatedAt': Timestamp.now(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${user.username} ${localizations?.translate('promoted_sub_admin') ?? 'promoted to sub-admin'}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${localizations?.translate('error_promoting_user') ?? 'Error promoting user'}: $e')),
      );
    }
  }

  Future<void> _demoteToUser(UserModel user, BuildContext context) async {
    final localizations = AppLocalizations.of(context);
    
    try {
      await _firestore.collection('users').doc(user.uid).update({
        'role': 'user',
        'updatedAt': Timestamp.now(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${user.username} ${localizations?.translate('demoted_user') ?? 'demoted to user'}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${localizations?.translate('error_demoting_user') ?? 'Error demoting user'}: $e')),
      );
    }
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'admin':
        return Colors.red[100]!;
      case 'sub_admin':
        return Colors.orange[100]!;
      default:
        return Colors.blue[100]!;
    }
  }

  Color _getRoleTextColor(String role) {
    switch (role) {
      case 'admin':
        return Colors.red[800]!;
      case 'sub_admin':
        return Colors.orange[800]!;
      default:
        return Colors.blue[800]!;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}