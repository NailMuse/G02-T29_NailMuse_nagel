import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../services/ai_service.dart';
import '../../../widgets/switch_role_button.dart';

class _ChatMessage {
  final String text;
  final bool fromUser;

  // null = no feedback yet
  // true = helpful
  // false = not helpful
  bool? helpful;

  _ChatMessage(
    this.text, {
    required this.fromUser,
  });
}

class NailMuseAiScreen extends StatefulWidget {
  const NailMuseAiScreen({super.key});

  @override
  State<NailMuseAiScreen> createState() =>
      _NailMuseAiScreenState();
}

class _NailMuseAiScreenState extends State<NailMuseAiScreen> {
  final TextEditingController _controller =
      TextEditingController();

  final ScrollController _scroll =
      ScrollController();

  final List<_ChatMessage> _messages = [
    _ChatMessage(
      'Hi! Welcome to Nail Muse AI. '
      'I can help you with nail services, prices, '
      'operating hours, deposits, location, and hygiene. '
      'Tap a quick prompt or type your question.',
      fromUser: false,
    ),
  ];

  bool _isLoading = false;

  String? _errorMessage;
  String? _failedQuestion;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // Scroll to the latest message.
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;

      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  // FR-10: Send customer question to Gemini.
  Future<void> _send(
    String text, {
    bool isRetry = false,
  }) async {
    final question = text.trim();

    if (question.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter a question before sending.',
          ),
        ),
      );
      return;
    }

    // Prevent multiple simultaneous requests.
    if (_isLoading) return;

    final aiService = context.read<AiService>();

    setState(() {
      if (!isRetry) {
        _messages.add(
          _ChatMessage(
            question,
            fromUser: true,
          ),
        );
      }

      _isLoading = true;
      _errorMessage = null;
      _failedQuestion = null;
    });

    if (!isRetry) {
      _controller.clear();
    }

    _scrollToBottom();

    try {

      final stopwatch = Stopwatch()..start();

      // Real Gemini API request through AiService.
      final answer = await aiService
          .sendChatMessage(question)
          .timeout(
            const Duration(seconds: 15),
          );

      stopwatch.stop();

      debugPrint(
        'Gemini response time: ${stopwatch.elapsedMilliseconds} ms',
      );

      if (!mounted) return;

      if (answer.trim().isEmpty) {
        throw const AiException(
          'The AI returned an empty response.',
        );
      }

      setState(() {
        _messages.add(
          _ChatMessage(
            answer.trim(),
            fromUser: false,
          ),
        );
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            'Nail Muse AI is currently unavailable. '
            'Please try again.';

        _failedQuestion = question;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        _scrollToBottom();
      }
    }
  }

  // Retry the failed question without duplicating
  // the customer's original message.
  void _retry() {
    final question = _failedQuestion;

    if (question == null || _isLoading) return;

    _send(
      question,
      isRetry: true,
    );
  }

  // FR-AI-04: Collect user feedback.
  void _setFeedback(
    _ChatMessage message,
    bool helpful,
  ) {
    setState(() {
      message.helpful = helpful;
    });
  }

  // Quick prompt chips.
  Widget _chip(String label) {
    return ActionChip(
      label: Text(label),
      backgroundColor: AppColors.skyTint,
      labelStyle: const TextStyle(
        color: AppColors.nightBordeaux,
        fontWeight: FontWeight.w600,
      ),
      onPressed: _isLoading
          ? null
          : () => _send(label),
    );
  }

  // Chat message bubble.
  Widget _bubble(_ChatMessage message) {
    final fromUser = message.fromUser;

    return Align(
      alignment: fromUser
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth:
              MediaQuery.of(context).size.width * 0.8,
        ),
        margin: const EdgeInsets.symmetric(
          vertical: 4,
        ),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: fromUser
              ? AppColors.nightBordeaux
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: fromUser
              ? null
              : Border.all(
                  color: AppColors.border,
                ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: TextStyle(
                color: fromUser
                    ? Colors.white
                    : AppColors.ink,
              ),
            ),

            if (!fromUser) ...[
              const SizedBox(height: 6),

              if (message.helpful == null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Helpful?',
                      style: TextStyle(
                        fontSize: 12,
                      ),
                    ),

                    IconButton(
                      visualDensity:
                          VisualDensity.compact,
                      tooltip: 'Helpful',
                      icon: const Icon(
                        Icons.thumb_up_alt_outlined,
                        size: 18,
                      ),
                      onPressed: () =>
                          _setFeedback(
                        message,
                        true,
                      ),
                    ),

                    IconButton(
                      visualDensity:
                          VisualDensity.compact,
                      tooltip: 'Not helpful',
                      icon: const Icon(
                        Icons.thumb_down_alt_outlined,
                        size: 18,
                      ),
                      onPressed: () =>
                          _setFeedback(
                        message,
                        false,
                      ),
                    ),
                  ],
                )
              else
                const Text(
                  'Thanks for your feedback.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.sage,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  // FR-AI-03: Error message and Retry button.
  Widget _buildErrorSection() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEBEE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.red.shade200,
        ),
      ),
      child: Column(
        children: [
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.red,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 8),

          OutlinedButton.icon(
            onPressed: _retry,
            icon: const Icon(
              Icons.refresh,
            ),
            label: const Text('Retry'),
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor:
                  AppColors.nightBordeaux,
              side: const BorderSide(
                color: AppColors.nightBordeaux,
              ),
              shape: const StadiumBorder(),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivoryMist,

      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppColors.nightBordeaux,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text(
          'Nail Muse AI',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: const [
          SwitchRoleButton(),
        ],
      ),

      body: Column(
        children: [
          // Responsible AI disclaimer.
          Container(
            width: double.infinity,
            color: AppColors.skyTint,
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            child: const Text(
              'AI answers are suggestions only. '
              'Ms. Michelle confirms the final '
              'design and price.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.nightBordeaux,
              ),
            ),
          ),

          // Chat messages.
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              children: [
                ..._messages.map(_bubble),

                // Loading state.
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(
                      child: Column(
                        children: [
                          CircularProgressIndicator(
                            color: AppColors.nightBordeaux,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Nail Muse AI is thinking...',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Error and Retry state.
          if (_errorMessage != null)
            _buildErrorSection(),

          // Quick prompt chips.
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _chip('Prices'),
                _chip('Hours'),
                _chip('Deposit'),
                _chip('Location'),
                _chip('Hygiene'),
              ],
            ),
          ),

          // Chat input.
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    enabled: !_isLoading,
                    textInputAction:
                        TextInputAction.send,
                    onSubmitted: (text) =>
                        _send(text),
                    decoration: InputDecoration(
                      hintText: 'Ask a question',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(24),
                        borderSide:
                            const BorderSide(
                          color: AppColors.border,
                        ),
                      ),
                      contentPadding:
                          const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor:
                        AppColors.nightBordeaux,
                  ),
                  tooltip: 'Send',
                  icon: const Icon(
                    Icons.send,
                  ),
                  onPressed: _isLoading
                      ? null
                      : () => _send(
                            _controller.text,
                          ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}