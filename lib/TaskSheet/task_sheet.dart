// lib/widgets/add_task_sheet.dart
//
// Bottom sheet for adding a new task or editing an existing one.
// Shows: title field, optional description, priority selector.

import 'package:flutter/material.dart';
import 'package:functional_task_app/Model/task_Model.dart';


class AddTaskSheet extends StatefulWidget {
  final Task? task; // null = add mode, non-null = edit mode

  const AddTaskSheet({super.key, this.task});

  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<AddTaskSheet> {
  final _formKey        = GlobalKey<FormState>();
  final _titleCtrl      = TextEditingController();
  final _descCtrl       = TextEditingController();
  final _titleFocus     = FocusNode();
  Priority _priority    = Priority.medium;

  bool get _isEditing => widget.task != null;

  static const Color _primary = Color(0xFF1B2FC2);

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _titleCtrl.text = widget.task!.title;
      _descCtrl.text  = widget.task!.description ?? '';
      _priority       = widget.task!.priority;
    }
    // Auto-focus title on open
    WidgetsBinding.instance.addPostFrameCallback(
          (_) => _titleFocus.requestFocus(),
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final task = Task(
      id:          _isEditing
          ? widget.task!.id
          : DateTime.now().millisecondsSinceEpoch.toString(),
      title:       _titleCtrl.text.trim(),
      description: _descCtrl.text.trim().isEmpty
          ? null
          : _descCtrl.text.trim(),
      isCompleted: _isEditing ? widget.task!.isCompleted : false,
      createdAt:   _isEditing ? widget.task!.createdAt : DateTime.now(),
      priority:    _priority,
    );

    Navigator.of(context).pop(task);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Title
            Text(
              _isEditing ? 'Edit Task' : 'New Task',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1B1B2F),
              ),
            ),
            const SizedBox(height: 20),

            // Task title field
            _buildLabel('Task Title *'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _titleCtrl,
              focusNode:  _titleFocus,
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 14),
              decoration: _inputDeco(
                hint: 'e.g. Buy groceries',
                icon: Icons.title_rounded,
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Task title is required';
                }
                if (v.trim().length < 2) {
                  return 'Title must be at least 2 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Description field
            _buildLabel('Description (optional)'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _descCtrl,
              textInputAction: TextInputAction.done,
              maxLines: 2,
              style: const TextStyle(fontSize: 14),
              decoration: _inputDeco(
                hint: 'Add more details...',
                icon: Icons.notes_rounded,
              ),
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 20),

            // Priority selector
            _buildLabel('Priority'),
            const SizedBox(height: 10),
            Row(
              children: Priority.values.map((p) {
                final isSelected = _priority == p;
                final color      = _priorityColor(p);
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _priority = p),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: EdgeInsets.only(
                          right: p != Priority.high ? 8 : 0),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? color.withOpacity(0.12)
                            : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? color
                              : Colors.grey.shade200,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            _priorityIcon(p),
                            color: isSelected
                                ? color
                                : Colors.grey.shade400,
                            size: 18,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _priorityLabel(p),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? color
                                  : Colors.grey.shade400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            // Submit button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _submit,
                icon: Icon(
                  _isEditing ? Icons.check_rounded : Icons.add_rounded,
                  size: 20,
                ),
                label: Text(
                  _isEditing ? 'Save Changes' : 'Add Task',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: Color(0xFF1B1B2F),
    ),
  );

  InputDecoration _inputDeco({required String hint, required IconData icon}) =>
      InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
        prefixIcon: Icon(icon, color: Colors.grey.shade400, size: 20),
        filled: true,
        fillColor: const Color(0xFFF5F6FF),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0E4FF)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0E4FF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
          const BorderSide(color: Color(0xFF1B2FC2), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
          const BorderSide(color: Color(0xFFE53935)),
        ),
        errorStyle:
        const TextStyle(fontSize: 11, color: Color(0xFFE53935)),
      );

  Color _priorityColor(Priority p) {
    switch (p) {
      case Priority.low:    return const Color(0xFF43A047);
      case Priority.medium: return const Color(0xFFF57C00);
      case Priority.high:   return const Color(0xFFE53935);
    }
  }

  IconData _priorityIcon(Priority p) {
    switch (p) {
      case Priority.low:    return Icons.arrow_downward_rounded;
      case Priority.medium: return Icons.remove_rounded;
      case Priority.high:   return Icons.arrow_upward_rounded;
    }
  }

  String _priorityLabel(Priority p) {
    switch (p) {
      case Priority.low:    return 'Low';
      case Priority.medium: return 'Medium';
      case Priority.high:   return 'High';
    }
  }
}