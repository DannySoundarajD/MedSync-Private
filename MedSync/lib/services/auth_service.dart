import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<MedSyncUser?> get userData async {
    final user = _auth.currentUser;
    if (user != null) {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        final data = doc.data()!;
        // Auto-migrate: Add accountId if missing for existing users
        if (data['accountId'] == null) {
          await _firestore.collection('users').doc(user.uid).update({
            'accountId': user.uid,
          });
          data['accountId'] = user.uid;
        }
        return MedSyncUser.fromMap(data);
      }
    }
    return null;
  }

  Future<MedSyncUser?> signUp({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    // Add ability to pass extra data
    MedSyncUser? userData,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final newUser = MedSyncUser(
        uid: credential.user!.uid,
        accountId: credential.user!.uid,
        email: email,
        name: name,
        role: role,
        phone: userData?.phone,
        address: userData?.address,
        dob: userData?.dob,
        gender: userData?.gender,
        conditions: userData?.conditions,
        emergencyContact: userData?.emergencyContact,
        whatsappEnabled: userData?.whatsappEnabled,
        degree: userData?.degree,
        specialization: userData?.specialization,
        experience: userData?.experience,
        licenseNo: userData?.licenseNo,
        affiliatedHospitals: userData?.affiliatedHospitals,
        consultationTypes: userData?.consultationTypes,
        availability: userData?.availability,
        regNo: userData?.regNo,
        hospitalType: userData?.hospitalType,
        facilities: userData?.facilities,
        adminInfo: userData?.adminInfo,
        capacity: userData?.capacity,
        website: userData?.website,
        relatedDoctorIds: userData?.relatedDoctorIds,
        isActive: userData?.isActive,
        location: userData?.location,
      );

      await _firestore
          .collection('users')
          .doc(newUser.uid)
          .set(newUser.toMap());
      return newUser;
    } catch (e) {
      debugPrint('AuthService SignUp Error: $e');
      rethrow;
    }
  }

  Future<MedSyncUser?> signIn(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final doc = await _firestore
          .collection('users')
          .doc(credential.user!.uid)
          .get();
      if (doc.exists) {
        return MedSyncUser.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      debugPrint('Error signing in: $e');
      rethrow;
    }
  }

  Future<void> updateUserData(MedSyncUser user) async {
    try {
      await _firestore.collection('users').doc(user.uid).update(user.toMap());
    } catch (e) {
      debugPrint('AuthService Update Error: $e');
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        await _firestore.collection('users').doc(user.uid).update({'isActive': false});
      }
    } catch (e) {
      debugPrint('Error updating isActive on sign out: $e');
    }
    await _auth.signOut();
  }

  Future<List<MedSyncUser>> getAllDoctors() async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: UserRole.doctor.name)
          .get();
      return snapshot.docs
          .map((doc) => MedSyncUser.fromMap(doc.data()))
          .toList();
    } catch (e) {
      debugPrint('AuthService getAllDoctors Error: $e');
      return [];
    }
  }

  Future<List<MedSyncUser>> getAllHospitals() async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: UserRole.hospital.name)
          .get();
      return snapshot.docs
          .map((doc) => MedSyncUser.fromMap(doc.data()))
          .toList();
    } catch (e) {
      debugPrint('AuthService getAllHospitals Error: $e');
      return [];
    }
  }

  Future<void> updateActiveStatus(String uid, bool isActive, {Map<String, dynamic>? location}) async {
    try {
      final data = <String, dynamic>{'isActive': isActive};
      if (location != null) {
        data['location'] = location;
      }
      await _firestore.collection('users').doc(uid).update(data);
    } catch (e) {
      debugPrint('AuthService updateActiveStatus Error: $e');
      rethrow;
    }
  }
}
