import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// HIPAA §164.312(b) — Audit Controls
/// Logs every PHI access, modification, or deletion with who/when/what.
class AuditService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static Future<void> log({
    required String action,
    required String resource,
    String? resourceId,
    String? patientId,
    Map<String, dynamic>? extra,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      await _db.collection('audit_logs').add({
        'userId':     user?.uid ?? 'unknown',
        'userEmail':  user?.email ?? 'unknown',
        'action':     action,     // e.g. 'viewed', 'created', 'updated', 'deleted'
        'resource':   resource,   // e.g. 'medical_records', 'slots', 'resources'
        'resourceId': resourceId,
        'patientId':  patientId,
        'timestamp':  FieldValue.serverTimestamp(),
        'extra':      extra ?? {},
      });
    } catch (_) {
      // Audit failures must never crash the app, but should be silent-failed
      // In production, forward to a centralized SIEM / logging service
    }
  }
}
