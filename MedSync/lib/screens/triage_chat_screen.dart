import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/health_provider.dart';
import '../services/ai_service.dart';
import '../models/patient_model.dart';
import 'doctor_list_screen.dart';

import 'package:google_fonts/google_fonts.dart';
class TriageChatScreen extends StatefulWidget {
  final String initialSymptoms;
  final int age;
  final String history;

  const TriageChatScreen({
    super.key,
    required this.initialSymptoms,
    required this.age,
    required this.history,
  });

  @override
  State<TriageChatScreen> createState() => _TriageChatScreenState();
}

class _TriageChatScreenState extends State<TriageChatScreen> {
  final AIService _aiService = AIService();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;
  bool _isComplete = false;
  SymptomAnalysisResult? _finalAnalysis;

  // Patient Lavender Palette (matches PatientProfileScreen and PatientDashboard)
  static const Color _lavenderDeep = Color(0xFF5B3FA0);
  static const Color _lavenderMid = Color(0xFF7355B8);
  static const Color _lavenderLight = Color(0xFFC4B8E3);
  static const Color _lavenderPale = Color(0xFFEDE8F7);
  static const Color _lavenderBg = Color(0xFFF3F0FA);
  static const Color _textPrimary = Color(0xFF1E1640);
  static const Color _textSecondary = Color(0xFF4A3D6E);
  static const Color _textTertiary = Color(0xFF8D80AC);
  static const Color _cardBorder = Color(0xFFDDD5F0);
  static const Color _white = Colors.white;

  @override
  void initState() {
    super.initState();
    _messages.add({
      'role': 'user',
      'content': 'I have these symptoms: ${widget.initialSymptoms}',
    });
    _startTriage();
  }

  Future<void> _startTriage() async {
    setState(() => _isLoading = true);
    final response = await _aiService.getTriageInteraction(
      messages: _messages,
      age: widget.age,
      history: widget.history,
    );
    _handleAIResponse(response);
  }

  void _handleAIResponse(Map<String, dynamic> response) {
    setState(() {
      _isLoading = false;
      if (response['status'] == 'continue') {
        _messages.add({'role': 'assistant', 'content': response['question']});
      } else {
        _isComplete = true;
        _finalAnalysis = SymptomAnalysisResult(
          priority: _parsePriority(response['priority']),
          meaning: response['summary'] ?? '',
          recommendation: response['recommendation'] ?? '',
          suggestion: 'Referral',
          specialization: response['specialization'] ?? 'General Physician',
          triageReport: response['summary'],
        );
        _messages.add({
          'role': 'assistant',
          'content':
              'Triage complete. Based on our conversation, I recommend seeing a ${response['specialization']}. ${response['recommendation']}',
        });
      }
    });
    _scrollToBottom();
  }

  PriorityLevel _parsePriority(String? p) {
    if (p == null) return PriorityLevel.green;
    switch (p.toLowerCase()) {
      case 'red':
        return PriorityLevel.red;
      case 'yellow':
        return PriorityLevel.yellow;
      case 'green':
      default:
        return PriorityLevel.green;
    }
  }

  void _sendMessage() async {
    if (_controller.text.isEmpty || _isLoading || _isComplete) return;

    final text = _controller.text;
    _controller.clear();
    setState(() {
      _messages.add({'role': 'user', 'content': text});
      _isLoading = true;
    });
    _scrollToBottom();

    final response = await _aiService.getTriageInteraction(
      messages: _messages,
      age: widget.age,
      history: widget.history,
    );
    _handleAIResponse(response);
  }

  void _skipAndAnalyze() async {
    if (_isLoading || _isComplete) return;

    setState(() {
      _isLoading = true;
    });
    _scrollToBottom();

    final response = await _aiService.getTriageInteraction(
      messages: _messages,
      age: widget.age,
      history: widget.history,
      forceComplete: true,
    );
    _handleAIResponse(response);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    
    return Scaffold(
      backgroundColor: _lavenderBg,
      body: Column(
        children: [
          // ── Enhanced Sticky Header ──────────────────────────────────────
          Container(
            padding: EdgeInsets.only(
              top: topPadding + 12,
              bottom: 18,
              left: 20,
              right: 20,
            ),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF4A2E8F),
                  Color(0xFF5B3FA0),
                  Color(0xFF7355B8),
                ],
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(28),
                bottomRight: Radius.circular(28),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4A2E8F).withValues(alpha: 0.25),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                // Top Row: Back Button + Title
                Row(
                  children: [
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _white.withValues(alpha: 0.1),
                            width: 1,
                          ),
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: _white,
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: _white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.psychology_rounded,
                                  color: _white,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'AI Triage Assistant',
                                style: GoogleFonts.manrope(
                                  color: _white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'AI-powered symptom analysis & specialist matching',
                            style: GoogleFonts.manrope(
                              color: _white.withValues(alpha: 0.75),
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                // Action Button Row
                if (!_isComplete) ...[
                  const SizedBox(height: 14),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _isLoading ? null : _skipAndAnalyze,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: _white.withValues(alpha: _isLoading ? 0.05 : 0.15),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _white.withValues(alpha: _isLoading ? 0.1 : 0.2),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.bolt_rounded,
                              color: _white.withValues(alpha: _isLoading ? 0.5 : 1.0),
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'SKIP & ANALYZE NOW',
                              style: GoogleFonts.manrope(
                                color: _white.withValues(alpha: _isLoading ? 0.5 : 1.0),
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // ── Chat Content ────────────────────────────────────────────────
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_isLoading ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length) {
                  return _buildLoadingBubble();
                }
                final msg = _messages[index];
                final isUser = msg['role'] == 'user';
                return _buildMessageBubble(msg['content']!, isUser);
              },
            ),
          ),
          if (_isComplete)
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                16 + MediaQuery.of(context).padding.bottom,
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving
                      ? null
                      : () async {
                          debugPrint("DEBUG: Continue button pressed");
                          if (_finalAnalysis == null) {
                            debugPrint("DEBUG: _finalAnalysis is null!");
                            return;
                          }
                          debugPrint(
                            "DEBUG: Final Analysis Specialization: ${_finalAnalysis?.specialization}",
                          );

                          setState(() => _isSaving = true);
                          try {
                            final health = Provider.of<HealthProvider>(
                              context,
                              listen: false,
                            );
                            debugPrint("DEBUG: HealthProvider accessed");

                            // Ensure patient data is loaded if somehow missing in state
                            if (health.currentPatient == null) {
                              debugPrint(
                                "DEBUG: health.currentPatient is null, loading data...",
                              );
                              await health.loadPatientData();
                            }

                            if (health.currentPatient == null) {
                              debugPrint(
                                "DEBUG: health.currentPatient still null after load!",
                              );
                              throw Exception(
                                "Patient record not found. Please try registering again.",
                              );
                            }

                            debugPrint("DEBUG: Saving result to provider...");
                            await health.updateTriageResult(_finalAnalysis!);
                            debugPrint("DEBUG: Save successful");

                            if (!context.mounted) return;
                            debugPrint(
                              "DEBUG: Navigating to DoctorListScreen...",
                            );
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => DoctorListScreen(
                                  isBookingMode: true,
                                  suggestedSpecialization:
                                      _finalAnalysis?.specialization,
                                ),
                              ),
                            );
                          } catch (e, stack) {
                            debugPrint("DEBUG: Error in completion button: $e");
                            debugPrint("DEBUG: StackTrace: $stack");
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error: ${e.toString()}'),
                                ),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _isSaving = false);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _lavenderDeep,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 5,
                    shadowColor: _lavenderDeep.withValues(alpha: 0.35),
                  ),
                  child: _isSaving
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'CONTINUE TO DOCTOR SELECTION',
                          style: GoogleFonts.manrope(fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                ),
              ),
            )
          else
            _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(String text, bool isUser) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(16),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isUser ? _lavenderDeep : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(isUser ? 20 : 0),
            bottomRight: Radius.circular(isUser ? 0 : 20),
          ),
          border: isUser ? null : Border.all(color: _cardBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          text,
          style: GoogleFonts.manrope(
            color: isUser ? Colors.white : _textPrimary,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingBubble() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
          border: Border.all(color: _cardBorder),
        ),
        child: const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: _lavenderDeep,
          ),
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: 16 + bottomPadding,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              style: GoogleFonts.manrope(color: _textPrimary),
              decoration: InputDecoration(
                hintText: 'Type your answer here...',
                hintStyle: GoogleFonts.manrope(color: _textTertiary),
                fillColor: _lavenderPale.withValues(alpha: 0.05),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 12),
          CircleAvatar(
            backgroundColor: _lavenderDeep,
            child: IconButton(
              icon: const Icon(Icons.send_rounded, color: Colors.white),
              onPressed: _sendMessage,
            ),
          ),
        ],
      ),
    );
  }
}




