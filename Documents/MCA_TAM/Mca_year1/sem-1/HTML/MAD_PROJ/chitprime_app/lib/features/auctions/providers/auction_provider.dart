import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../data/models/auction_model.dart';
import '../../../data/repositories/auction_repository.dart';

class AuctionProvider extends ChangeNotifier {
  final AuctionRepository _repo;
  AuctionModel? _currentAuction;
  final List<BidModel> _bids = [];
  bool _isLoading = false;
  bool _isPlacingBid = false;
  String? _error;

  AuctionProvider(this._repo);

  AuctionModel? get currentAuction => _currentAuction;
  List<BidModel> get bids => _bids;
  bool get isLoading => _isLoading;
  bool get isPlacingBid => _isPlacingBid;
  String? get error => _error;

  Stream<List<AuctionModel>> groupAuctionsStream(String groupId) => _repo.groupAuctionsStream(groupId);
  Stream<List<AuctionModel>> activeAuctionsStream() => _repo.activeAuctionsStream();

  Stream<List<BidModel>> bidsStream(String auctionId) => FirebaseFirestore.instance
      .collection('auctions').doc(auctionId).collection('bids')
      .orderBy('bidTime', descending: true)
      .snapshots().map((s) => s.docs.map(BidModel.fromDoc).toList());

  Future<void> loadAuction(String groupId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _currentAuction = await _repo.getActiveAuction(groupId);
    } catch (e) {
      _error = 'Failed to load auction';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> placeBid({required String auctionId, required String userId, required String userName, required double amount}) async {
    _isPlacingBid = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _repo.placeBid(auctionId: auctionId, userId: userId, userName: userName, amount: amount);
      _isPlacingBid = false;
      notifyListeners();
      return result;
    } catch (e) {
      _error = 'Failed to place bid';
      _isPlacingBid = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> openAuction(String groupId) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _repo.openAuction(groupId);
      await loadAuction(groupId);
    } catch (e) {
      _error = 'Failed to open auction';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String> closeAuctionAndSelectWinner(String auctionId) async {
    _isLoading = true;
    notifyListeners();
    try {
      final payoutId = await _repo.closeAuctionAndSelectWinner(auctionId);
      _isLoading = false;
      notifyListeners();
      return payoutId;
    } catch (e) {
      _error = 'Failed to close auction';
      _isLoading = false;
      notifyListeners();
      return '';
    }
  }

  Future<void> joinLottery(String auctionId) async {
    try {
      await FirebaseFirestore.instance.collection('auctions').doc(auctionId).update({'lotteryParticipants': FieldValue.arrayUnion([FirebaseFirestore.instance.app.options.projectId])});
    } catch (_) {}
  }

  void clearError() { _error = null; notifyListeners(); }
}
