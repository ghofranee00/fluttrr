import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../widgets/custom_appbar.dart';
import 'choose_language_page.dart';
import '../pages/logout.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final user = FirebaseAuth.instance.currentUser;

  Map<String, dynamic>? userData;
  bool isLoading = true;
  bool isUpdating = false;

  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final reasonController = TextEditingController();

  Uint8List? _webImage;

  @override
  void initState() {
    super.initState();
    fetchUserData();
  }

  // --------------------------------------------------------------------------
  // FETCH USER FIRESTORE
  // --------------------------------------------------------------------------
  Future<void> fetchUserData() async {
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .get();

      if (doc.exists) {
        userData = doc.data();

        nameController.text = userData?['firstName'] ?? '';
        emailController.text = userData?['email'] ?? '';
        reasonController.text = userData?['reason'] ?? '';

        setState(() => isLoading = false);
      }
    } catch (e) {
      debugPrint("Error fetching data: $e");
      setState(() => isLoading = false);
    }
  }

  // --------------------------------------------------------------------------
  // PICK IMAGE
  // --------------------------------------------------------------------------
  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        setState(() => _webImage = bytes);
      }
    } catch (e) {
      _showError("Image selection error: $e");
    }
  }

  // --------------------------------------------------------------------------
  // UPDATE PROFILE
  // --------------------------------------------------------------------------
  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isUpdating = true);

    try {
      String? imageUrl = userData?['photoUrl'];

      if (_webImage != null) {
        final ref = FirebaseStorage.instance
            .ref()
            .child('user_images')
            .child('${user!.uid}.jpg');

        await ref.putData(_webImage!);
        imageUrl = await ref.getDownloadURL();
      }

      await FirebaseFirestore.instance
          .collection("users")
          .doc(user!.uid)
          .update({
        'firstName': nameController.text.trim(),
        'email': emailController.text.trim(),
        'reason': reasonController.text.trim(),
        'photoUrl': imageUrl ?? '',
      });

      _showSuccess("Profile updated!");

      fetchUserData();
    } catch (e) {
      _showError("Error updating profile: $e");
    } finally {
      setState(() => isUpdating = false);
    }
  }

  // --------------------------------------------------------------------------
  // RESET PASSWORD
  // --------------------------------------------------------------------------
  Future<void> _resetPassword() async {
    try {
      await FirebaseAuth.instance
          .sendPasswordResetEmail(email: user!.email!);

      _showSuccess("Password reset email sent.");
    } catch (e) {
      _showError("Error: $e");
    }
  }

  // --------------------------------------------------------------------------
  // LOGOUT - AVEC CONFIRMATION
  // --------------------------------------------------------------------------
  Future<void> _logout() async {
    await AuthUtils.logout(context);
  }

  // --------------------------------------------------------------------------
  // MESSAGES
  // --------------------------------------------------------------------------
  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.green),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  // --------------------------------------------------------------------------
  // LANGUAGE SECTION - AJOUTÉE
  // --------------------------------------------------------------------------
  Widget _buildLanguageSection() {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser!.uid)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const ListTile(
            leading: CircularProgressIndicator(),
            title: Text('Loading...'),
          );
        }

        final userData = snapshot.data?.data() as Map<String, dynamic>?;
        final currentLanguage = userData?['language'] ?? 'Not selected';
        final lastUpdate = userData?['lastLanguageUpdate'] != null
            ? (userData!['lastLanguageUpdate'] as Timestamp).toDate()
            : null;

        return ListTile(
          leading: const Icon(Icons.language, color: Colors.blue),
          title: const Text('Language'),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Current: ${_getLanguageName(currentLanguage)}'),
              if (lastUpdate != null)
                Text(
                  'Last change: ${_formatDate(lastUpdate)}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
            ],
          ),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => ChooseLanguagePage()),
            );
          },
        );
      },
    );
  }
  // --------------------------------------------------------------------------
// DELETE PROFILE - AVEC CONFIRMATION
// --------------------------------------------------------------------------
  Future<void> _deleteProfile() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Profile'),
          content: const Text('Are you sure you want to delete your profile? This action cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text('Delete', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true) {
      try {
        // Supprimer l'image de profil si elle existe
        if (userData?['photoUrl'] != null && userData!['photoUrl'] != "") {
          try {
            final ref = FirebaseStorage.instance
                .ref()
                .child('user_images')
                .child('${user!.uid}.jpg');
            await ref.delete();
          } catch (e) {
            debugPrint("Error deleting profile image: $e");
          }
        }

        // Supprimer les données Firestore
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user!.uid)
            .delete();

        // Supprimer le compte utilisateur
        await user!.delete();

        // Déconnexion et redirection
        await FirebaseAuth.instance.signOut();
        Navigator.pushReplacementNamed(context, '/');

        _showSuccess("Profile deleted successfully!");
      } catch (e) {
        _showError("Error deleting profile: $e");
      }
    }
  }

  String _getLanguageName(String code) {
    switch (code) {
      case 'en': return 'English 🇺🇸';
      case 'fr': return 'French 🇫🇷';
      case 'es': return 'Spanish 🇪🇸';
      case 'de': return 'German 🇩🇪';
      case 'it': return 'Italian 🇮🇹';
      default: return 'Not selected';
    }
  }

  // --------------------------------------------------------------------------
  // LEVEL SECTION - AJOUTÉE
  // --------------------------------------------------------------------------
  Widget _buildLevelSection() {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser!.uid)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const ListTile(
            leading: CircularProgressIndicator(),
            title: Text('Loading...'),
          );
        }

        final userData = snapshot.data?.data() as Map<String, dynamic>?;
        final currentLevel = userData?['level'] ?? 'Not defined';

        return ListTile(
          leading: const Icon(Icons.school, color: Colors.orange),
          title: const Text('Level'),
          subtitle: Text('Current: ${_getLevelName(currentLevel)}'),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          onTap: () {
            _showLevelDialog(currentLevel);
          },
        );
      },
    );
  }

  String _getLevelName(String level) {
    switch (level) {
      case 'beginner': return 'Beginner';
      case 'intermediate': return 'Intermediate';
      case 'advanced': return 'Advanced';
      default: return level;
    }
  }

  void _showLevelDialog(String currentLevel) {
    String selectedLevel = currentLevel;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Level'),
        content: StatefulBuilder(
          builder: (context, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile(
                title: const Text('Beginner'),
                value: 'beginner',
                groupValue: selectedLevel,
                onChanged: (value) => setState(() => selectedLevel = value!),
              ),
              RadioListTile(
                title: const Text('Intermediate'),
                value: 'intermediate',
                groupValue: selectedLevel,
                onChanged: (value) => setState(() => selectedLevel = value!),
              ),
              RadioListTile(
                title: const Text('Advanced'),
                value: 'advanced',
                groupValue: selectedLevel,
                onChanged: (value) => setState(() => selectedLevel = value!),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(user!.uid)
                    .update({'level': selectedLevel});

                Navigator.pop(context);
                fetchUserData();
                _showSuccess('Level updated!');
              } catch (e) {
                _showError('Error: $e');
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  // --------------------------------------------------------------------------
  // UI
  // --------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    if (isLoading || userData == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Colors.green),
        ),
      );
    }

    final points = userData?['points']?.toString() ?? "0";

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: const CustomAppBar(title: "My Profile"),

      body: SingleChildScrollView(
        child: Column(
          children: [
            // ------------------------------------------------------------------
            // HEADER
            // ------------------------------------------------------------------
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF58A700), Color(0xFF4B9E00)],
                ),
              ),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _pickImage,
                    child: CircleAvatar(
                      radius: 55,
                      backgroundColor: Colors.white,
                      backgroundImage: _webImage != null
                          ? MemoryImage(_webImage!)
                          : (userData?['photoUrl'] != ""
                          ? NetworkImage(userData!['photoUrl'])
                          : null),
                      child: _webImage == null &&
                          (userData?['photoUrl'] == null ||
                              userData?['photoUrl'] == "")
                          ? const Icon(Icons.person, size: 45, color: Colors.green)
                          : null,
                    ),
                  ),

                  const SizedBox(height: 20),

                  Text(
                    "${userData!['firstName']} ${userData!['lastName']}",
                    style: const TextStyle(
                      fontSize: 22,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  Text(
                    userData!['email'],
                    style: TextStyle(color: Colors.white.withOpacity(0.9)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ------------------------------------------------------------------
            // STATS
            // ------------------------------------------------------------------
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _buildStatCard(points, "Points", Icons.emoji_events_rounded),
                  const SizedBox(width: 12),
                  _buildStatCard("0", "Day Streak", Icons.local_fire_department),
                  const SizedBox(width: 12),
                  _buildStatCard("0%", "Progress", Icons.trending_up),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // ------------------------------------------------------------------
            // LANGUAGE & LEVEL SECTIONS - AJOUTÉES
            // ------------------------------------------------------------------
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 15,
                    color: Colors.black.withOpacity(0.05),
                  )
                ],
              ),
              child: Column(
                children: [
                  _buildLanguageSection(),
                  const SizedBox(height: 16),
                  _buildLevelSection(),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ------------------------------------------------------------------
            // FORM
            // ------------------------------------------------------------------
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 15,
                    color: Colors.black.withOpacity(0.05),
                  )
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _buildField(nameController, "First Name", Icons.person),
                    _buildField(emailController, "Email", Icons.email),
                    _buildField(reasonController, "Learning Goal", Icons.school,
                        maxLines: 2),

                    const SizedBox(height: 20),

                    // Update
                    ElevatedButton(
                      onPressed: isUpdating ? null : _updateProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      child: isUpdating
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text("Update Profile",
                          style: TextStyle(color: Colors.white)),
                    ),

                    const SizedBox(height: 12),

                    // Reset password
                    TextButton(
                      onPressed: _resetPassword,
                      child: const Text("Reset Password",
                          style: TextStyle(color: Colors.green)),
                    ),

                    const SizedBox(height: 12),

                    // LOGOUT BUTTON - AJOUTÉ
                    TextButton(
                      onPressed: _logout,
                      child: const Text(
                        "Logout",
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                    // DELETE PROFILE - AJOUTÉ
                    TextButton(
                      onPressed: _deleteProfile,
                      child: const Text(
                        "Delete Profile",
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------------------------------
  // HELPERS
  // --------------------------------------------------------------------------
  Widget _buildStatCard(String v, String lbl, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              blurRadius: 8,
              color: Colors.black.withOpacity(0.05),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.green),
            const SizedBox(height: 8),
            Text(v, style: const TextStyle(fontSize: 18)),
            Text(lbl, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildField(
      TextEditingController c,
      String label,
      IconData icon, {
        int maxLines = 1,
      }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: c,
        maxLines: maxLines,
        validator: (v) => v!.isEmpty ? "Required" : null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Colors.green),
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}