import 'package:flutter/material.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/utils/debouncer.dart';

class MessageInput extends StatefulWidget {
  final void Function(String content) onSend;
  final VoidCallback? onTypingStart;
  final VoidCallback? onTypingStop;
  final VoidCallback? onAttachment;

  const MessageInput({super.key, required this.onSend, this.onTypingStart, this.onTypingStop, this.onAttachment});

  @override
  State<MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends State<MessageInput> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _hasText = false;
  final _typingDebouncer = Debouncer(delay: const Duration(milliseconds: 3000));
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final hasText = _controller.text.trim().isNotEmpty;
      if (hasText != _hasText) setState(() => _hasText = hasText);

      if (hasText && !_isTyping) {
        _isTyping = true;
        widget.onTypingStart?.call();
      }
      _typingDebouncer.run(() {
        if (_isTyping) {
          _isTyping = false;
          widget.onTypingStop?.call();
        }
      });
    });
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSend(text);
    _controller.clear();
    if (_isTyping) {
      _isTyping = false;
      widget.onTypingStop?.call();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _typingDebouncer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, -1))],
      ),
      child: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(icon: const Icon(Icons.attach_file), onPressed: widget.onAttachment ?? () => _showAttachOptions(), color: Colors.grey[600]),
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 120),
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.newline,
                  decoration: InputDecoration(
                    hintText: 'Type a message...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                    filled: true,
                    fillColor: Theme.of(context).brightness == Brightness.dark ? Colors.grey[800] : Colors.grey[100],
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    isDense: true,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            _hasText
                ? CircleAvatar(
                    backgroundColor: AppColors.primary,
                    radius: 22,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white, size: 20),
                      onPressed: _send,
                    ),
                  )
                : IconButton(
                    icon: const Icon(Icons.mic),
                    onPressed: () {
                      // Voice recording future
                    },
                    color: AppColors.primary,
                  ),
          ],
        ),
      ),
    );
  }

  void _showAttachOptions() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _attachOption(Icons.image, 'Image', AppColors.accent, () {
                Navigator.pop(ctx);
              }),
              _attachOption(Icons.videocam, 'Video', AppColors.primary, () {
                Navigator.pop(ctx);
              }),
              _attachOption(Icons.insert_drive_file, 'File', Colors.orange, () {
                Navigator.pop(ctx);
              }),
              _attachOption(Icons.location_on, 'Location', AppColors.error, () {
                Navigator.pop(ctx);
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _attachOption(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            backgroundColor: color,
            radius: 26,
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
