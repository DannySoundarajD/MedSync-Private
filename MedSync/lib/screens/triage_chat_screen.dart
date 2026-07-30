import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/health_provider.dart';
import '../services/ai_service.dart';
import '../models/patient_model.dart';
import '../theme/app_theme.dart';
import 'doctor_list_screen.dart';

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
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AI Triage Assistant',
          style: TextStyle(
            color: AppTheme.lavLightText,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: AppTheme.lavLightText),
        actions: [
          if (!_isComplete)
            TextButton.icon(
              onPressed: _isLoading ? null : _skipAndAnalyze,
              icon: const Icon(
                Icons.bolt,
                color: AppTheme.lavLightPrimary,
                size: 20,
              ),
              label: const Text(
                'SKIP & ANALYZE',
                style: TextStyle(
                  color: AppTheme.lavLightPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      backgroundColor: AppTheme.lavLightBg,
      body: Column(
        children: [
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
              padding: const EdgeInsets.all(16.0),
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
                    backgroundColor: AppTheme.lavLightPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 5,
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'CONTINUE TO DOCTOR SELECTION',
                          style: TextStyle(fontWeight: FontWeight.bold),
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
          color: isUser ? AppTheme.lavLightPrimary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(isUser ? 20 : 0),
            bottomRight: Radius.circular(isUser ? 0 : 20),
          ),
          border: isUser ? null : Border.all(color: AppTheme.lavLightBorder),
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
          style: TextStyle(
            color: isUser ? Colors.white : AppTheme.lavLightText,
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
          border: Border.all(color: AppTheme.lavLightBorder),
        ),
        child: const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppTheme.lavLightPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppTheme.lavLightBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              style: const TextStyle(color: AppTheme.lavLightText),
              decoration: InputDecoration(
                hintText: 'Type your answer here...',
                hintStyle: TextStyle(color: AppTheme.lavLightTextLow),
                fillColor: AppTheme.lavLightMid.withValues(alpha: 0.05),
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
            backgroundColor: AppTheme.lavLightPrimary,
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
