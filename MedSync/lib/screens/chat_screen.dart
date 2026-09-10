import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/chat_service.dart';
import '../providers/auth_provider.dart' as local_auth;
import '../models/user_model.dart';

import 'package:google_fonts/google_fonts.dart';
class ChatScreen extends StatefulWidget {
  final String otherUserId;
  final String otherUserName;
  final String myName;

  const ChatScreen({
    super.key,
    required this.otherUserId,
    required this.otherUserName,
    required this.myName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _chatService = ChatService();
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final String _myUid = FirebaseAuth.instance.currentUser?.uid ?? '';

  // Patient Lavender Palette (matches PatientPortal)
  static const Color _patientLavenderDeep = Color(0xFF5B3FA0);
  static const Color _patientLavenderMid = Color(0xFF7355B8);
  static const Color _patientLavenderPale = Color(0xFFEDE8F7);
  static const Color _patientLavenderBg = Color(0xFFF3F0FA);
  static const Color _patientTextPrimary = Color(0xFF1E1640);
  static const Color _patientTextSecondary = Color(0xFF4A3D6E);
  static const Color _patientTextTertiary = Color(0xFF8D80AC);
  static const Color _patientCardBorder = Color(0xFFDDD5F0);
  static const Color _white = Colors.white;

  // Doctor Blue Palette
  static const Color _doctorPrimaryBlue = Color(0xFF1565C0);
  static const Color _doctorAccentBlue = Color(0xFF1976D2);
  static const Color _doctorDeepSurface = Color(0xFFF0F6FF);
  static const Color _doctorTextPrimary = Color(0xFF0D2137);
  static const Color _doctorTextMuted = Color(0xFF3D5A73);
  static const Color _doctorDividerColor = Color(0xFFBBD6F5);

  late Stream<bool> _userOnlineStatusStream;

  @override
  void initState() {
    super.initState();
    _userOnlineStatusStream =
        _chatService.getUserOnlineStatus(widget.otherUserId);
  }

  void _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();
    await _chatService.sendMessage(
      otherUserId: widget.otherUserId,
      senderName: widget.myName,
      text: text,
    );
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _formatDisplayName(String name, bool isPatient) {
    if (isPatient) {
      if (name.startsWith('Dr.') || name.startsWith('Dr ')) {
        return name;
      }
      return 'Dr. $name';
    }
    return name;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<local_auth.AuthProvider>(
      builder: (context, auth, child) {
        final currentUser = auth.currentUser;
        final isPatient = currentUser?.role == UserRole.patient;

        // Visual design tokens based on current user role
        final primaryColor =
            isPatient ? _patientLavenderDeep : _doctorPrimaryBlue;
        final accentColor = isPatient ? _patientLavenderMid : _doctorAccentBlue;
        final bgColor = isPatient ? _patientLavenderBg : _doctorDeepSurface;
        final textPrimary =
            isPatient ? _patientTextPrimary : _doctorTextPrimary;
        final textSecondary =
            isPatient ? _patientTextTertiary : _doctorTextMuted;
        final borderColor =
            isPatient ? _patientCardBorder : _doctorDividerColor;
        final displayName = _formatDisplayName(widget.otherUserName, isPatient);

        return Scaffold(
          backgroundColor: bgColor,
          resizeToAvoidBottomInset: true,
          body: Column(
            children: [
              // ── Custom Gradient Header ─────────────────────────────
              _buildHeader(
                context,
                isPatient: isPatient,
                primaryColor: primaryColor,
                accentColor: accentColor,
                displayName: displayName,
              ),

              // ── Messages View ──────────────────────────────────────
              Expanded(
                child: StreamBuilder<List<ChatMessage>>(
                  stream: _chatService.getMessages(widget.otherUserId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(
                        child: CircularProgressIndicator(
                          color: primaryColor,
                          strokeWidth: 2.5,
                        ),
                      );
                    }
                    final messages = snapshot.data ?? [];
                    if (messages.isEmpty) {
                      return _buildEmptyState(
                        displayName: displayName,
                        isPatient: isPatient,
                        primaryColor: primaryColor,
                        accentColor: accentColor,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      );
                    }
                    return ListView.builder(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message = messages[index];
                        final isMe = message.senderId == _myUid;

                        // Check if we should display a date divider
                        bool showDate = false;
                        if (index == 0) {
                          showDate = true;
                        } else {
                          final prevMessage = messages[index - 1];
                          final prevDate = DateTime(
                            prevMessage.timestamp.year,
                            prevMessage.timestamp.month,
                            prevMessage.timestamp.day,
                          );
                          final curDate = DateTime(
                            message.timestamp.year,
                            message.timestamp.month,
                            message.timestamp.day,
                          );
                          if (prevDate != curDate) {
                            showDate = true;
                          }
                        }

                        return Column(
                          children: [
                            if (showDate)
                              _buildDateBadge(
                                message.timestamp,
                                isPatient: isPatient,
                              ),
                            _buildBubble(
                              message,
                              isMe,
                              primaryColor,
                              accentColor,
                              textPrimary,
                              borderColor,
                              isPatient: isPatient,
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),

              // ── Modern Input Dock ──────────────────────────────────
              _buildMessageInput(
                primaryColor,
                accentColor,
                textSecondary,
                borderColor,
                isPatient: isPatient,
              ),
            ],
          ),
        );
      },
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── HEADER ────────────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildHeader(
    BuildContext context, {
    required bool isPatient,
    required Color primaryColor,
    required Color accentColor,
    required String displayName,
  }) {
    final topPadding = MediaQuery.of(context).padding.top;

    final gradientColors = isPatient
        ? const [
            Color(0xFF4A2E8F),
            Color(0xFF5B3FA0),
            Color(0xFF7355B8),
          ]
        : const [
            Color(0xFF0D47A1),
            Color(0xFF1565C0),
            Color(0xFF1976D2),
          ];

    return Container(
      padding: EdgeInsets.only(
        top: topPadding + 10,
        bottom: 16,
        left: 16,
        right: 16,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          // Back button
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _white.withValues(alpha: 0.12),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: _white,
                size: 16,
              ),
            ),
          ),
          SizedBox(width: 12),

          // User / Doctor Avatar
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _white.withValues(alpha: 0.25),
                width: 1.5,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              widget.otherUserName.isNotEmpty
                  ? widget.otherUserName[0].toUpperCase()
                  : '?',
              style: GoogleFonts.manrope(
                color: _white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          SizedBox(width: 12),

          // Name and active status
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: GoogleFonts.manrope(
                    color: _white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 2),
                StreamBuilder<bool>(
                  stream: _userOnlineStatusStream,
                  builder: (context, snapshot) {
                    final isOnline = snapshot.data ?? false;
                    return Text(
                      isOnline ? 'Active Now' : 'Offline',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        color: _white.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w500,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── DATE BADGE ────────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildDateBadge(DateTime timestamp, {required bool isPatient}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final msgDate = DateTime(timestamp.year, timestamp.month, timestamp.day);

    String label;
    if (msgDate == today) {
      label = 'Today';
    } else if (msgDate == yesterday) {
      label = 'Yesterday';
    } else {
      label = DateFormat('MMM d, yyyy').format(timestamp);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: isPatient
                ? _patientLavenderPale
                : const Color(0xFFE3EEFC),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: GoogleFonts.manrope(
              color: isPatient ? _patientTextSecondary : _doctorTextMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── EMPTY STATE ───────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildEmptyState({
    required String displayName,
    required bool isPatient,
    required Color primaryColor,
    required Color accentColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isPatient ? _patientCardBorder : _doctorDividerColor,
            ),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [accentColor, primaryColor],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.chat_bubble_rounded,
                  color: _white,
                  size: 28,
                ),
              ),
              SizedBox(height: 16),
              Text(
                'Conversation with $displayName',
                style: GoogleFonts.manrope(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                  letterSpacing: -0.2,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Text(
                isPatient
                    ? 'Feel free to consult your doctor regarding symptoms, prescriptions, or treatment plans.'
                    : 'Send a message to your patient to begin clinical communication.',
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  color: textSecondary,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 16),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isPatient
                      ? _patientLavenderPale
                      : const Color(0xFFE8F1FC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Say hello to start the chat 👋',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: primaryColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── MESSAGE BUBBLE ────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildBubble(
    ChatMessage message,
    bool isMe,
    Color primaryColor,
    Color accentColor,
    Color textPrimary,
    Color borderColor, {
    required bool isPatient,
  }) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!isMe) ...[
              Container(
                width: 28,
                height: 28,
                margin: const EdgeInsets.only(right: 6, bottom: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isPatient
                        ? const [Color(0xFF7355B8), Color(0xFF5B3FA0)]
                        : const [Color(0xFF1976D2), Color(0xFF1565C0)],
                  ),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  widget.otherUserName.isNotEmpty
                      ? widget.otherUserName[0].toUpperCase()
                      : '?',
                  style: GoogleFonts.manrope(
                    color: _white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            Flexible(
              child: GestureDetector(
                onLongPress: () {
                  Clipboard.setData(ClipboardData(text: message.text));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Message copied to clipboard'),
                      duration: Duration(seconds: 1),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    gradient: isMe
                        ? LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: isPatient
                                ? const [
                                    Color(0xFF5B3FA0),
                                    Color(0xFF7355B8),
                                  ]
                                : [
                                    primaryColor,
                                    accentColor,
                                  ],
                          )
                        : null,
                    color: isMe ? null : _white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(20),
                      topRight: const Radius.circular(20),
                      bottomLeft: Radius.circular(isMe ? 20 : 4),
                      bottomRight: Radius.circular(isMe ? 4 : 20),
                    ),
                    border: isMe
                        ? null
                        : Border.all(
                            color: borderColor.withValues(alpha: 0.8),
                          ),
                    boxShadow: [
                      BoxShadow(
                        color: isMe
                            ? primaryColor.withValues(alpha: 0.22)
                            : Colors.black.withValues(alpha: 0.04),
                        blurRadius: isMe ? 10 : 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: isMe
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      Text(
                        message.text,
                        style: GoogleFonts.manrope(
                          color: isMe ? _white : textPrimary,
                          fontSize: 14.5,
                          height: 1.42,
                          fontWeight:
                              isMe ? FontWeight.w500 : FontWeight.w400,
                        ),
                      ),
                      SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            DateFormat('hh:mm a').format(message.timestamp),
                            style: GoogleFonts.manrope(
                              fontSize: 10,
                              color: isMe
                                  ? _white.withValues(alpha: 0.75)
                                  : textPrimary.withValues(alpha: 0.45),
                            ),
                          ),
                          if (isMe) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.done_all_rounded,
                              size: 13,
                              color: _white.withValues(alpha: 0.75),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ── INPUT DOCK ────────────────────────────────────────────────────────
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildMessageInput(
    Color primaryColor,
    Color accentColor,
    Color textSecondary,
    Color borderColor, {
    required bool isPatient,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _white,
        border: Border(
          top: BorderSide(
            color: borderColor.withValues(alpha: 0.6),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: isPatient
                      ? _patientLavenderPale.withValues(alpha: 0.5)
                      : const Color(0xFFF3F7FD),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: borderColor.withValues(alpha: 0.7),
                  ),
                ),
                child: TextField(
                  controller: _messageController,
                  style: GoogleFonts.manrope(
                    color: isPatient
                        ? _patientTextPrimary
                        : _doctorTextPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 4,
                  minLines: 1,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => _sendMessage(),
                  decoration: InputDecoration(
                    hintText: isPatient
                        ? 'Message Dr. ${widget.otherUserName}...'
                        : 'Type your message...',
                    hintStyle: GoogleFonts.manrope(
                      color: textSecondary.withValues(alpha: 0.8),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _sendMessage,
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isPatient
                          ? const [
                              Color(0xFF7355B8),
                              Color(0xFF5B3FA0),
                            ]
                          : [
                              accentColor,
                              primaryColor,
                            ],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.send_rounded,
                      color: _white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}




