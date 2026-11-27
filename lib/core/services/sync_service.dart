import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/browser_tab.dart';

part 'sync_service.g.dart';

@riverpod
SyncService syncService(Ref ref) => SyncService(
      supabase: Supabase.instance.client,
    );

/// Handles real-time synchronization of tabs and data between devices
class SyncService {
  SyncService({required this.supabase});

  final SupabaseClient supabase;

  // ── Tab Sync ───────────────────────────────────────────────────────────────

  /// Upsert a tab to Supabase (creates or updates)
  Future<void> syncTab(BrowserTab tab) async {
    final user = supabase.auth.currentUser;
    if (user == null) return; // Not logged in, no sync

    try {
      await supabase.from('tabs').upsert({
        'id': tab.id,
        'user_id': user.id,
        'url': tab.url,
        'title': tab.title,
        'favicon': tab.favicon,
        'is_pinned': tab.isPinned,
        'scroll_position': tab.scrollPosition,
        'last_visited': tab.lastVisited?.toIso8601String(),
        'device_id': _getDeviceId(),
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      // Silently fail — sync is best-effort
    }
  }

  /// Remove a tab from Supabase
  Future<void> removeTab(String tabId) async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      await supabase
          .from('tabs')
          .delete()
          .eq('id', tabId)
          .eq('user_id', user.id);
    } catch (e) {
      // Silently fail
    }
  }

  /// Fetch all tabs for current user from all devices
  Future<List<BrowserTab>> fetchAllTabs() async {
    final user = supabase.auth.currentUser;
    if (user == null) return [];

    try {
      final response = await supabase
          .from('tabs')
          .select()
          .eq('user_id', user.id)
          .order('last_visited', ascending: false);

      return (response as List)
          .map((json) => BrowserTab.fromJson(json))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Subscribe to real-time tab changes (Continuity)
  RealtimeChannel subscribeToTabs({
    required void Function(BrowserTab tab) onInsert,
    required void Function(BrowserTab tab) onUpdate,
    required void Function(String tabId) onDelete,
  }) {
    final user = supabase.auth.currentUser;
    if (user == null) {
      return supabase.channel('no-op');
    }

    return supabase
        .channel('tabs:${user.id}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'tabs',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: user.id,
          ),
          callback: (payload) {
            final tab = BrowserTab.fromJson(payload.newRecord);
            // Only sync tabs from OTHER devices
            if (tab.deviceId != _getDeviceId()) {
              onInsert(tab);
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'tabs',
          callback: (payload) {
            final tab = BrowserTab.fromJson(payload.newRecord);
            if (tab.deviceId != _getDeviceId()) {
              onUpdate(tab);
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: 'tabs',
          callback: (payload) {
            final tabId = payload.oldRecord['id'] as String?;
            if (tabId != null) onDelete(tabId);
          },
        )
        .subscribe();
  }

  // ── Shared Clipboard ───────────────────────────────────────────────────────

  Future<void> pushClipboard(String text) async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    await supabase.from('clipboard').upsert({
      'user_id': user.id,
      'content': text,
      'device_id': _getDeviceId(),
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<String?> fetchClipboard() async {
    final user = supabase.auth.currentUser;
    if (user == null) return null;

    final response = await supabase
        .from('clipboard')
        .select('content')
        .eq('user_id', user.id)
        .neq('device_id', _getDeviceId())
        .order('updated_at', ascending: false)
        .limit(1)
        .maybeSingle();

    return response?['content'] as String?;
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  String _getDeviceId() {
    // TODO: use device_info_plus to get actual device ID
    return 'device_placeholder';
  }
}
