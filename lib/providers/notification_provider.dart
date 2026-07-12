import 'package:flutter/foundation.dart';
import '../utils/user_error_messages.dart';
import '../services/api_service.dart';

enum NotificationType {
  emergency,
  daily,
  weekly,
}

class NotificationModel {
  final String id;
  final String text;
  final String time;
  final String icon;
  final String iconColor;
  final NotificationType type;
  final DateTime createdAt;
  final bool isRead;
  // Extra fields preserved from API response
  final double? latitude;
  final double? longitude;
  final String? childId;
  final String? locationName; // extracted from body e.g. "at جمصة, الدقهلية"
  final String? audioUrl;
  final String? audioFileName;

  NotificationModel({
    required this.id,
    required this.text,
    required this.time,
    required this.icon,
    required this.iconColor,
    required this.type,
    required this.createdAt,
    this.isRead = false,
    this.latitude,
    this.longitude,
    this.childId,
    this.locationName,
    this.audioUrl,
    this.audioFileName,
  });

  NotificationModel copyWith({
    String? id,
    String? text,
    String? time,
    String? icon,
    String? iconColor,
    NotificationType? type,
    DateTime? createdAt,
    bool? isRead,
    double? latitude,
    double? longitude,
    String? childId,
    String? locationName,
    String? audioUrl,
    String? audioFileName,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      text: text ?? this.text,
      time: time ?? this.time,
      icon: icon ?? this.icon,
      iconColor: iconColor ?? this.iconColor,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      childId: childId ?? this.childId,
      locationName: locationName ?? this.locationName,
      audioUrl: audioUrl ?? this.audioUrl,
      audioFileName: audioFileName ?? this.audioFileName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'time': time,
      'icon': icon,
      'iconColor': iconColor,
      'type': type.toString().split('.').last,
      'createdAt': createdAt.toIso8601String(),
      'isRead': isRead,
      'latitude': latitude,
      'longitude': longitude,
      'childId': childId,
      'locationName': locationName,
      'audioUrl': audioUrl,
      'audioFileName': audioFileName,
    };
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id']?.toString() ?? '',
      text: json['text'] ?? '',
      time: json['time'] ?? '',
      icon: json['icon'] ?? 'info',
      iconColor: json['iconColor'] ?? 'green',
      type: _parseNotificationType(json['type']),
      createdAt: DateTime.parse(
        json['createdAt'] ?? DateTime.now().toIso8601String(),
      ),
      isRead: json['isRead'] ?? false,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      childId: json['childId']?.toString(),
      locationName: json['locationName']?.toString(),
      audioUrl: json['audioUrl']?.toString(),
      audioFileName: json['audioFileName']?.toString(),
    );
  }

  static NotificationType _parseNotificationType(String? type) {
    switch (type?.toUpperCase()) {
      case 'SOS':
      case 'EMERGENCY':
      case 'EMERGENCY_AUDIO':
        return NotificationType.emergency;
      case 'WEEKLY':
        return NotificationType.weekly;
      case 'DAILY':
      default:
        return NotificationType.daily;
    }
  }
}

class NotificationsProvider with ChangeNotifier {
  final ApiService _api = ApiService();

  List<NotificationModel> _notifications = [];
  bool _isLoading = false;
  String? _error;

  List<NotificationModel> get notifications => _notifications;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<NotificationModel> getNotificationsByType(NotificationType type) {
    return _notifications.where((n) => n.type == type).toList();
  }

  List<NotificationModel> get emergencyNotifications =>
      getNotificationsByType(NotificationType.emergency);

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  int get unreadEmergencyCount =>
      emergencyNotifications.where((n) => !n.isRead).length;

  bool get hasEmergencyNotifications => emergencyNotifications.isNotEmpty;

  Future<void> fetchNotifications({String? childName}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      debugPrint('[NotificationsProvider] GET /api/Notification ...');
      final response = await _api.get('/api/Notification?page=1&pageSize=1000');
      final data = response.data;

      debugPrint('[NotificationsProvider] raw response type: ${data.runtimeType}');

      List notificationsList = [];
      if (data is Map) {
        notificationsList = data['notifications'] ?? [];
        debugPrint('[NotificationsProvider] parsed as Map → ${notificationsList.length} items');
      } else if (data is List) {
        notificationsList = data;
        debugPrint('[NotificationsProvider] parsed as List → ${notificationsList.length} items');
      } else {
        debugPrint('[NotificationsProvider] unexpected data type: ${data.runtimeType}');
      }

      _notifications = notificationsList.map((json) {
        final id = json['id'].toString();

        // ✅ لو الإشعار ده موجود بالفعل (مثلاً وصل الأول عن طريق FCM بكل بياناته
        // الكاملة)، نحتفظ بنسخته القديمة كـ fallback عشان الـ API العام
        // ممكن يرجع بعض الحقول فاضية (audioUrl / locationName / lat-lng)
        final existingIndex = _notifications.indexWhere((n) => n.id == id);
        final existing = existingIndex != -1 ? _notifications[existingIndex] : null;

        // ✅ تصليح الوقت: الـ createdAt جاي من السيرفر UTC لكن من غير
        // علامة Z، فـ Dart كان بيفتكره local time بالغلط ويحسب الوقت غلط.
        final rawCreatedAt = json['createdAt']?.toString();
        final normalizedCreatedAt = (rawCreatedAt != null && !rawCreatedAt.endsWith('Z'))
            ? '${rawCreatedAt}Z'
            : rawCreatedAt;
        final createdAt = normalizedCreatedAt != null
            ? DateTime.parse(normalizedCreatedAt).toLocal()
            : DateTime.now();

        final apiLatitude = (json['latitude'] as num?)?.toDouble();
        final apiLongitude = (json['longitude'] as num?)?.toDouble();
        final resolvedLatitude = apiLatitude ?? existing?.latitude;
        final resolvedLongitude = apiLongitude ?? existing?.longitude;

        // ✅ تصليح الموقع: لو مفيش locationName قدرنا نستخرجه من الـ body،
        // نرجع نستخدم الإحداثيات كـ fallback بدل "غير محدد"
        final extractedLocation = _extractLocationFromBody(json['body']?.toString());
        final resolvedLocationName = extractedLocation ??
            existing?.locationName ??
            (resolvedLatitude != null && resolvedLongitude != null
                ? '${resolvedLatitude.toStringAsFixed(5)}, ${resolvedLongitude.toStringAsFixed(5)}'
                : null);

        // ✅ دمج audioUrl / audioFileName: لو الـ API رجعهم فاضيين (زي ما
        // بيحصل حالياً في /api/Notification العام)، نحتفظ بالقيمة القديمة
        // اللي كانت جايه من الـ FCM مباشرة (لو موجودة) بدل ما تتمسح
        final apiAudioUrl = json['audioUrl']?.toString();
        final apiAudioFileName = json['audioFileName']?.toString();
        final resolvedAudioUrl =
            (apiAudioUrl != null && apiAudioUrl.trim().isNotEmpty)
                ? apiAudioUrl
                : existing?.audioUrl;
        final resolvedAudioFileName =
            (apiAudioFileName != null && apiAudioFileName.trim().isNotEmpty)
                ? apiAudioFileName
                : existing?.audioFileName;

        return NotificationModel(
          id: id,
          text: json['body'] ?? json['title'] ?? '',
          time: formatTime(json['createdAt']),
          icon: getIcon(json['type']),
          iconColor: getColor(json['type']),
          type: mapType(json['type']),
          createdAt: createdAt,
          isRead: json['isRead'] ?? false,
          // Preserve API fields for ReportsScreen
          latitude: resolvedLatitude,
          longitude: resolvedLongitude,
          childId: json['childId']?.toString(),
          locationName: resolvedLocationName,
          audioUrl: resolvedAudioUrl,
          audioFileName: resolvedAudioFileName,
        );
      }).toList();

      debugPrint('[NotificationsProvider] fetch done → ${_notifications.length} notifications loaded');
    } catch (e, stack) {
      _error = e.toString();
      debugPrint('[NotificationsProvider] fetch ERROR: $e\n$stack');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Extracts location from body strings like:
  /// "Your child pressed the SOS button at جمصة, الدقهلية"
  /// "Emergency audio received from المنصورة, الدقهلية"
  static String? _extractLocationFromBody(String? body) {
    if (body == null) return null;
    final atMatch = RegExp(r' at (.+)$').firstMatch(body);
    if (atMatch != null) return atMatch.group(1);
    final fromMatch = RegExp(r' from (.+)$').firstMatch(body);
    if (fromMatch != null) return fromMatch.group(1);
    return null;
  }

  /// 🔥 FIREBASE / REALTIME ADD
  void addNotification(NotificationModel notification) {
    final exists = _notifications.any((n) => n.id == notification.id);
    if (!exists) {
      _notifications.insert(0, notification);
      notifyListeners();
    }
  }

  Future<void> markAsRead(String id) async {
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index != -1) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
      notifyListeners();
    }
  }

  Future<void> markAllAsRead() async {
    _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
    notifyListeners();
  }

  void clear() {
    _notifications.clear();
    notifyListeners();
  }

  /// ================= HELPERS (static + public so PushNotificationService can reuse them) =================

  static NotificationType mapType(String? type) {
    switch (type?.toUpperCase()) {
      case 'SOS':
      case 'EMERGENCY_AUDIO':
        return NotificationType.emergency;
      case 'WEEKLY':
        return NotificationType.weekly;
      default:
        return NotificationType.daily;
    }
  }

  static String getIcon(String? type) {
    switch (type?.toUpperCase()) {
      case 'SOS':
        return 'warning';
      case 'EMERGENCY_AUDIO':
        return 'mic';
      default:
        return 'info';
    }
  }

  static String getColor(String? type) {
    switch (type?.toUpperCase()) {
      case 'SOS':
        return 'red';
      case 'EMERGENCY_AUDIO':
        return 'orange';
      default:
        return 'green';
    }
  }

  static String formatTime(String? dateString) {
    if (dateString == null) return '';
    try {
      final normalized = dateString.endsWith('Z') ? dateString : '${dateString}Z';
      final date = DateTime.parse(normalized).toLocal();
      return "${date.hour}:${date.minute.toString().padLeft(2, '0')}";
    } catch (_) {
      return '';
    }
  }
}