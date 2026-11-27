import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

import '../models/browser_tab.dart';
import '../services/sync_service.dart';

part 'tab_manager.g.dart';

/// State for all tabs
class TabsState {
  const TabsState({
    required this.tabs,
    required this.activeTabId,
  });

  final List<BrowserTab> tabs;
  final String? activeTabId;

  BrowserTab? get activeTab =>
      tabs.isEmpty ? null : tabs.firstWhere(
        (t) => t.id == activeTabId,
        orElse: () => tabs.last,
      );

  TabsState copyWith({
    List<BrowserTab>? tabs,
    String? activeTabId,
  }) {
    return TabsState(
      tabs: tabs ?? this.tabs,
      activeTabId: activeTabId ?? this.activeTabId,
    );
  }
}

/// Tab Manager — manages all browser tabs with sync
@riverpod
class TabManager extends _$TabManager {
  @override
  TabsState build() {
    // Start with one blank tab
    final initialTab = BrowserTab.blank();
    return TabsState(
      tabs: [initialTab],
      activeTabId: initialTab.id,
    );
  }

  // ── Tab Operations ─────────────────────────────────────────────────────────

  /// Open a new tab, optionally with URL
  void openTab({String? url}) {
    final tab = url != null
        ? BrowserTab.withUrl(url)
        : BrowserTab.blank();

    state = state.copyWith(
      tabs: [...state.tabs, tab],
      activeTabId: tab.id,
    );

    _syncTab(tab);
  }

  /// Close a tab by ID
  void closeTab(String tabId) {
    final newTabs = state.tabs.where((t) => t.id != tabId).toList();

    // If no tabs left, open blank one
    if (newTabs.isEmpty) {
      final blank = BrowserTab.blank();
      state = TabsState(tabs: [blank], activeTabId: blank.id);
      return;
    }

    // Update active tab if we closed the active one
    String? newActiveId = state.activeTabId;
    if (state.activeTabId == tabId) {
      final closedIndex = state.tabs.indexWhere((t) => t.id == tabId);
      newActiveId = closedIndex > 0
          ? newTabs[closedIndex - 1].id
          : newTabs.first.id;
    }

    state = state.copyWith(tabs: newTabs, activeTabId: newActiveId);
    _removeTabFromSync(tabId);
  }

  /// Switch to a tab
  void switchToTab(String tabId) {
    state = state.copyWith(activeTabId: tabId);
  }

  /// Update tab URL and title (called when page loads)
  void updateTab(String tabId, {String? url, String? title, String? favicon, bool? isLoading}) {
    final updatedTabs = state.tabs.map((t) {
      if (t.id != tabId) return t;
      return t.copyWith(
        url: url ?? t.url,
        title: title ?? t.title,
        favicon: favicon ?? t.favicon,
        isLoading: isLoading ?? t.isLoading,
        lastVisited: DateTime.now(),
      );
    }).toList();

    state = state.copyWith(tabs: updatedTabs);

    // Sync updated tab
    final updatedTab = updatedTabs.firstWhere((t) => t.id == tabId);
    _syncTab(updatedTab);
  }

  /// Pin/unpin a tab
  void togglePin(String tabId) {
    final updatedTabs = state.tabs.map((t) {
      if (t.id != tabId) return t;
      return t.copyWith(isPinned: !t.isPinned);
    }).toList();
    state = state.copyWith(tabs: updatedTabs);
  }

  /// Load tabs from remote (Continuity sync)
  void loadRemoteTabs(List<BrowserTab> remoteTabs) {
    // Merge remote tabs with local ones — remote takes priority
    final localIds = state.tabs.map((t) => t.id).toSet();
    final newRemoteTabs = remoteTabs.where((t) => !localIds.contains(t.id));

    state = state.copyWith(
      tabs: [...state.tabs, ...newRemoteTabs],
    );
  }

  // ── Private Sync Helpers ───────────────────────────────────────────────────

  void _syncTab(BrowserTab tab) {
    // Fire-and-forget sync to Supabase
    ref.read(syncServiceProvider).syncTab(tab).ignore();
  }

  void _removeTabFromSync(String tabId) {
    ref.read(syncServiceProvider).removeTab(tabId).ignore();
  }
}
