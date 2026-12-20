import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:z_speed/core/enums/notification_enums.dart';

class AppNotification extends Equatable {
  final String id;
  final String userId;
  final NotificationType type;
  final String title;
  final String body;
  final String? titleAr;
  final String? bodyAr;
  final String? imageUrl;
  final Map<String, String> data;
  final bool read;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    this.titleAr,
    this.bodyAr,
    this.imageUrl,
    this.data = const {},
    this.read = false,
    required this.createdAt,
  });

  bool get isBroadcastBanner {
    final showFlag = data['showAsBanner']?.toLowerCase();
    if (showFlag == 'true') return true;
    return false;
  }

  factory AppNotification.fromMap(String id, Map<String, dynamic> map) {
    final rawData = map['data'] as Map? ?? {};
    final parsedData = <String, String>{};
    rawData.forEach((k, v) {
      if (k != null && v != null) {
        parsedData[k.toString()] = v.toString();
      }
    });

    final topImageUrl = (map['imageUrl'] as String?)?.trim();
    final dataImageUrl = parsedData['imageUrl']?.trim();
    final resolvedImage = (topImageUrl != null && topImageUrl.isNotEmpty)
        ? topImageUrl
        : ((dataImageUrl != null && dataImageUrl.isNotEmpty)
              ? dataImageUrl
              : null);

    final topTitleAr = (map['titleAr'] as String?)?.trim();
    final dataTitleAr = parsedData['titleAr']?.trim();
    final resolvedTitleAr = (topTitleAr != null && topTitleAr.isNotEmpty)
        ? topTitleAr
        : ((dataTitleAr != null && dataTitleAr.isNotEmpty)
              ? dataTitleAr
              : null);

    final topBodyAr = (map['bodyAr'] as String?)?.trim();
    final dataBodyAr = parsedData['bodyAr']?.trim();
    final resolvedBodyAr = (topBodyAr != null && topBodyAr.isNotEmpty)
        ? topBodyAr
        : ((dataBodyAr != null && dataBodyAr.isNotEmpty) ? dataBodyAr : null);

    return AppNotification(
      id: id,
      userId: map['userId'] as String? ?? '',
      type: NotificationType.fromKey(map['type'] as String? ?? 'general'),
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      titleAr: resolvedTitleAr,
      bodyAr: resolvedBodyAr,
      imageUrl: resolvedImage,
      data: parsedData,
      read: map['read'] as bool? ?? false,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'type': type.key,
      'title': title,
      'body': body,
      'titleAr': ?titleAr,
      'bodyAr': ?bodyAr,
      'imageUrl': ?imageUrl,
      'data': data,
      'read': read,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  AppNotification copyWith({
    String? id,
    String? userId,
    NotificationType? type,
    String? title,
    String? body,
    String? titleAr,
    String? bodyAr,
    String? imageUrl,
    Map<String, String>? data,
    bool? read,
    DateTime? createdAt,
  }) {
    return AppNotification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      titleAr: titleAr ?? this.titleAr,
      bodyAr: bodyAr ?? this.bodyAr,
      imageUrl: imageUrl ?? this.imageUrl,
      data: data ?? this.data,
      read: read ?? this.read,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    userId,
    type,
    title,
    body,
    titleAr,
    bodyAr,
    imageUrl,
    data,
    read,
    createdAt,
  ];
}
