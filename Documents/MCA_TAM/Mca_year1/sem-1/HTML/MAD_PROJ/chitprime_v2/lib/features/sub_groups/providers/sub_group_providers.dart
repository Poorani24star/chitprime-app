import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/sub_group_model.dart';
import '../../../data/models/sub_group_data_models.dart';
import '../../../data/services/sub_group_service.dart';
import '../../auth/providers/auth_provider.dart';

// ── SUB-GROUP STREAMS ──────────────────────────────────────────────────────

final subGroupsProvider =
    StreamProvider.family<List<SubGroupModel>, String>((ref, parentGroupId) {
  return SubGroupService.subGroupsStream(parentGroupId);
});

final subGroupProvider =
    StreamProvider.family<SubGroupModel?, String>((ref, subGroupId) {
  return SubGroupService.subGroupStream(subGroupId);
});

final subGroupMembersProvider =
    StreamProvider.family<List<SubGroupMemberModel>, String>((ref, subGroupId) {
  return SubGroupService.subGroupMembersStream(subGroupId);
});

// ── CHAT ───────────────────────────────────────────────────────────────────

final subGroupChatProvider =
    StreamProvider.family<List<ChatMessage>, String>((ref, subGroupId) {
  return SubGroupService.chatStream(subGroupId);
});

final typingUsersProvider =
    StreamProvider.family<List<String>, String>((ref, subGroupId) {
  final uid = ref.watch(authStateProvider).valueOrNull?.uid ?? '';
  return SubGroupService.typingStream(subGroupId, uid);
});

// ── POLLS ──────────────────────────────────────────────────────────────────

final pollsProvider =
    StreamProvider.family<List<PollModel>, String>((ref, subGroupId) {
  return SubGroupService.pollsStream(subGroupId);
});

// ── FUND REQUESTS ──────────────────────────────────────────────────────────

final fundRequestsProvider =
    StreamProvider.family<List<FundRequestModel>, String>((ref, subGroupId) {
  return SubGroupService.fundRequestsStream(subGroupId);
});

final contributionsProvider = StreamProvider.family<List<SubGroupContribution>,
    ({String subGroupId, String requestId})>((ref, args) {
  return SubGroupService.contributionsStream(args.subGroupId, args.requestId);
});

// ── AUCTIONS ───────────────────────────────────────────────────────────────

final subGroupAuctionsProvider =
    StreamProvider.family<List<SubGroupAuction>, String>((ref, subGroupId) {
  return SubGroupService.auctionsStream(subGroupId);
});

final subGroupBidsProvider = StreamProvider.family<List<BidModel>,
    ({String subGroupId, String auctionId})>((ref, args) {
  return SubGroupService.bidsStream(args.subGroupId, args.auctionId);
});

// ── LOTTERIES ──────────────────────────────────────────────────────────────

final lotteriesProvider =
    StreamProvider.family<List<LotteryModel>, String>((ref, subGroupId) {
  return SubGroupService.lotteriesStream(subGroupId);
});

// ── ANNOUNCEMENTS ──────────────────────────────────────────────────────────

final announcementsProvider =
    StreamProvider.family<List<AnnouncementModel>, String>((ref, subGroupId) {
  return SubGroupService.announcementsStream(subGroupId);
});

// ── NOTIFIERS ──────────────────────────────────────────────────────────────

final subGroupNotifierProvider =
    AsyncNotifierProvider<SubGroupNotifier, void>(SubGroupNotifier.new);

class SubGroupNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<String?> createSubGroup({
    required String parentGroupId,
    required String name,
    required String description,
    required String fundType,
    required double monthlyContribution,
    required int totalMembers,
    required int cycleDuration,
    required int auctionWindowHours,
    required DateTime startDate,
  }) async {
    try {
      return await SubGroupService.createSubGroup(
        parentGroupId: parentGroupId,
        name: name,
        description: description,
        fundType: fundType,
        monthlyContribution: monthlyContribution,
        totalMembers: totalMembers,
        cycleDuration: cycleDuration,
        auctionWindowHours: auctionWindowHours,
        startDate: startDate,
      );
    } catch (_) {
      return null;
    }
  }

  Future<bool> joinSubGroup(
      String subGroupId, String uid, String name, String avatarColor) async {
    try {
      return await SubGroupService.joinSubGroup(
          subGroupId, uid, name, avatarColor);
    } catch (_) {
      return false;
    }
  }

  Future<void> updateStatus(String subGroupId, String status) async {
    await SubGroupService.updateSubGroupStatus(subGroupId, status);
  }
}

final sgChatNotifierProvider =
    AsyncNotifierProvider<SgChatNotifier, void>(SgChatNotifier.new);

class SgChatNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> sendMessage({
    required String subGroupId,
    required String text,
    required String senderName,
    required String avatarColor,
  }) async {
    await SubGroupService.sendChatMessage(
      subGroupId: subGroupId,
      text: text,
      senderName: senderName,
      avatarColor: avatarColor,
    );
  }

  Future<void> deleteMessage(String subGroupId, String messageId) async {
    await SubGroupService.deleteChatMessage(subGroupId, messageId);
  }

  Future<void> setTyping(String subGroupId, String uid, bool isTyping) async {
    await SubGroupService.setTyping(subGroupId, uid, isTyping);
  }
}

final pollNotifierProvider =
    AsyncNotifierProvider<PollNotifier, void>(PollNotifier.new);

class PollNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> createPoll({
    required String subGroupId,
    required String question,
    required List<String> options,
    required DateTime endsAt,
    required String creatorName,
  }) async {
    await SubGroupService.createPoll(
      subGroupId: subGroupId,
      question: question,
      options: options,
      endsAt: endsAt,
      creatorName: creatorName,
    );
  }

  Future<void> vote(
      String subGroupId, String pollId, String optionId, String uid) async {
    await SubGroupService.votePoll(
        subGroupId: subGroupId, pollId: pollId, optionId: optionId, uid: uid);
  }

  Future<void> closePoll(String subGroupId, String pollId) async {
    await SubGroupService.closePoll(subGroupId, pollId);
  }
}

final fundNotifierProvider =
    AsyncNotifierProvider<FundNotifier, void>(FundNotifier.new);

class FundNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> createRequest({
    required String subGroupId,
    required String title,
    required String description,
    required double targetAmount,
    required DateTime deadline,
    required String creatorName,
  }) async {
    await SubGroupService.createFundRequest(
      subGroupId: subGroupId,
      title: title,
      description: description,
      targetAmount: targetAmount,
      deadline: deadline,
      creatorName: creatorName,
    );
  }

  Future<void> vote(String subGroupId, String requestId, bool approve,
      int totalMembers) async {
    await SubGroupService.voteFundRequest(
      subGroupId: subGroupId,
      requestId: requestId,
      approve: approve,
      totalMembers: totalMembers,
    );
  }

  Future<void> contribute({
    required String subGroupId,
    required String requestId,
    required double amount,
    required String method,
    required String userName,
  }) async {
    await SubGroupService.contribute(
      subGroupId: subGroupId,
      requestId: requestId,
      amount: amount,
      method: method,
      userName: userName,
    );
  }
}

final sgAuctionNotifierProvider =
    AsyncNotifierProvider<SgAuctionNotifier, void>(SgAuctionNotifier.new);

class SgAuctionNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<String?> createAuction({
    required String subGroupId,
    required String itemName,
    required String description,
    required double startingBid,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    try {
      return await SubGroupService.createAuction(
        subGroupId: subGroupId,
        itemName: itemName,
        description: description,
        startingBid: startingBid,
        startTime: startTime,
        endTime: endTime,
      );
    } catch (_) {
      return null;
    }
  }

  Future<bool> placeBid({
    required String subGroupId,
    required String auctionId,
    required double amount,
    required String bidderName,
    required String avatarColor,
  }) async {
    return SubGroupService.placeBid(
      subGroupId: subGroupId,
      auctionId: auctionId,
      amount: amount,
      bidderName: bidderName,
      avatarColor: avatarColor,
    );
  }

  Future<void> closeAuction(String subGroupId, String auctionId,
      double commissionRate, double gstRate) async {
    await SubGroupService.closeAuction(
        subGroupId, auctionId, commissionRate, gstRate);
  }
}

final lotteryNotifierProvider =
    AsyncNotifierProvider<LotteryNotifier, void>(LotteryNotifier.new);

class LotteryNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> createLottery({
    required String subGroupId,
    required String title,
    required String prizeDescription,
    required double prizeAmount,
    required DateTime drawTime,
    required String creatorName,
  }) async {
    await SubGroupService.createLottery(
      subGroupId: subGroupId,
      title: title,
      prizeDescription: prizeDescription,
      prizeAmount: prizeAmount,
      drawTime: drawTime,
      creatorName: creatorName,
    );
  }

  Future<void> joinLottery(String subGroupId, String lotteryId, String name,
      String avatarColor) async {
    await SubGroupService.joinLottery(
      subGroupId: subGroupId,
      lotteryId: lotteryId,
      name: name,
      avatarColor: avatarColor,
    );
  }

  Future<void> drawWinner(String subGroupId, String lotteryId) async {
    await SubGroupService.drawLotteryWinner(subGroupId, lotteryId);
  }
}

final announcementNotifierProvider =
    AsyncNotifierProvider<AnnouncementNotifier, void>(AnnouncementNotifier.new);

class AnnouncementNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> post({
    required String subGroupId,
    required String title,
    required String body,
    required String creatorName,
    bool isPinned = false,
  }) async {
    await SubGroupService.postAnnouncement(
      subGroupId: subGroupId,
      title: title,
      body: body,
      creatorName: creatorName,
      isPinned: isPinned,
    );
  }

  Future<void> togglePin(
      String subGroupId, String announcementId, bool isPinned) async {
    await SubGroupService.togglePin(subGroupId, announcementId, isPinned);
  }
}
