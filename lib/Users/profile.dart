import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Controllers
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _currentPasswordController =
      TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  // State variables
  bool _isLoading = false;
  bool _isEditingUsername = false;
  bool _isChangingPassword = false;
  String? _profileImageUrl;
  String? _username;
  String? _email;
  File? _selectedImage;
  String? _errorMessage;
  String? _successMessage;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadUserProfile() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final user = _auth.currentUser;
      if (user != null) {
        // Load profile data from Firestore
        final profileDoc =
            await _firestore
                .collection('users')
                .doc(user.uid)
                .collection('profile')
                .doc('main')
                .get();

        if (profileDoc.exists) {
          final data = profileDoc.data()!;
          setState(() {
            _username = data['username'] ?? '';
            _email = user.email ?? '';
            _profileImageUrl = data['photoURL'] ?? '';
            _usernameController.text = _username ?? '';
          });
          
          // Verify photo URL was loaded
          if (_profileImageUrl != null && _profileImageUrl!.isNotEmpty) {
            print('Profile photo URL loaded: ${_profileImageUrl!.substring(0, 50)}...');
          }
        } else {
          // Create profile document if it doesn't exist
          await _firestore
              .collection('users')
              .doc(user.uid)
              .collection('profile')
              .doc('main')
              .set({
                'email': user.email ?? '',
                'username': user.displayName ?? user.email?.split('@')[0] ?? 'user',
                'photoURL': '',
                'createdAt': FieldValue.serverTimestamp(),
                'updatedAt': FieldValue.serverTimestamp(),
              });
              
          setState(() {
            _username = user.displayName ?? user.email?.split('@')[0] ?? 'user';
            _email = user.email ?? '';
            _profileImageUrl = '';
            _usernameController.text = _username ?? '';
          });
        }
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading profile: $e';
      });
      print('Error loading user profile: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );

      if (image != null) {
        // Validate file size before processing
        final file = File(image.path);
        final fileSize = await file.length();

        if (fileSize > 1024 * 1024) {
          // 1MB limit
          setState(() {
            _errorMessage =
                'Image size too large. Please select an image smaller than 1MB.';
          });
          return;
        }

        setState(() {
          _selectedImage = file;
        });

        // Automatically upload the image after selection
        await _uploadProfileImage();
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error picking image: $e';
      });
      print('Error picking image: $e');
    }
  }

  Future<void> _uploadProfileImage() async {
    if (_selectedImage == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final user = _auth.currentUser;
      if (user != null) {
        // Convert image to bytes
        final bytes = await _selectedImage!.readAsBytes();

        // Validate image size (max 1MB)
        if (bytes.length > 1024 * 1024) {
          setState(() {
            _errorMessage =
                'Image size too large. Please select an image smaller than 1MB.';
          });
          return;
        }

        // For now, we'll store the image URL in Firestore as base64
        // In a real app, you'd upload to Firebase Storage
        final imageUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';

        // Update profile in Firestore
        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('profile')
            .doc('main')
            .update({
              'photoURL': imageUrl,
              'updatedAt': FieldValue.serverTimestamp(),
            });

        setState(() {
          _profileImageUrl = imageUrl;
          _selectedImage = null;
          _successMessage = 'Profile photo updated successfully!';
        });

        // Clear success message after 3 seconds
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            setState(() {
              _successMessage = null;
            });
          }
        });
      } else {
        setState(() {
          _errorMessage = 'User not authenticated. Please log in again.';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error uploading image: $e';
      });
      print('Error uploading profile image: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _updateUsername() async {
    if (_usernameController.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Username cannot be empty';
      });
      return;
    }

    if (_usernameController.text.trim().length < 3) {
      setState(() {
        _errorMessage = 'Username must be at least 3 characters';
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final user = _auth.currentUser;
      if (user != null) {
        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('profile')
            .doc('main')
            .update({
              'username': _usernameController.text.trim(),
              'updatedAt': FieldValue.serverTimestamp(),
            });

        setState(() {
          _username = _usernameController.text.trim();
          _isEditingUsername = false;
          _successMessage = 'Username updated successfully!';
        });

        // Clear success message after 3 seconds
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            setState(() {
              _successMessage = null;
            });
          }
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error updating username: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _changePassword() async {
    if (_currentPasswordController.text.isEmpty ||
        _newPasswordController.text.isEmpty ||
        _confirmPasswordController.text.isEmpty) {
      setState(() {
        _errorMessage = 'Please fill in all password fields';
      });
      return;
    }

    if (_newPasswordController.text != _confirmPasswordController.text) {
      setState(() {
        _errorMessage = 'New passwords do not match';
      });
      return;
    }

    if (_newPasswordController.text.length < 6) {
      setState(() {
        _errorMessage = 'New password must be at least 6 characters';
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final user = _auth.currentUser;
      if (user != null && user.email != null) {
        // Re-authenticate user before changing password
        final credential = EmailAuthProvider.credential(
          email: user.email!,
          password: _currentPasswordController.text,
        );
        await user.reauthenticateWithCredential(credential);

        // Change password
        await user.updatePassword(_newPasswordController.text);

        setState(() {
          _isChangingPassword = false;
          _currentPasswordController.clear();
          _newPasswordController.clear();
          _confirmPasswordController.clear();
          _successMessage = 'Password changed successfully!';
        });

        // Clear success message after 3 seconds
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            setState(() {
              _successMessage = null;
            });
          }
        });
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        switch (e.code) {
          case 'wrong-password':
            _errorMessage = 'Current password is incorrect';
            break;
          case 'weak-password':
            _errorMessage = 'New password is too weak';
            break;
          default:
            _errorMessage = 'Error changing password: ${e.message}';
        }
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error changing password: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Account'),
          content: const Text(
            'Are you sure you want to delete your account? This action cannot be undone and all your data will be permanently lost.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      setState(() {
        _isLoading = true;
      });

      try {
        final user = _auth.currentUser;
        if (user != null) {
          // Delete user data from Firestore
          await _firestore.collection('users').doc(user.uid).delete();

          // Delete user account
          await user.delete();

          // Navigate to login page
          if (mounted) {
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil('/', (route) => false);
          }
        }
      } catch (e) {
        setState(() {
          _errorMessage = 'Error deleting account: $e';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
      ),
      body:
          _isLoading && _username == null
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
                child: Column(
                  children: [
                    // Profile Header
                    _buildProfileHeader(isSmallScreen),
                    SizedBox(height: isSmallScreen ? 24 : 32),

                    // Messages
                    if (_errorMessage != null)
                      _buildMessageCard(
                        _errorMessage!,
                        Colors.red,
                        isSmallScreen,
                      ),
                    if (_successMessage != null)
                      _buildMessageCard(
                        _successMessage!,
                        Colors.green,
                        isSmallScreen,
                      ),

                    // Profile Sections
                    _buildProfileSection(isSmallScreen),
                    SizedBox(height: isSmallScreen ? 16 : 24),
                    _buildSecuritySection(isSmallScreen),
                    SizedBox(height: isSmallScreen ? 16 : 24),
                    _buildDangerSection(isSmallScreen),
                  ],
                ),
              ),
    );
  }

  Widget _buildProfileHeader(bool isSmallScreen) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: EdgeInsets.all(isSmallScreen ? 20 : 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.primary,
              Theme.of(context).colorScheme.primary.withOpacity(0.8),
            ],
          ),
        ),
        child: Column(
          children: [
            // Profile Image
            Stack(
              children: [
                CircleAvatar(
                  radius: isSmallScreen ? 50 : 60,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  backgroundImage:
                      _selectedImage != null
                          ? FileImage(_selectedImage!)
                          : (_profileImageUrl != null &&
                              _profileImageUrl!.startsWith('data:'))
                          ? MemoryImage(
                            base64Decode(_profileImageUrl!.split(',')[1]),
                          )
                          : null,
                  child:
                      (_selectedImage == null && _profileImageUrl == null)
                          ? Icon(
                            Icons.person,
                            size: isSmallScreen ? 40 : 50,
                            color: Colors.white,
                          )
                          : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.secondary,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: () => _showImagePickerDialog(),
                      icon: const Icon(Icons.camera_alt, color: Colors.white),
                      iconSize: isSmallScreen ? 20 : 24,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: isSmallScreen ? 16 : 20),

            // User Info
            Text(
              _username ?? 'User',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: isSmallScreen ? 20 : 24,
              ),
            ),
            SizedBox(height: isSmallScreen ? 4 : 8),
            Text(
              _email ?? '',
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontSize: isSmallScreen ? 14 : 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageCard(String message, Color color, bool isSmallScreen) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: isSmallScreen ? 12 : 16),
      padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(
            color == Colors.red ? Icons.error : Icons.check_circle,
            color: color,
            size: isSmallScreen ? 20 : 24,
          ),
          SizedBox(width: isSmallScreen ? 8 : 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: color, fontSize: isSmallScreen ? 14 : 16),
            ),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _errorMessage = null;
                _successMessage = null;
              });
            },
            icon: Icon(
              Icons.close,
              color: color,
              size: isSmallScreen ? 18 : 20,
            ),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSection(bool isSmallScreen) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.person,
                  color: Theme.of(context).colorScheme.primary,
                  size: isSmallScreen ? 20 : 24,
                ),
                SizedBox(width: isSmallScreen ? 8 : 12),
                Text(
                  'Profile Information',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: isSmallScreen ? 16 : 18,
                  ),
                ),
              ],
            ),
            SizedBox(height: isSmallScreen ? 16 : 20),

            // Username Field
            Row(
              children: [
                Expanded(
                  child:
                      _isEditingUsername
                          ? TextFormField(
                            controller: _usernameController,
                            decoration: InputDecoration(
                              labelText: 'Username',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          )
                          : Text(
                            'Username: ${_username ?? 'Not set'}',
                            style: TextStyle(fontSize: isSmallScreen ? 14 : 16),
                          ),
                ),
                SizedBox(width: isSmallScreen ? 8 : 12),
                IconButton(
                  onPressed: () {
                    if (_isEditingUsername) {
                      _updateUsername();
                    } else {
                      setState(() {
                        _isEditingUsername = true;
                      });
                    }
                  },
                  icon: Icon(
                    _isEditingUsername ? Icons.save : Icons.edit,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                if (_isEditingUsername)
                  IconButton(
                    onPressed: () {
                      setState(() {
                        _isEditingUsername = false;
                        _usernameController.text = _username ?? '';
                      });
                    },
                    icon: const Icon(Icons.cancel, color: Colors.grey),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecuritySection(bool isSmallScreen) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.security,
                  color: Theme.of(context).colorScheme.secondary,
                  size: isSmallScreen ? 20 : 24,
                ),
                SizedBox(width: isSmallScreen ? 8 : 12),
                Text(
                  'Security',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: isSmallScreen ? 16 : 18,
                  ),
                ),
              ],
            ),
            SizedBox(height: isSmallScreen ? 16 : 20),

            // Change Password Button
            ListTile(
              leading: const Icon(Icons.lock),
              title: const Text('Change Password'),
              subtitle: const Text('Update your account password'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () => _showChangePasswordDialog(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDangerSection(bool isSmallScreen) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.warning,
                  color: Colors.red,
                  size: isSmallScreen ? 20 : 24,
                ),
                SizedBox(width: isSmallScreen ? 8 : 12),
                Text(
                  'Danger Zone',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                    fontSize: isSmallScreen ? 16 : 18,
                  ),
                ),
              ],
            ),
            SizedBox(height: isSmallScreen ? 16 : 20),

            // Delete Account Button
            ListTile(
              leading: const Icon(Icons.delete_forever, color: Colors.red),
              title: const Text(
                'Delete Account',
                style: TextStyle(color: Colors.red),
              ),
              subtitle: const Text(
                'Permanently delete your account and all data',
              ),
              trailing: const Icon(Icons.arrow_forward_ios, color: Colors.red),
              onTap: _deleteAccount,
            ),
          ],
        ),
      ),
    );
  }

  void _showImagePickerDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Choose Photo'),
          content: const Text(
            'Select a photo from your gallery or take a new one',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _pickImage(ImageSource.gallery);
              },
              child: const Text('Gallery'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _pickImage(ImageSource.camera);
              },
              child: const Text('Camera'),
            ),
          ],
        );
      },
    );
  }

  void _showChangePasswordDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Change Password'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _currentPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current Password',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _newPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'New Password',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm New Password',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _currentPasswordController.clear();
                _newPasswordController.clear();
                _confirmPasswordController.clear();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _changePassword();
              },
              child: const Text('Change Password'),
            ),
          ],
        );
      },
    );
  }
}
