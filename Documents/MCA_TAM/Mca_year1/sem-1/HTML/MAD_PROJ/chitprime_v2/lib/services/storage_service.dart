import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadImage(String path, File file) async {
    try {
      final ref = _storage.ref(path);
      await ref.putFile(file);
      return await ref.getDownloadURL();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteImage(String url) async {
    try {
      final ref = _storage.refFromURL(url);
      await ref.delete();
    } catch (e) {
      rethrow;
    }
  }

  Future<String> uploadAuctionImage(String auctionId, File file) =>
      uploadImage('auctions/$auctionId.jpg', file);

  Future<String> uploadGroupCover(String groupId, File file) =>
      uploadImage('groups/$groupId/cover.jpg', file);
}
