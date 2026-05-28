// lib/services/storage_service.dart
//
// Handles all SharedPreferences read/write for tasks.

import 'dart:convert';
import 'package:functional_task_app/Model/task_Model.dart';
import 'package:shared_preferences/shared_preferences.dart';


class StorageService {
  static const String _key = 'task_manager_tasks';

  /// Load all tasks from SharedPreferences
  static Future<List<Task>> loadTasks() async {
    final prefs     = await SharedPreferences.getInstance();
    final jsonList  = prefs.getStringList(_key) ?? [];
    final tasks     = <Task>[];

    for (final jsonStr in jsonList) {
      try {
        final map = jsonDecode(jsonStr) as Map<String, dynamic>;
        tasks.add(Task.fromMap(map));
      } catch (_) {
        // skip corrupted entries
      }
    }
    return tasks;
  }

  /// Save the full task list to SharedPreferences
  static Future<void> saveTasks(List<Task> tasks) async {
    final prefs    = await SharedPreferences.getInstance();
    final jsonList = tasks
        .map((t) => jsonEncode(t.toMap()))
        .toList();
    await prefs.setStringList(_key, jsonList);
  }

  /// Clear all saved tasks
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}