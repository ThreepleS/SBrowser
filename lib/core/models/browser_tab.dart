import 'package:flutter/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:uuid/uuid.dart';

part 'browser_tab.freezed.dart';
part 'browser_tab.g.dart';

/// Represents a single browser tab
@freezed
class BrowserTab with _$BrowserTab {
  const factory BrowserTab({
    required String id,
    required String url,
    required String title,
    String? favicon,
    String? thumbnail,
    @Default(false) bool isLoading,
    @Default(false) bool isPinned,
    @Default(false) bool isMuted,
    @Default(0.0) double scrollPosition,
    DateTime? lastVisited,
    String? deviceId,       // которое устройство открыло вкладку
    String? userId,
  }) = _BrowserTab;

  factory BrowserTab.fromJson(Map<String, dynamic> json) =>
      _$BrowserTabFromJson(json);

  /// Create a new blank tab
  factory BrowserTab.blank() => BrowserTab(
        id: const Uuid().v4(),
        url: 'about:blank',
        title: 'New Tab',
        lastVisited: DateTime.now(),
      );

  /// Create a tab with URL
  factory BrowserTab.withUrl(String url) => BrowserTab(
        id: const Uuid().v4(),
        url: url,
        title: url,
        lastVisited: DateTime.now(),
      );
}
