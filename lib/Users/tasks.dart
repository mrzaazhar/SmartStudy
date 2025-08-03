import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  List<Map<String, dynamic>> _tasks = [];
  bool _isLoading = true;
  String _filterStatus = 'all'; // all, pending, completed

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    if (_currentUser == null) return;

    try {
      setState(() {
        _isLoading = true;
      });

      // Load tasks from the user's subcollection
      final querySnapshot =
          await _firestore
              .collection('users')
              .doc(_currentUser!.uid)
              .collection('tasks')
              .orderBy('dueDate', descending: false)
              .get();

      final tasks =
          querySnapshot.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return data;
          }).toList();

      setState(() {
        _tasks = tasks;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading tasks: $e');
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading tasks: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _addTask() async {
    print('Add task button pressed');

    // Check if user is authenticated
    if (_currentUser == null) {
      print('User not authenticated');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in to add tasks'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    print('User is authenticated: ${_currentUser!.uid}');

    try {
      await _showTaskDialog();
      print('Task dialog completed');
    } catch (e) {
      print('Error showing task dialog: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error opening task dialog: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _editTask(Map<String, dynamic> task) async {
    await _showTaskDialog(task: task);
  }

  Future<void> _deleteTask(String taskId) async {
    try {
      await _firestore
          .collection('users')
          .doc(_currentUser!.uid)
          .collection('tasks')
          .doc(taskId)
          .delete();
      await _loadTasks();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Task deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting task: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _toggleTaskStatus(String taskId, bool isCompleted) async {
    try {
      await _firestore
          .collection('users')
          .doc(_currentUser!.uid)
          .collection('tasks')
          .doc(taskId)
          .update({
            'isCompleted': !isCompleted,
            'updatedAt': FieldValue.serverTimestamp(),
          });
      await _loadTasks();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating task: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showTaskDialog({Map<String, dynamic>? task}) async {
    final titleController = TextEditingController(text: task?['title'] ?? '');
    final descriptionController = TextEditingController(
      text: task?['description'] ?? '',
    );
    DateTime selectedDate =
        task?['dueDate'] != null
            ? (task!['dueDate'] as Timestamp).toDate()
            : DateTime.now().add(const Duration(days: 1));
    String selectedPriority = task?['priority'] ?? 'medium';
    String selectedCategory = task?['category'] ?? 'general';

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Container(
                constraints: const BoxConstraints(
                  maxWidth: 500,
                  maxHeight: 600,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            task == null ? Icons.add_task : Icons.edit,
                            color: Colors.black,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              task == null ? 'Add New Task' : 'Edit Task',
                              style: Theme.of(
                                context,
                              ).textTheme.titleLarge?.copyWith(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close, color: Colors.black),
                          ),
                        ],
                      ),
                    ),

                    // Content
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Task Title
                            Text(
                              'Task Title',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: titleController,
                              style: TextStyle(color: Colors.black),
                              decoration: InputDecoration(
                                hintText: 'Enter task title',
                                hintStyle: TextStyle(color: Colors.grey),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                filled: true,
                                fillColor: Colors.grey[50],
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Description
                            Text(
                              'Description',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: descriptionController,
                              maxLines: 3,
                              style: TextStyle(color: Colors.black),
                              decoration: InputDecoration(
                                hintText: 'Enter task description (optional)',
                                hintStyle: TextStyle(color: Colors.grey),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                filled: true,
                                fillColor: Colors.grey[50],
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Priority and Category Row
                            LayoutBuilder(
                              builder: (context, constraints) {
                                if (constraints.maxWidth < 400) {
                                  // Stack vertically for small screens
                                  return Column(
                                    children: [
                                      _buildDropdownField(
                                        'Priority',
                                        selectedPriority,
                                        [
                                          DropdownMenuItem(
                                            value: 'low',
                                            child: Text('Low'),
                                          ),
                                          DropdownMenuItem(
                                            value: 'medium',
                                            child: Text('Medium'),
                                          ),
                                          DropdownMenuItem(
                                            value: 'high',
                                            child: Text('High'),
                                          ),
                                        ],
                                        (value) {
                                          setState(() {
                                            selectedPriority = value!;
                                          });
                                        },
                                      ),
                                      const SizedBox(height: 16),
                                      _buildDropdownField(
                                        'Category',
                                        selectedCategory,
                                        [
                                          DropdownMenuItem(
                                            value: 'general',
                                            child: Text('General'),
                                          ),
                                          DropdownMenuItem(
                                            value: 'work',
                                            child: Text('Work'),
                                          ),
                                          DropdownMenuItem(
                                            value: 'personal',
                                            child: Text('Personal'),
                                          ),
                                          DropdownMenuItem(
                                            value: 'study',
                                            child: Text('Study'),
                                          ),
                                        ],
                                        (value) {
                                          setState(() {
                                            selectedCategory = value!;
                                          });
                                        },
                                      ),
                                    ],
                                  );
                                } else {
                                  // Row layout for larger screens
                                  return Row(
                                    children: [
                                      Expanded(
                                        child: _buildDropdownField(
                                          'Priority',
                                          selectedPriority,
                                          [
                                            DropdownMenuItem(
                                              value: 'low',
                                              child: Text('Low'),
                                            ),
                                            DropdownMenuItem(
                                              value: 'medium',
                                              child: Text('Medium'),
                                            ),
                                            DropdownMenuItem(
                                              value: 'high',
                                              child: Text('High'),
                                            ),
                                          ],
                                          (value) {
                                            setState(() {
                                              selectedPriority = value!;
                                            });
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildDropdownField(
                                          'Category',
                                          selectedCategory,
                                          [
                                            DropdownMenuItem(
                                              value: 'general',
                                              child: Text('General'),
                                            ),
                                            DropdownMenuItem(
                                              value: 'work',
                                              child: Text('Work'),
                                            ),
                                            DropdownMenuItem(
                                              value: 'personal',
                                              child: Text('Personal'),
                                            ),
                                            DropdownMenuItem(
                                              value: 'study',
                                              child: Text('Study'),
                                            ),
                                          ],
                                          (value) {
                                            setState(() {
                                              selectedCategory = value!;
                                            });
                                          },
                                        ),
                                      ),
                                    ],
                                  );
                                }
                              },
                            ),
                            const SizedBox(height: 20),

                            // Due Date
                            Text(
                              'Due Date',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: () async {
                                final date = await showDatePicker(
                                  context: context,
                                  initialDate: selectedDate,
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime.now().add(
                                    const Duration(days: 365),
                                  ),
                                );
                                if (date != null) {
                                  setState(() {
                                    selectedDate = date;
                                  });
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey[300]!),
                                  borderRadius: BorderRadius.circular(12),
                                  color: Colors.grey[50],
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today,
                                      color: Colors.grey[600],
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      DateFormat(
                                        'MMM dd, yyyy',
                                      ).format(selectedDate),
                                      style:
                                          Theme.of(context).textTheme.bodyLarge,
                                    ),
                                    const Spacer(),
                                    Icon(
                                      Icons.arrow_drop_down,
                                      color: Colors.grey[600],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Action Buttons
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(20),
                          bottomRight: Radius.circular(20),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text(
                                'Cancel',
                                style: TextStyle(color: Colors.black),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                if (titleController.text.trim().isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Please enter a task title',
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }

                                try {
                                  print('Saving task...');
                                  final taskData = {
                                    'title': titleController.text.trim(),
                                    'description':
                                        descriptionController.text.trim(),
                                    'dueDate': Timestamp.fromDate(selectedDate),
                                    'priority': selectedPriority,
                                    'category': selectedCategory,
                                    'isCompleted':
                                        task?['isCompleted'] ?? false,
                                    'updatedAt': FieldValue.serverTimestamp(),
                                  };

                                  if (task == null) {
                                    // Add new task
                                    print(
                                      'Adding new task for user: ${_currentUser!.uid}',
                                    );
                                    taskData['userId'] = _currentUser!.uid;
                                    taskData['createdAt'] =
                                        FieldValue.serverTimestamp();

                                    final docRef = await _firestore
                                        .collection('users')
                                        .doc(_currentUser!.uid)
                                        .collection('tasks')
                                        .add(taskData);
                                    print(
                                      'Task added successfully with ID: ${docRef.id}',
                                    );
                                  } else {
                                    // Update existing task
                                    print('Updating task: ${task['id']}');
                                    await _firestore
                                        .collection('users')
                                        .doc(_currentUser!.uid)
                                        .collection('tasks')
                                        .doc(task['id'])
                                        .update(taskData);
                                    print('Task updated successfully');
                                  }

                                  await _loadTasks();
                                  Navigator.of(context).pop();

                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          task == null
                                              ? 'Task added successfully'
                                              : 'Task updated successfully',
                                        ),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  print('Error saving task: $e');
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Error saving task: $e'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    Theme.of(context).colorScheme.primary,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                task == null ? 'Add Task' : 'Update Task',
                                style: const TextStyle(color: Colors.black),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDropdownField(
    String label,
    String value,
    List<DropdownMenuItem<String>> items,
    Function(String?) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: Colors.grey[50],
          ),
          items: items,
          onChanged: onChanged,
          dropdownColor: Colors.white,
          style: TextStyle(color: Colors.black),
        ),
      ],
    );
  }

  List<Map<String, dynamic>> get _filteredTasks {
    switch (_filterStatus) {
      case 'pending':
        return _tasks.where((task) => !task['isCompleted']).toList();
      case 'completed':
        return _tasks.where((task) => task['isCompleted']).toList();
      default:
        return _tasks;
    }
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'work':
        return Colors.blue;
      case 'personal':
        return Colors.purple;
      case 'study':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmallScreen = constraints.maxWidth < 600;
        final isVerySmallScreen = constraints.maxWidth < 400;
        final padding = isSmallScreen ? 16.0 : 24.0;

        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                // Header
                Container(
                  padding: EdgeInsets.all(padding),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(20),
                      bottomRight: Radius.circular(20),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.task_alt,
                            size: isSmallScreen ? 24 : 32,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'My Tasks',
                              style: Theme.of(
                                context,
                              ).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Filter buttons - horizontal scrollable layout
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildFilterChip('all', 'All', Icons.list),
                            const SizedBox(width: 12),
                            _buildFilterChip(
                              'pending',
                              'Pending',
                              Icons.schedule,
                            ),
                            const SizedBox(width: 12),
                            _buildFilterChip(
                              'completed',
                              'Completed',
                              Icons.check_circle,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Task list
                Expanded(
                  child:
                      _isLoading
                          ? const Center(child: CircularProgressIndicator())
                          : _filteredTasks.isEmpty
                          ? _buildEmptyState()
                          : ListView.builder(
                            padding: EdgeInsets.all(padding),
                            itemCount: _filteredTasks.length,
                            itemBuilder: (context, index) {
                              final task = _filteredTasks[index];
                              return _buildTaskCard(
                                task,
                                isSmallScreen,
                                isVerySmallScreen,
                              );
                            },
                          ),
                ),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _addTask,
            icon: const Icon(Icons.add, color: Colors.black),
            label: const Text(
              'Add Tasks',
              style: TextStyle(color: Colors.black),
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.black,
          ),
        );
      },
    );
  }

  Widget _buildFilterChip(String value, String label, IconData icon) {
    final isSelected = _filterStatus == value;
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() {
              _filterStatus = value;
            });
          },
          borderRadius: BorderRadius.circular(25),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color:
                  isSelected
                      ? Theme.of(context).colorScheme.primary
                      : Colors.grey[100],
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color:
                    isSelected
                        ? Theme.of(context).colorScheme.primary
                        : Colors.grey[300]!,
                width: 1.5,
              ),
              boxShadow:
                  isSelected
                      ? [
                        BoxShadow(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                      : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: isSelected ? Colors.white : Colors.grey[600],
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.grey[700],
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.task_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            _filterStatus == 'all'
                ? 'No tasks yet'
                : _filterStatus == 'pending'
                ? 'No pending tasks'
                : 'No completed tasks',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            _filterStatus == 'all'
                ? 'Tap the + button to add your first task'
                : 'Try changing the filter or add new tasks',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTaskCard(
    Map<String, dynamic> task,
    bool isSmallScreen,
    bool isVerySmallScreen,
  ) {
    final dueDate = (task['dueDate'] as Timestamp).toDate();
    final isOverdue = dueDate.isBefore(DateTime.now()) && !task['isCompleted'];
    final isCompleted = task['isCompleted'] ?? false;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: () => _editTask(task),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Checkbox
                  Checkbox(
                    value: isCompleted,
                    onChanged:
                        (value) => _toggleTaskStatus(task['id'], isCompleted),
                    activeColor: Theme.of(context).colorScheme.primary,
                  ),

                  // Task title and description
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task['title'],
                          style: TextStyle(
                            fontSize: isSmallScreen ? 16 : 18,
                            fontWeight: FontWeight.bold,
                            decoration:
                                isCompleted ? TextDecoration.lineThrough : null,
                            color: isCompleted ? Colors.grey : null,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                        ),
                        if (task['description']?.isNotEmpty == true) ...[
                          const SizedBox(height: 4),
                          Text(
                            task['description'],
                            style: TextStyle(
                              fontSize: isSmallScreen ? 14 : 16,
                              color: Colors.grey[600],
                              decoration:
                                  isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Priority indicator - only show on larger screens
                  if (!isVerySmallScreen) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getPriorityColor(
                          task['priority'],
                        ).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _getPriorityColor(task['priority']),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        task['priority'].toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: _getPriorityColor(task['priority']),
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 12),

              // Bottom row with category, due date, and actions - use Wrap for better responsiveness
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  // Category chip
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getCategoryColor(
                        task['category'],
                      ).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      task['category'].toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: _getCategoryColor(task['category']),
                      ),
                    ),
                  ),

                  // Due date
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 14,
                        color: isOverdue ? Colors.red : Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          DateFormat('MMM dd, yyyy').format(dueDate),
                          style: TextStyle(
                            fontSize: 12,
                            color: isOverdue ? Colors.red : Colors.grey[600],
                            fontWeight:
                                isOverdue ? FontWeight.bold : FontWeight.normal,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isOverdue) ...[
                        const SizedBox(width: 4),
                        Text(
                          '(Overdue)',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ],
                  ),

                  // Priority indicator for very small screens
                  if (isVerySmallScreen) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _getPriorityColor(
                          task['priority'],
                        ).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _getPriorityColor(task['priority']),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        task['priority'].toUpperCase(),
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                          color: _getPriorityColor(task['priority']),
                        ),
                      ),
                    ),
                  ],

                  // Action buttons
                  if (!isSmallScreen) ...[
                    IconButton(
                      onPressed: () => _editTask(task),
                      icon: const Icon(Icons.edit, size: 18),
                      tooltip: 'Edit task',
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                    ),

                    IconButton(
                      onPressed: () => _showDeleteDialog(task['id']),
                      icon: const Icon(Icons.delete, size: 18),
                      tooltip: 'Delete task',
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                    ),
                  ] else ...[
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, size: 18),
                      onSelected: (value) {
                        if (value == 'edit') {
                          _editTask(task);
                        } else if (value == 'delete') {
                          _showDeleteDialog(task['id']);
                        }
                      },
                      itemBuilder:
                          (context) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit),
                                  SizedBox(width: 8),
                                  Text('Edit'),
                                ],
                              ),
                            ),

                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete),
                                  SizedBox(width: 8),
                                  Text('Delete'),
                                ],
                              ),
                            ),
                          ],
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showDeleteDialog(String taskId) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Task'),
          content: const Text('Are you sure you want to delete this task?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _deleteTask(taskId);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }
}
