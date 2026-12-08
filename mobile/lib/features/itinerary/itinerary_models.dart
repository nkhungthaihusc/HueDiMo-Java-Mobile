class ItineraryStop {
  const ItineraryStop({
    required this.placeId,
    this.placeName,
    this.reason,
    this.estimatedCost = 0,
  });

  factory ItineraryStop.fromJson(Map<String, dynamic> json) {
    return ItineraryStop(
      placeId: (json['placeId'] ?? json['place_id'] ?? '').toString(),
      placeName: (json['placeName'] ?? json['name']) as String?,
      reason: (json['reason'] ?? json['notes']) as String?,
      estimatedCost:
          (json['estimatedCost'] ?? json['estimated_cost'] as num?)?.toDouble() ??
              (json['estimatedCost'] is num
                  ? (json['estimatedCost'] as num).toDouble()
                  : 0),
    );
  }

  Map<String, dynamic> toJson() => {
        'placeId': placeId,
        if (placeName != null) 'placeName': placeName,
        if (reason != null && reason!.isNotEmpty) 'reason': reason,
        'estimatedCost': estimatedCost,
      };

  final String placeId;
  final String? placeName;
  final String? reason;
  final double estimatedCost;
}

class ItineraryDay {
  const ItineraryDay({
    required this.date,
    required this.title,
    required this.places,
  });

  factory ItineraryDay.fromJson(Map<String, dynamic> json) {
    final rawPlaces = json['places'] as List? ?? const [];
    return ItineraryDay(
      date: (json['date'] ?? '').toString(),
      title: (json['title'] ?? 'Lịch trình trong ngày').toString(),
      places: [
        for (final row in rawPlaces)
          if (row is Map<String, dynamic>) ItineraryStop.fromJson(row),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
        'date': date,
        'title': title,
        'places': [for (final p in places) p.toJson()],
      };

  final String date;
  final String title;
  final List<ItineraryStop> places;
}

class GeneratedItinerary {
  const GeneratedItinerary({
    required this.summary,
    required this.totalEstimatedCost,
    required this.budget,
    required this.days,
    this.transportMode,
    this.groupSize,
  });

  factory GeneratedItinerary.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'] as List? ?? const [];
    return GeneratedItinerary(
      summary: (json['summary'] ?? '').toString(),
      totalEstimatedCost:
          (json['totalEstimatedCost'] as num?)?.toDouble() ?? 0,
      budget: (json['budget'] as num?)?.toDouble() ?? 0,
      transportMode: json['transportMode'] as String?,
      groupSize: (json['groupSize'] as num?)?.toInt(),
      days: [
        for (final row in rawDays)
          if (row is Map<String, dynamic>) ItineraryDay.fromJson(row),
      ],
    );
  }

  final String summary;
  final double totalEstimatedCost;
  final double budget;
  final String? transportMode;
  final int? groupSize;
  final List<ItineraryDay> days;
}

class ItineraryItem {
  const ItineraryItem({
    required this.id,
    required this.userId,
    required this.title,
    required this.days,
    this.startDate,
    this.endDate,
    this.daysCount = 1,
    this.budget = 0,
    this.totalEstimatedCost = 0,
    this.transportMode = 'motorbike',
    this.groupSize = 1,
    this.preferences = const [],
    this.summary = '',
    this.isPublic = false,
    this.likesCount = 0,
    this.bookmarksCount = 0,
    this.forksCount = 0,
    this.commentsCount = 0,
    this.authorName = 'Du khách',
    this.isLiked = false,
    this.isBookmarked = false,
  });

  factory ItineraryItem.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'] as List? ?? const [];
    final rawPrefs = json['preferences'] as List? ?? const [];
    return ItineraryItem(
      id: (json['id'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      title: (json['title'] ?? 'Chuyến đi Huế').toString(),
      startDate: json['startDate']?.toString(),
      endDate: json['endDate']?.toString(),
      daysCount: (json['daysCount'] as num?)?.toInt() ?? rawDays.length,
      budget: (json['budget'] as num?)?.toDouble() ?? 0,
      totalEstimatedCost:
          (json['totalEstimatedCost'] as num?)?.toDouble() ?? 0,
      transportMode: (json['transportMode'] ?? 'motorbike').toString(),
      groupSize: (json['groupSize'] as num?)?.toInt() ?? 1,
      preferences: [for (final p in rawPrefs) p.toString()],
      summary: (json['summary'] ?? '').toString(),
      isPublic: json['isPublic'] == true,
      likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
      bookmarksCount: (json['bookmarksCount'] as num?)?.toInt() ?? 0,
      forksCount: (json['forksCount'] as num?)?.toInt() ?? 0,
      commentsCount: (json['commentsCount'] as num?)?.toInt() ?? 0,
      authorName: (json['authorName'] ?? 'Du khách').toString(),
      isLiked: json['isLiked'] == true,
      isBookmarked: json['isBookmarked'] == true,
      days: [
        for (final row in rawDays)
          if (row is Map<String, dynamic>) ItineraryDay.fromJson(row),
      ],
    );
  }

  ItineraryItem copyWith({
    bool? isPublic,
    bool? isLiked,
    int? likesCount,
    bool? isBookmarked,
    int? bookmarksCount,
    int? forksCount,
    int? commentsCount,
  }) {
    return ItineraryItem(
      id: id,
      userId: userId,
      title: title,
      startDate: startDate,
      endDate: endDate,
      daysCount: daysCount,
      budget: budget,
      totalEstimatedCost: totalEstimatedCost,
      transportMode: transportMode,
      groupSize: groupSize,
      preferences: preferences,
      summary: summary,
      isPublic: isPublic ?? this.isPublic,
      likesCount: likesCount ?? this.likesCount,
      bookmarksCount: bookmarksCount ?? this.bookmarksCount,
      forksCount: forksCount ?? this.forksCount,
      commentsCount: commentsCount ?? this.commentsCount,
      authorName: authorName,
      isLiked: isLiked ?? this.isLiked,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      days: days,
    );
  }

  final String id;
  final String userId;
  final String title;
  final String? startDate;
  final String? endDate;
  final int daysCount;
  final double budget;
  final double totalEstimatedCost;
  final String transportMode;
  final int groupSize;
  final List<String> preferences;
  final String summary;
  final List<ItineraryDay> days;
  final bool isPublic;
  final int likesCount;
  final int bookmarksCount;
  final int forksCount;
  final int commentsCount;
  final String authorName;
  final bool isLiked;
  final bool isBookmarked;
}

class CommunityItineraryPage {
  const CommunityItineraryPage({
    required this.items,
    required this.page,
    required this.totalPages,
    required this.total,
  });

  factory CommunityItineraryPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List? ?? const [];
    final pagination =
        json['pagination'] as Map<String, dynamic>? ?? const {};
    return CommunityItineraryPage(
      items: [
        for (final row in rawItems)
          if (row is Map<String, dynamic>) ItineraryItem.fromJson(row),
      ],
      page: (pagination['page'] as num?)?.toInt() ?? 1,
      totalPages: (pagination['totalPages'] as num?)?.toInt() ?? 1,
      total: (pagination['total'] as num?)?.toInt() ?? 0,
    );
  }

  final List<ItineraryItem> items;
  final int page;
  final int totalPages;
  final int total;
}

class ItineraryComment {
  const ItineraryComment({
    required this.id,
    required this.userId,
    required this.userName,
    required this.content,
    this.rating,
    this.createdAt,
  });

  factory ItineraryComment.fromJson(Map<String, dynamic> json) {
    return ItineraryComment(
      id: (json['id'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      userName: (json['userName'] ?? 'Du khách').toString(),
      content: (json['content'] ?? '').toString(),
      rating: (json['rating'] as num?)?.toInt(),
      createdAt: json['createdAt'] is String
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  final String id;
  final String userId;
  final String userName;
  final String content;
  final int? rating;
  final DateTime? createdAt;
}

String transportLabel(String mode) => switch (mode) {
      'car' => 'Ô tô',
      'bicycle' => 'Xe đạp',
      'walking' => 'Đi bộ',
      _ => 'Xe máy',
    };
