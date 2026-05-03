import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../config/app_colors.dart';
import '../../../data/models/sub_group_data_models.dart';
import '../../../data/services/sub_group_service.dart';
import '../../../models/sub_group_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/storage_service.dart';
import '../../../widgets/common_widgets.dart';

class ChatTab extends StatefulWidget {
  final SubGroupModel subGroup;
  final bool isAdmin;
  const ChatTab({super.key, required this.subGroup, required this.isAdmin});

  @override
  State<ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends State<ChatTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isSending = false;
  Timer? _typingTimer;

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _typingTimer?.cancel();
    super.dispose();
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

  Future<void> _sendText() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    _textController.clear();
    setState(() => _isSending = true);

    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    await SubGroupService.sendChatMessage(
      subGroupId: widget.subGroup.subGroupId,
      text: text,
      senderName: user.name,
      avatarColor: user.avatarColor,
    );
    if (!mounted) return;
    setState(() => _isSending = false);
    _scrollToBottom();
  }

  Future<void> _sendImage() async {
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked == null) return;
    if (!mounted) return;

    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    setState(() => _isSending = true);
    try {
      final url = await StorageService().uploadImage(
        'chat/${widget.subGroup.subGroupId}/${DateTime.now().millisecondsSinceEpoch}.jpg',
        File(picked.path),
      );
      await SubGroupService.sendChatMessage(
        subGroupId: widget.subGroup.subGroupId,
        text: '',
        senderName: user.name,
        avatarColor: user.avatarColor,
        type: 'image',
        imageUrl: url,
      );
      if (!mounted) return;
      _scrollToBottom();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to send image')),
        );
      }
    }
    if (!mounted) return;
    setState(() => _isSending = false);
  }

  void _onTyping() {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;
    SubGroupService.setTyping(widget.subGroup.subGroupId, user.uid, true);
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(seconds: 3), () {
      SubGroupService.setTyping(widget.subGroup.subGroupId, user.uid, false);
    });
  }

  Future<void> _deleteMessage(String messageId) async {
    final confirm = await showConfirmationDialog(
      context,
      title: 'Delete Message',
      message: 'Are you sure you want to delete this message?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirm) {
      await SubGroupService.deleteChatMessage(
        widget.subGroup.subGroupId,
        messageId,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final currentUser = context.watch<AuthProvider>().currentUser;

    return Column(
      children: [
        Expanded(
          child: StreamBuilder<List<ChatMessage>>(
            stream: SubGroupService.chatStream(widget.subGroup.subGroupId),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: 5,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ShimmerLoader(
                      height: 60,
                      width: i.isEven ? 220 : 180,
                    ),
                  ),
                );
              }

              final messages = snap.data ?? [];

              if (messages.isEmpty) {
                return const EmptyStateWidget(
                  icon: Icons.chat_bubble_outline,
                  title: 'No messages yet',
                  subtitle: 'Be the first to say something!',
                );
              }

              WidgetsBinding.instance
                  .addPostFrameCallback((_) => _scrollToBottom());

              return ListView.builder(
                controller: _scrollController,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                itemCount: messages.length,
                itemBuilder: (context, i) {
                  final msg = messages[i];
                  final isMe = msg.senderId == currentUser?.uid;
                  final showDate =
                      i == 0 || !_isSameDay(messages[i - 1].sentAt, msg.sentAt);

                  return Column(
                    children: [
                      if (showDate) _DateSeparator(date: msg.sentAt),
                      _ChatBubble(
                        message: msg,
                        isMe: isMe,
                        isAdmin: widget.isAdmin,
                        onLongPress: (isMe || widget.isAdmin)
                            ? () => _deleteMessage(msg.messageId)
                            : null,
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),

        // Typing indicator
        StreamBuilder<List<String>>(
          stream: SubGroupService.typingStream(
            widget.subGroup.subGroupId,
            currentUser?.uid ?? '',
          ),
          builder: (context, snap) {
            final typing = snap.data ?? [];
            if (typing.isEmpty) return const SizedBox.shrink();
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              alignment: Alignment.centerLeft,
              child: Text(
                '${typing.length == 1 ? 'Someone' : '${typing.length} people'} is typing...',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
            );
          },
        ),

        // Input bar
        Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 8,
                offset: Offset(0, -2),
              ),
            ],
          ),
          padding: EdgeInsets.only(
            left: 8,
            right: 8,
            top: 8,
            bottom: MediaQuery.of(context).viewInsets.bottom + 8,
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.attach_file,
                    color: AppColors.textSecondary),
                onPressed: _sendImage,
              ),
              Expanded(
                child: TextField(
                  controller: _textController,
                  maxLines: 5,
                  minLines: 1,
                  onChanged: (_) {
                    setState(() {});
                    _onTyping();
                  },
                  decoration: InputDecoration(
                    hintText: 'Type a message...',
                    hintStyle: GoogleFonts.poppins(
                      fontSize: 14,
                      color: AppColors.textHint,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _textController.text.isEmpty
                    ? IconButton(
                        key: const ValueKey('camera'),
                        icon: const Icon(Icons.camera_alt_outlined,
                            color: AppColors.textSecondary),
                        onPressed: () async {
                          final picker = ImagePicker();
                          final picked = await picker.pickImage(
                              source: ImageSource.camera, imageQuality: 70);
                          if (picked != null && mounted) _sendImage();
                        },
                      )
                    : GestureDetector(
                        key: const ValueKey('send'),
                        onTap: _isSending ? null : _sendText,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                          child: _isSending
                              ? const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send,
                                  color: Colors.white, size: 20),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _DateSeparator extends StatelessWidget {
  final DateTime date;
  const _DateSeparator({required this.date});

  String _label() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    if (d == today) return 'Today';
    if (d == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const Expanded(child: Divider(color: AppColors.divider)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _label(),
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const Expanded(child: Divider(color: AppColors.divider)),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMe;
  final bool isAdmin;
  final VoidCallback? onLongPress;

  const _ChatBubble({
    required this.message,
    required this.isMe,
    required this.isAdmin,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    if (message.type == 'announcement') {
      return _AnnouncementBubble(message: message);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            AvatarWidget(
              name: message.senderName,
              color: message.senderAvatarColor,
              size: 28,
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: GestureDetector(
              onLongPress: onLongPress,
              child: Container(
                padding: message.type == 'image'
                    ? EdgeInsets.zero
                    : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isMe ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(18),
                    topRight: const Radius.circular(18),
                    bottomLeft: Radius.circular(isMe ? 18 : 4),
                    bottomRight: Radius.circular(isMe ? 4 : 18),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.shadow,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment:
                      isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    if (!isMe)
                      Text(
                        message.senderName,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(
                            int.parse(
                              '0xFF${message.senderAvatarColor.replaceFirst('#', '')}',
                            ),
                          ),
                        ),
                      ),
                    if (message.type == 'image' && message.imageUrl.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          message.imageUrl,
                          width: 200,
                          height: 200,
                          fit: BoxFit.cover,
                        ),
                      )
                    else
                      Text(
                        message.text,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: isMe ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      _formatTime(message.sentAt),
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: isMe
                            ? Colors.white.withValues(alpha: 0.7)
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isMe) const SizedBox(width: 6),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _AnnouncementBubble extends StatelessWidget {
  final ChatMessage message;
  const _AnnouncementBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.campaign, color: AppColors.accent, size: 16),
              const SizedBox(width: 6),
              Text(
                '📢 ANNOUNCEMENT',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            message.text,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${message.senderName} · ${_formatTime(message.sentAt)}',
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
