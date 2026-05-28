// lib/screens/home_screen.dart
//
// Home screen displaying the full task list.
// Features:
//   • Custom AppBar with title + action button (add task)
//   • Filter tabs: All / Active / Completed
//   • ListView of TaskTile widgets
//   • Add / Edit via bottom sheet
//   • Delete with undo snackbar (swipe or button)
//   • SharedPreferences persistence via StorageService
//   • Stats summary card at top

import 'package:flutter/material.dart';
import 'package:functional_task_app/Model/task_Model.dart';
import 'package:functional_task_app/Services/storage_services.dart';
import 'package:functional_task_app/TaskSheet/task_sheet.dart';
import 'package:functional_task_app/TaskTile/task_tile.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  // ── State ──────────────────────────────────────────────────
  List<Task> _tasks    = [];
  bool _isLoading      = true;
  String _filter       = 'all'; // 'all' | 'active' | 'completed'

  // Tab controller for filter
  late final TabController _tabController;

  // ── Theme ──────────────────────────────────────────────────
  static const Color _primary  = Color(0xFF1B2FC2);
  static const Color _success  = Color(0xFF43A047);
  static const Color _error    = Color(0xFFE53935);
  static const Color _surface  = Color(0xFFF5F6FF);

  // ── Lifecycle ──────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          switch (_tabController.index) {
            case 0: _filter = 'all';       break;
            case 1: _filter = 'active';    break;
            case 2: _filter = 'completed'; break;
          }
        });
      }
    });
    _loadTasks();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ── Data helpers ───────────────────────────────────────────
  Future<void> _loadTasks() async {
    final tasks = await StorageService.loadTasks();
    setState(() {
      _tasks     = tasks;
      _isLoading = false;
    });
  }

  Future<void> _persist() => StorageService.saveTasks(_tasks);

  // ── CRUD ───────────────────────────────────────────────────
  Future<void> _openAddSheet({Task? task}) async {
    final result = await showModalBottomSheet<Task>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTaskSheet(task: task),
    );

    if (result == null) return;

    setState(() {
      if (task == null) {
        // Add
        _tasks.insert(0, result);
      } else {
        // Edit
        final idx = _tasks.indexWhere((t) => t.id == result.id);
        if (idx != -1) _tasks[idx] = result;
      }
    });
    await _persist();
  }

  void _toggleTask(String id) {
    setState(() {
      final idx = _tasks.indexWhere((t) => t.id == id);
      if (idx != -1) {
        _tasks[idx] = _tasks[idx].copyWith(
          isCompleted: !_tasks[idx].isCompleted,
        );
      }
    });
    _persist();
  }

  void _deleteTask(String id) {
    final task = _tasks.firstWhere((t) => t.id == id);
    final idx  = _tasks.indexOf(task);

    setState(() => _tasks.removeWhere((t) => t.id == id));
    _persist();

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.delete_outline_rounded,
                color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '"${task.title}" deleted',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF323232),
        behavior: SnackBarBehavior.floating,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        action: SnackBarAction(
          label: 'Undo',
          textColor: Colors.amber,
          onPressed: () {
            setState(() => _tasks.insert(idx, task));
            _persist();
          },
        ),
      ),
    );
  }

  void _clearCompleted() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Clear Completed?',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        content: Text(
          'This will permanently delete all ${_completedCount} completed task${_completedCount == 1 ? '' : 's'}.',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _tasks.removeWhere((t) => t.isCompleted));
              _persist();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  // ── Filtered list ──────────────────────────────────────────
  List<Task> get _filteredTasks {
    switch (_filter) {
      case 'active':
        return _tasks.where((t) => !t.isCompleted).toList();
      case 'completed':
        return _tasks.where((t) => t.isCompleted).toList();
      default:
        return List.from(_tasks);
    }
  }

  int get _activeCount    => _tasks.where((t) => !t.isCompleted).length;
  int get _completedCount => _tasks.where((t) => t.isCompleted).length;

  // ── Build ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FF),

      // ════════════════════════════════════════
      // CUSTOM APP BAR (requirement)
      // ════════════════════════════════════════
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 64,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Task Manager',
              style: TextStyle(
                color: Color(0xFF1B1B2F),
                fontWeight: FontWeight.w800,
                fontSize: 22,
                letterSpacing: -0.3,
              ),
            ),
            Text(
              '$_activeCount task${_activeCount == 1 ? '' : 's'} remaining',
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        actions: [
          // Search icon (UI enhancement)
          IconButton(
            icon: const Icon(Icons.search_rounded,
                color: Color(0xFF1B1B2F), size: 22),
            tooltip: 'Search',
            onPressed: () {
              // Search placeholder — shows info
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Search coming soon!'),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
          ),

          // Clear completed (only when there are completed tasks)
          if (_completedCount > 0)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined,
                  color: Color(0xFFE53935), size: 22),
              tooltip: 'Clear completed',
              onPressed: _clearCompleted,
            ),

          // ADD TASK action button (requirement)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: () => _openAddSheet(),
              icon: const Icon(Icons.add_rounded,
                  color: Colors.white, size: 18),
              label: const Text(
                'Add',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: _primary,
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
              height: 1, thickness: 1, color: Colors.grey.shade100),
        ),
      ),

      // ════════════════════════════════════════
      // BODY
      // ════════════════════════════════════════
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // ── Stats card ──
          _buildStatsCard(),

          // ── Filter tabs ──
          _buildFilterTabs(),

          // ── Task list ──
          Expanded(child: _buildTaskList()),
        ],
      ),

      // ════════════════════════════════════════
      // FAB — alternative add button
      // ════════════════════════════════════════
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAddSheet(),
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        tooltip: 'Add Task',
        child: const Icon(Icons.add_rounded, size: 26),
      ),
    );
  }

  // ── Stats card ─────────────────────────────────────────────
  Widget _buildStatsCard() {
    final total     = _tasks.length;
    final progress  = total == 0 ? 0.0 : _completedCount / total;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B2FC2), Color(0xFF3D52D5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _primary.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _StatBox(
                  label: 'Total',
                  value: total,
                  icon: Icons.list_alt_rounded),
              _vDivider(),
              _StatBox(
                  label: 'Active',
                  value: _activeCount,
                  icon: Icons.radio_button_unchecked_rounded),
              _vDivider(),
              _StatBox(
                  label: 'Done',
                  value: _completedCount,
                  icon: Icons.check_circle_outline_rounded),
            ],
          ),
          if (total > 0) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.white.withOpacity(0.2),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                          Colors.white),
                      minHeight: 6,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${(progress * 100).round()}% done',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _vDivider() => Container(
    width: 1,
    height: 36,
    color: Colors.white.withOpacity(0.2),
    margin: const EdgeInsets.symmetric(horizontal: 12),
  );

  // ── Filter tabs ────────────────────────────────────────────
  Widget _buildFilterTabs() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EAFF)),
      ),
      child: TabBar(
        controller: _tabController,
        labelColor: _primary,
        unselectedLabelColor: Colors.grey.shade500,
        labelStyle: const TextStyle(
            fontSize: 13, fontWeight: FontWeight.w600),
        unselectedLabelStyle:
        const TextStyle(fontSize: 13, fontWeight: FontWeight.w400),
        indicator: BoxDecoration(
          color: _primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        padding: const EdgeInsets.all(4),
        tabs: [
          Tab(text: 'All (${_tasks.length})'),
          Tab(text: 'Active ($_activeCount)'),
          Tab(text: 'Done ($_completedCount)'),
        ],
      ),
    );
  }

  // ── Task list ──────────────────────────────────────────────
  Widget _buildTaskList() {
    final tasks = _filteredTasks;

    if (tasks.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: tasks.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final task = tasks[index];
        return TaskTile(
          key:      ValueKey(task.id),
          task:     task,
          onToggle: () => _toggleTask(task.id),
          onDelete: () => _deleteTask(task.id),
          onEdit:   () => _openAddSheet(task: task),
        );
      },
    );
  }

  // ── Empty state ────────────────────────────────────────────
  Widget _buildEmptyState() {
    final isFiltered = _filter != 'all';

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: _primary.withOpacity(0.06),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isFiltered
                    ? Icons.filter_list_off_rounded
                    : Icons.task_alt_rounded,
                size: 40,
                color: _primary.withOpacity(0.4),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isFiltered
                  ? _filter == 'active'
                  ? 'All tasks completed! 🎉'
                  : 'No completed tasks yet'
                  : 'No tasks yet',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1B1B2F),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isFiltered
                  ? 'Switch to a different filter'
                  : 'Tap the + button to add your first task',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade500,
                height: 1.5,
              ),
            ),
            if (!isFiltered) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => _openAddSheet(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add First Task'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Stat box widget ────────────────────────────────────────────
class _StatBox extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;

  const _StatBox(
      {required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Colors.white.withOpacity(0.8), size: 18),
          const SizedBox(height: 6),
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.white.withOpacity(0.7),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}