import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/chat_provider.dart';

class GroupChatScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  const GroupChatScreen({super.key, required this.groupId, required this.groupName});
  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final _msgCtrl = TextEditingController();
  final _scroll = ScrollController();
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _msgCtrl.addListener(() => setState(() => _hasText = _msgCtrl.text.trim().isNotEmpty));
  }

  @override
  void dispose() { _msgCtrl.dispose(); _scroll.dispose(); super.dispose(); }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    final user = context.read<AuthProvider>().user;
    if (user == null) return;
    _msgCtrl.clear();
    await context.read<ChatProvider>().sendMessage(groupId: widget.groupId, text: text, senderName: user.fullName);
    await Future.delayed(const Duration(milliseconds: 100));
    if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final myUid = context.watch<AuthProvider>().user?.userId ?? '';
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.pop()),
        title: Row(children: [
          CircleAvatar(radius: 18, backgroundColor: AppColors.primary.withValues(alpha: 0.15), child: Text(AppUtils.getInitials(widget.groupName), style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w700))),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.groupName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            const Text('Group Chat', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ]),
        ]),
        actions: [
          IconButton(icon: const Icon(Icons.info_outline_rounded), onPressed: () {}),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: StreamBuilder<List<ChatMessage>>(
            stream: context.read<ChatProvider>().messagesStream(widget.groupId),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              final messages = snap.data ?? [];
              if (messages.isEmpty) return const AppEmptyState(icon: Icons.chat_bubble_outline_rounded, title: 'No messages yet', subtitle: 'Start the conversation!');
              WidgetsBinding.instance.addPostFrameCallback((_) { if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent); });
              return ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                itemCount: messages.length,
                itemBuilder: (_, i) {
                  final m = messages[i];
                  final isMe = m.senderId == myUid;
                  final showDate = i == 0 || !_isSameDay(messages[i - 1].sentAt, m.sentAt);
                  return Column(children: [
                    if (showDate) _dateSeparator(m.sentAt),
                    _buildBubble(m, isMe),
                  ]);
                },
              );
            },
          ),
        ),
        // Input bar
        Container(
          padding: EdgeInsets.fromLTRB(12, 8, 12, MediaQuery.of(context).viewInsets.bottom + 8),
          decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, -2))]),
          child: Row(children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(color: AppColors.inputFill, borderRadius: BorderRadius.circular(24)),
                child: TextField(
                  controller: _msgCtrl,
                  maxLines: 4,
                  minLines: 1,
                  decoration: const InputDecoration(hintText: 'Type a message...', contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10), border: InputBorder.none, filled: false),
                  onSubmitted: (_) => _send(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _hasText
                ? GestureDetector(
                    key: const ValueKey('send'),
                    onTap: _send,
                    child: Container(width: 44, height: 44, decoration: const BoxDecoration(gradient: AppColors.primaryGradient, shape: BoxShape.circle), child: const Icon(Icons.send_rounded, color: Colors.white, size: 20)),
                  )
                : Container(key: const ValueKey('mic'), width: 44, height: 44, decoration: BoxDecoration(color: AppColors.inputFill, shape: BoxShape.circle), child: const Icon(Icons.mic_rounded, color: AppColors.textSecondary, size: 22)),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _buildBubble(ChatMessage m, bool isMe) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            CircleAvatar(radius: 14, backgroundColor: AppColors.primary.withValues(alpha: 0.15), child: Text(AppUtils.getInitials(m.senderName), style: const TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.w700))),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isMe ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18), topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isMe ? 18 : 4), bottomRight: Radius.circular(isMe ? 4 : 18),
                ),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 6, offset: const Offset(0, 2))],
              ),
              child: Column(crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
                if (!isMe) Text(m.senderName, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary)),
                Text(m.text, style: TextStyle(fontSize: 14, color: isMe ? Colors.white : AppColors.textPrimary)),
                const SizedBox(height: 3),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(AppUtils.formatTime(m.sentAt), style: TextStyle(fontSize: 10, color: isMe ? Colors.white60 : AppColors.textSecondary)),
                  if (isMe) ...[const SizedBox(width: 4), Icon(m.isRead ? Icons.done_all_rounded : Icons.done_rounded, size: 14, color: m.isRead ? Colors.lightBlueAccent : Colors.white60)],
                ]),
              ]),
            ),
          ),
          if (isMe) const SizedBox(width: 6),
        ],
      ),
    );
  }

  Widget _dateSeparator(DateTime date) {
    final now = DateTime.now();
    String label;
    if (_isSameDay(date, now)) {
      label = 'Today';
    } else if (_isSameDay(date, now.subtract(const Duration(days: 1)))) label = 'Yesterday';
    else label = AppUtils.formatDate(date);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        const Expanded(child: Divider()),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500))),
        const Expanded(child: Divider()),
      ]),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}
