import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

class Scan {
  const Scan({
    required this.id,
    required this.requisitionId,
    required this.reviewId,
    required this.page,
    required this.mimeType,
    required this.dataBase64,
    required this.createdAt,
  });

  static const maxJpegBytes = 400000;

  /// Reserve space below Firestore's 10 MiB wire limit for paths and protobuf
  /// envelopes. Base64 expands each group of three input bytes to four.
  static String? payloadError(
    List<Uint8List> pages,
    String manager,
    String remarks,
  ) {
    final textBytes = utf8.encode(manager).length + utf8.encode(remarks).length;
    if (textBytes > 950000) {
      return 'Shorten the manager name or remarks to fit the review document.';
    }
    var encodedBytes = textBytes;
    var largest = 0;
    for (var i = 0; i < pages.length; i++) {
      final page = pages[i];
      if (page.length > maxJpegBytes ||
          page.length < 4 ||
          page[0] != 255 ||
          page[1] != 216 ||
          page[page.length - 2] != 255 ||
          page.last != 217) {
        return 'Replace page ${i + 1} with a JPEG of 400 KB or less.';
      }
      if (page.length > pages[largest].length) largest = i;
      encodedBytes += ((page.length + 2) ~/ 3) * 4 + 4096;
    }
    if (encodedBytes > 9 * 1024 * 1024 || pages.length > 497) {
      return 'The pages exceed one review batch. Replace or remove pages, starting with page ${largest + 1}.';
    }
    return null;
  }

  final String id;
  final String requisitionId;
  final String reviewId;
  final int page;
  final String mimeType;
  final String dataBase64;
  final Timestamp createdAt;

  factory Scan.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return Scan(
      id: snapshot.id,
      requisitionId: data['requisitionId'] as String,
      reviewId: data['reviewId'] as String,
      page: data['page'] as int,
      mimeType: data['mimeType'] as String,
      dataBase64: data['dataBase64'] as String,
      createdAt: data['createdAt'] as Timestamp,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'requisitionId': requisitionId,
    'reviewId': reviewId,
    'page': page,
    'mimeType': mimeType,
    'dataBase64': dataBase64,
    'createdAt': createdAt,
  };
}
