import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime timestamp;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.timestamp,
  });

  factory ChatMessage.fromMap(String id, Map<String, dynamic> map) {
    return ChatMessage(
      id: id,
      senderId: map['senderId'] ?? '',
      senderName: map['senderName'] ?? 'Unknown',
      text: map['text'] ?? '',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }
}

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Public getter for firestore
  FirebaseFirestore get firestore => _firestore;

  // Get user's online status stream
  Stream<bool> getUserOnlineStatus(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .snapshots()
        .map((snapshot) {
          if (snapshot.exists) {
            final data = snapshot.data() as Map<String, dynamic>;
            final status = data['status'] as String?;
            return status == 'online' || status == 'Online';
          }
          return false;
        });
  }

  // Chat room ID is always a sorted combination of both user UIDs
  String _getRoomId(String uid1, String uid2) {
    final sorted = [uid1, uid2]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }

  Stream<List<ChatMessage>> getMessages(String otherUserId) {
    final roomId = _getRoomId(_auth.currentUser!.uid, otherUserId);
    return _firestore
        .collection('chats')
        .doc(roomId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => ChatMessage.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  Future<void> sendMessage({
    required String otherUserId,
    required String senderName,
    required String text,
  }) async {
    final roomId = _getRoomId(_auth.currentUser!.uid, otherUserId);
    final message = ChatMessage(
      id: '',
      senderId: _auth.currentUser!.uid,
      senderName: senderName,
      text: text,
      timestamp: DateTime.now(),
    );
    await _firestore
        .collection('chats')
        .doc(roomId)
        .collection('messages')
        .add(message.toMap());

    // Update chat room metadata
    await _firestore.collection('chats').doc(roomId).set({
      'participants': [_auth.currentUser!.uid, otherUserId],
      'lastMessage': text,
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Fetch all doctors for patients to choose from
  Stream<List<Map<String, dynamic>>> getDoctors() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'doctor')
        .snapshots()
        .map(
          (snap) => snap.docs.map((d) {
            final data = d.data();
            data['uid'] = d.id;
            return data;
          }).toList(),
        );
  }

  // Fetch all chats the current user is part of
  Stream<List<Map<String, dynamic>>> getMyChats() {
    final uid = _auth.currentUser!.uid;
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: uid)
        .snapshots()
        .map((snap) {
          final docs = snap.docs.map((d) => d.data()).toList();
          docs.sort((a, b) {
            final aTime = (a['lastUpdated'] as Timestamp?)?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bTime = (b['lastUpdated'] as Timestamp?)?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });
          return docs;
        });
  }

  // Fetch AI chat messages
  Stream<List<ChatMessage>> getAIMessages() {
    final uid = _auth.currentUser!.uid;
    return _firestore
        .collection('patients')
        .doc(uid)
        .collection('ai_chats')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => ChatMessage.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  // Save an AI chat message
  Future<void> saveAIMessage({
    required String senderId,
    required String senderName,
    required String text,
  }) async {
    final uid = _auth.currentUser!.uid;
    final message = {
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
    };
    await _firestore
        .collection('patients')
        .doc(uid)
        .collection('ai_chats')
        .add(message);
  }

  // Fetch all hospitals for discovery/filtering
  Stream<List<Map<String, dynamic>>> getHospitals() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'hospital')
        .snapshots()
        .map(
          (snap) => snap.docs.map((d) {
            final data = d.data();
            data['uid'] = d.id;
            return data;
          }).toList(),
        );
  }
}
