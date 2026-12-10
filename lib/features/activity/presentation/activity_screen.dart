import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/activity_ui.dart';
import '../../../core/app_providers.dart';
import '../../../core/app_services.dart';
import '../../../core/navigation/entity_navigator.dart';
import '../../../core/staff_session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/time_format.dart';
import '../../../core/widgets/app_async_state.dart';
import '../../../models/activity_log.dart';

typedef ActivityNavigationHandler =
    Future<void> Function(BuildContext context, ActivityLog log);

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key, this.onNavigateToLog});

  final ActivityNavigationHandler? onNavigateToLog;

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  static const _filters = <(String label, String? entityType)>[
    ('All', null),
    ('Requisitions', 'requisition'),
    ('Inventory', 'inventoryItem'),
    ('Fermentation', 'fermentationBatch'),
    ('Inspections', 'Inspection'),
    ('Harvests', 'harvestRecord'),
    ('Profile', 'user'),
  ];

  final _scrollController = ScrollController();
  final List<ActivityLog> _items = [];
  DocumentSnapshot<ActivityLog>? _cursor;
  String? _selectedEntityType;
  String? _loadedUid;
  bool _initialLoading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _loadingMore || !_hasMore) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      final uid = _loadedUid;
      if (uid != null) _loadMore(uid);
    }
  }

  Future<void> _loadInitial(String uid) async {
    _loadedUid = uid;
    setState(() {
      _initialLoading = true;
      _error = null;
      _items.clear();
      _cursor = null;
      _hasMore = true;
    });
    try {
      final page = await ref.read(activityLogServiceProvider).fetchPage(
        userId: uid,
        entityType: _selectedEntityType,
        limit: 20,
      );
      if (!mounted) return;
      setState(() {
        _items.addAll(page.items);
        _cursor = page.lastDocument;
        _hasMore = page.hasMore;
        _initialLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _initialLoading = false;
        _error = 'Could not load activity logs. $error';
      });
    }
  }

  Future<void> _loadMore(String uid) async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref.read(activityLogServiceProvider).fetchPage(
        userId: uid,
        startAfter: _cursor,
        entityType: _selectedEntityType,
        limit: 20,
      );
      if (!mounted) return;
      setState(() {
        _items.addAll(page.items);
        _cursor = page.lastDocument;
        _hasMore = page.hasMore;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingMore = false;
        _error = 'Could not load more activity. $error';
      });
    }
  }

  Future<void> _openLog(ActivityLog log) async {
    if (widget.onNavigateToLog != null) {
      await widget.onNavigateToLog!(context, log);
      return;
    }
    await openTargetEntity(
      context,
      entityType: log.entityType,
      entityId: log.entityId,
      firestore: AppScope.maybeOf(context) != null
          ? ref.read(firestoreProvider)
          : null,
      onOpenProfile: () => Navigator.pop(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final staffAsync = ref.watch(staffProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Recent Activity')),
      body: SafeArea(
        child: staffAsync.when(
          loading: () =>
              const AppAsyncState('Loading activity…', loading: true),
          error: (error, _) => AppAsyncState(
            'Could not load activity. $error',
            retry: () => ref.invalidate(staffProvider),
          ),
          data: (staff) {
            if (staff == null) {
              return const AppAsyncState(
                'Sign in to view your activity history.',
              );
            }
            if (_loadedUid != staff.uid) {
              _loadedUid = staff.uid;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _loadInitial(staff.uid);
              });
            }
            return Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      for (final filter in _filters) ...[
                        ChoiceChip(
                          label: Text(filter.$1),
                          selected: _selectedEntityType == filter.$2,
                          onSelected: (_) {
                            if (_selectedEntityType == filter.$2) return;
                            setState(() => _selectedEntityType = filter.$2);
                            _loadInitial(staff.uid);
                          },
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                Expanded(child: _buildBody(staff.uid)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody(String uid) {
    if (_initialLoading) {
      return const AppAsyncState('Loading activity…', loading: true);
    }
    if (_error != null && _items.isEmpty) {
      return AppAsyncState(_error!, retry: () => _loadInitial(uid));
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _loadInitial(uid),
        child: ListView(
          children: const [
            SizedBox(height: 80),
            AppAsyncState('No activity yet.'),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadInitial(uid),
      child: ListView.separated(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: _items.length + (_hasMore || _error != null ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index >= _items.length) {
            if (_loadingMore) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (_error != null) {
              return AppAsyncState(_error!, retry: () => _loadMore(uid));
            }
            return Center(
              child: TextButton(
                onPressed: () => _loadMore(uid),
                child: const Text('Load more'),
              ),
            );
          }

          final log = _items[index];
          final style = activityStyle(log.action, log.entityType);
          return Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _openLog(log),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(style.icon, size: 18, color: style.color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            log.description,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${style.categoryLabel} · ${formatRelativeTime(log.createdAt.toDate())}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (log.entityType.isNotEmpty)
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppColors.textMuted,
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
