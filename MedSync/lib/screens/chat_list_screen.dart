import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/auth_provider.dart' as local_auth;
import '../models/user_model.dart';
import '../services/chat_service.dart';
import 'chat_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final _chatService = ChatService();
  final String _myUid = FirebaseAuth.instance.currentUser?.uid ?? '';

  // Patient Lavender Palette
  static const Color _patientLavenderDeep = Color(0xFF5B3FA0);
  static const Color _patientLavenderMid = Color(0xFF7355B8);
  static const Color _patientLavenderBg = Color(0xFFF3F0FA);
  static const Color _patientTextPrimary = Color(0xFF1E1640);
  static const Color _patientTextSecondary = Color(0xFF4A3D6E);

  // Doctor Blue Palette
  static const Color _doctorPrimaryBlue = Color(0xFF1565C0);
  static const Color _doctorAccentBlue = Color(0xFF1976D2);
  static const Color _doctorDeepSurface = Color(0xFFF0F6FF);
  static const Color _doctorTextPrimary = Color(0xFF0D2137);
  static const Color _doctorTextMuted = Color(0xFF3D5A73);

  String _formatTime(dynamic timestamp) {
    if (timestamp == null) return '';
    DateTime time;
    if (timestamp is Timestamp) {
      time = timestamp.toDate();
    } else if (timestamp is DateTime) {
      time = timestamp;
    } else {
      return '';
    }
    
    final now = DateTime.now();
    final difference = now.difference(time);
    
    if (difference.inDays > 7) {
      return DateFormat('MMM d, y').format(time);
    } else if (difference.inDays > 0) {
      return DateFormat('EEE').format(time);
    } else {
      return DateFormat('h:mm a').format(time);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<local_auth.AuthProvider>(
      builder: (context, auth, child) {
        final currentUser = auth.currentUser;
        final isPatient = currentUser?.role == UserRole.patient;

        final primaryColor = isPatient ? _patientLavenderDeep : _doctorPrimaryBlue;
        final accentColor = isPatient ? _patientLavenderMid : _doctorAccentBlue;
        final bgColor = isPatient ? _patientLavenderBg : _doctorDeepSurface;
        final textPrimary = isPatient ? _patientTextPrimary : _doctorTextPrimary;
        final textSecondary = isPatient ? _patientTextSecondary : _doctorTextMuted;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(100),
            child: Builder(builder: (context) {
              final topPadding = MediaQuery.of(context).padding.top;
              return Container(
                padding: EdgeInsets.only(
                  top: topPadding + 14,
                  bottom: 20,
                  left: 20,
                  right: 20,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isPatient
                        ? [const Color(0xFF3A2070), _patientLavenderDeep, _patientLavenderMid]
                        : [const Color(0xFF0A3880), _doctorPrimaryBlue, _doctorAccentBlue],
                  ),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(32),
                    bottomRight: Radius.circular(32),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 0.32),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                      spreadRadius: -2,
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Icon badge
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.forum_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Title + subtitle
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Chats',
                            style: GoogleFonts.manrope(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isPatient
                                ? 'Messages with your care team'
                                : 'Patient conversations',
                            style: GoogleFonts.manrope(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
          body: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _chatService.getMyChats(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(color: primaryColor),
                );
              }

              final chats = snapshot.data ?? [];
              if (chats.isEmpty) {
                return _buildEmptyState(primaryColor, textSecondary);
              }

              return ListView.builder(
                padding: const EdgeInsets.only(top: 16, left: 16, right: 16, bottom: 120),
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                itemCount: chats.length,
                itemBuilder: (context, index) {
                  final chatData = chats[index];
                  final participants = List<String>.from(chatData['participants'] ?? []);
                  final otherUserId = participants.firstWhere((id) => id != _myUid, orElse: () => '');
                  
                  if (otherUserId.isEmpty) return const SizedBox.shrink();

                  return FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance.collection('users').doc(otherUserId).get(),
                    builder: (context, userSnapshot) {
                      if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
                        return const SizedBox.shrink();
                      }

                      final userData = userSnapshot.data!.data() as Map<String, dynamic>;
                      String otherUserName = userData['name'] ?? 'Unknown';
                      
                      // For patients, ensure doctor name starts with Dr.
                      if (isPatient && !otherUserName.startsWith('Dr')) {
                        otherUserName = 'Dr. $otherUserName';
                      }

                      final lastMessage = chatData['lastMessage'] ?? '';
                      final lastUpdated = chatData['lastUpdated'];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: primaryColor.withValues(alpha: 0.1),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: primaryColor.withValues(alpha: 0.05),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatScreen(
                                  otherUserId: otherUserId,
                                  otherUserName: otherUserName,
                                  myName: currentUser?.name ?? 'User',
                                ),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                // Avatar
                                Container(
                                  width: 54,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [primaryColor, accentColor],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: primaryColor.withValues(alpha: 0.25),
                                        blurRadius: 8,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    otherUserName.isNotEmpty 
                                        ? (otherUserName.startsWith('Dr. ') && otherUserName.length > 4
                                            ? otherUserName.substring(4, 5).toUpperCase() 
                                            : otherUserName[0].toUpperCase())
                                        : 'U',
                                    style: GoogleFonts.manrope(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                // Text content
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              otherUserName,
                                              style: GoogleFonts.manrope(
                                                color: textPrimary,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w800,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            _formatTime(lastUpdated),
                                            style: GoogleFonts.manrope(
                                              color: textSecondary.withValues(alpha: 0.7),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        lastMessage,
                                        style: GoogleFonts.manrope(
                                          color: textSecondary,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(Color primaryColor, Color textSecondary) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chat_bubble_outline_rounded,
              color: primaryColor,
              size: 48,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'No Active Chats',
            style: GoogleFonts.manrope(
              color: primaryColor,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'When you message a patient or doctor,\nit will appear here.',
            textAlign: TextAlign.center,
            style: GoogleFonts.manrope(
              color: textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
