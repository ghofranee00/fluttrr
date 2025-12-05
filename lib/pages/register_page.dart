import 'dart:typed_data';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import "package:firebase_auth/firebase_auth.dart";
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'profile_page.dart';
import 'choose_language_page.dart';

// ------------------------------------------------------------
// PASSWORD HASH
// ------------------------------------------------------------
String hashPassword(String password) {
  var bytes = utf8.encode(password);
  var digest = sha256.convert(bytes);
  return digest.toString();
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _auth = FirebaseAuth.instance;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final reasonController = TextEditingController(); // ✅ LEARNING GOAL

  Uint8List? _webImage;
  String selectedLang = "English";
  String selectedLevel = "beginner";

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // PICK IMAGE
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _webImage = bytes;
      });
    }
  }

  // REGISTER NORMAL
  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    if (passwordController.text != confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Passwords do not match"), backgroundColor: Colors.red),
      );
      return;
    }

    try {
      setState(() => _isLoading = true);

      final userCred = await _auth.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      String? imageUrl;
      if (_webImage != null) {
        final ref = FirebaseStorage.instance
            .ref()
            .child('user_images')
            .child('${userCred.user!.uid}.jpg');
        await ref.putData(_webImage!);
        imageUrl = await ref.getDownloadURL();
      }

      String hashedPassword = hashPassword(passwordController.text.trim());

      // ✅ SAUVEGARDER AVEC LEARNING GOAL ET LEVEL
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCred.user!.uid)
          .set({
        'Name': nameController.text.trim(), // ✅ Changé de 'Name' à 'firstName'
        'email': emailController.text.trim(),
        'photoUrl': imageUrl ?? '',
        'language': '',
        'level': selectedLevel, // ✅ Level sauvegardé
        'reason': reasonController.text.trim(), // ✅ Learning Goal
        'role': 'user',
        'points': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'modpass': hashedPassword,
        'configmodpass': true,
        'hasSelectedLanguage': false, // ✅ Important pour la redirection
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("🎉 Account created successfully!"), backgroundColor: Colors.green),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => ChooseLanguagePage()),
      );

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // GOOGLE SIGN-IN
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: '550162301489-scf5soje1puqmc249hdi7tqssucq8gpu.apps.googleusercontent.com',
    scopes: ['email', 'profile'],
  );

  Future<void> _signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return;

      final googleAuth = await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCred = await _auth.signInWithCredential(credential);

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userCred.user!.uid)
          .get();

      if (!userDoc.exists) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userCred.user!.uid)
            .set({
          'Name': userCred.user!.displayName ?? '',
          'email': userCred.user!.email,
          'photoUrl': userCred.user!.photoURL ?? '',
          'language': '',
          'level': 'beginner',
          'reason': '', // ✅ Learning Goal vide
          'points': 0,
          'role': 'user',
          'createdAt': FieldValue.serverTimestamp(),
          'hasSelectedLanguage': false, // ✅ Important
        });
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => ChooseLanguagePage()),
      );

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Google Sign-In failed: $e")),
      );
    }
  }

  // UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF58A700),
      appBar: AppBar(
        backgroundColor: const Color(0xFF58A700),
        elevation: 0,
        title: const Text("Create Account", style: TextStyle(color: Colors.white)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          GestureDetector(
            onTap: _pickImage,
            child: Container(
              padding: const EdgeInsets.all(20),
              child: CircleAvatar(
                radius: 45,
                backgroundColor: Colors.white,
                backgroundImage: _webImage != null ? MemoryImage(_webImage!) : null,
                child: _webImage == null
                    ? const Icon(Icons.person, size: 40, color: Colors.green)
                    : null,
              ),
            ),
          ),

          Expanded(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _textField(nameController, "Name", Icons.person),
                      _textField(emailController, "Email", Icons.email),


                      _passwordField(passwordController, "Password", _obscurePassword,
                              () => setState(() => _obscurePassword = !_obscurePassword)),

                      _passwordField(confirmPasswordController, "Confirm Password",
                          _obscureConfirmPassword,
                              () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword)),
                      _textFieldMultiLine(reasonController, "Learning Goal", Icons.school),

                      const SizedBox(height: 10),
                      const Text("Choose your level:", style: TextStyle(fontSize: 16)),

                      DropdownButton<String>(
                        value: selectedLevel,
                        items: const [
                          DropdownMenuItem(value: "beginner", child: Text("Beginner")),
                          DropdownMenuItem(value: "intermediate", child: Text("Intermediate")),
                          DropdownMenuItem(value: "advanced", child: Text("Advanced")),
                        ],
                        onChanged: (v) => setState(() => selectedLevel = v!),
                      ),

                      const SizedBox(height: 25),

                      _isLoading
                          ? const CircularProgressIndicator()
                          : ElevatedButton(
                        onPressed: _register,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          minimumSize: const Size(double.infinity, 50),
                        ),
                        child: const Text("Create Account",
                            style: TextStyle(color: Colors.white)),
                      ),

                      const SizedBox(height: 20),

                      OutlinedButton.icon(
                        onPressed: _signInWithGoogle,
                        icon: const Icon(Icons.g_mobiledata, size: 30),
                        label: const Text("Sign up with Google"),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // UI HELPERS
  Widget _textField(TextEditingController c, String label, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        validator: (v) => v!.isEmpty ? "Required" : null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Colors.green),
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      ),
    );
  }

  // ✅ NOUVELLE FONCTION POUR LEARNING GOAL (multi-lignes)
  Widget _textFieldMultiLine(TextEditingController c, String label, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        maxLines: 3,
        validator: (v) => v!.isEmpty ? "Required" : null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Colors.green),
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      ),
    );
  }

  Widget _passwordField(
      TextEditingController c, String label, bool obscure, VoidCallback toggle) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        obscureText: obscure,
        validator: (v) => v!.isEmpty ? "Required" : null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.lock, color: Colors.green),
          suffixIcon: IconButton(
            icon: Icon(obscure ? Icons.visibility_off : Icons.visibility,
                color: Colors.grey),
            onPressed: toggle,
          ),
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      ),
    );
  }
}