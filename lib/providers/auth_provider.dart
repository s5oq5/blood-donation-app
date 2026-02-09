import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthProvider with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  User? _user;
  bool _isLoading = false;
  String? _userType;
  bool _isInitialized = false;

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;
  String? get userType => _userType;
  bool get isInitialized => _isInitialized;

  AuthProvider() {
    // Set persistence to LOCAL
    _auth.setPersistence(Persistence.LOCAL);
    
    // Listen to auth state changes
    _auth.authStateChanges().listen((User? user) async {
      _user = user;
      if (user != null) {
        try {
          final userDoc = await _firestore.collection('users').doc(user.uid).get();
          _userType = userDoc.data()?['userType'] as String?;
        } catch (e) {
          print('Error fetching user data: $e');
          _userType = null;
        }
      } else {
        _userType = null;
      }
      _isInitialized = true;
      notifyListeners();
    });
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String name,
    required String phone,
    required String userType,
    required DateTime dateOfBirth,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await userCredential.user?.updateDisplayName(name);

      final userData = {
        'name': name,
        'email': email,
        'phone': phone,
        'userType': userType,
        'dateOfBirth': Timestamp.fromDate(dateOfBirth),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _firestore.collection('users').doc(userCredential.user!.uid).set(userData);

      final savedUserDoc = await _firestore.collection('users').doc(userCredential.user!.uid).get();
      if (!savedUserDoc.exists) {
        throw Exception('Failed to save user data to Firestore');
      }

      _user = userCredential.user;
      _userType = userType;

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      print('Error during sign up: $e');
      rethrow;
    }
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final userDoc = await _firestore.collection('users').doc(userCredential.user!.uid).get();
      if (!userDoc.exists) {
        throw Exception('User data not found in Firestore');
      }

      _user = userCredential.user;
      _userType = userDoc.data()?['userType'] as String?;
      if (_userType == null) {
        throw Exception('User type not found in user data');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      print('Error during sign in: $e');
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> createUser({
    required String name,
    required String email,
    required String phone,
    required String address,
    required String role,
    required String bloodType,
    required Timestamp dateOfBirth,
  }) async {
    try {
      // Create user with email and password
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: 'defaultPassword123', // You might want to generate this or require it
      );

      final user = userCredential.user;
      if (user == null) throw Exception('Failed to create user');

      // Store additional user data in Firestore
      await _firestore.collection('users').doc(user.uid).set({
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'role': role,
        'bloodType': bloodType,
        'dateOfBirth': dateOfBirth,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to create user: $e');
    }
  }
} 