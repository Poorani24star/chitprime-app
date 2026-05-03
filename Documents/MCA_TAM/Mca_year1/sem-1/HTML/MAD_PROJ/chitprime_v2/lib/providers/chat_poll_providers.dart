import 'package:flutter/foundation.dart';
import '../services/firestore_service.dart';
import '../models/message_poll_fund_models.dart';

class ChatProvider extends ChangeNotifier {
  final FirestoreService _firestore = FirestoreService();

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Stream<List<MessageModel>> messagesStream(String contextId) {
    return _firestore.messagesStream(contextId);
  }

  Future<bool> sendTextMessage(
    String contextId,
    String text,
    dynamic sender,
  ) async {
    try {
      final message = MessageModel(
        messageId: '',
        senderId: sender.uid,
        senderName: sender.name,
        senderAvatarColor: sender.avatarColor,
        text: text,
        imageUrl: '',
        type: 'text',
        isRead: false,
        readByUids: [sender.uid],
        sentAt: DateTime.now(),
      );

      await _firestore.sendMessage(contextId, message);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to send message';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteMessage(String contextId, String messageId) async {
    try {
      await _firestore.deleteMessage(contextId, messageId);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to delete message';
      notifyListeners();
      return false;
    }
  }
}

class PollProvider extends ChangeNotifier {
  final FirestoreService _firestore = FirestoreService();

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Stream<List<PollModel>> pollsStream(String subGroupId) {
    return _firestore.pollsStream(subGroupId);
  }

  Future<bool> createPoll(
    String subGroupId,
    String question,
    List<String> options,
    DateTime endsAt,
    String creatorId,
    String creatorName,
  ) async {
    try {
      setLoading(true);
      _error = null;

      final pollOptions = options
          .asMap()
          .entries
          .map((e) => PollOptionModel(
                optionId: 'opt_${e.key}',
                text: e.value,
                voteCount: 0,
                voterIds: [],
              ))
          .toList();

      final poll = PollModel(
        pollId: '',
        question: question,
        createdBy: creatorId,
        createdByName: creatorName,
        isActive: true,
        totalVotes: 0,
        endsAt: endsAt,
        createdAt: DateTime.now(),
        options: pollOptions,
      );

      await _firestore.createPoll(subGroupId, poll);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to create poll';
      notifyListeners();
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<bool> votePoll(
    String subGroupId,
    String pollId,
    String optionId,
    String uid,
  ) async {
    try {
      await _firestore.votePoll(subGroupId, pollId, optionId, uid);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to vote on poll';
      notifyListeners();
      return false;
    }
  }
}
