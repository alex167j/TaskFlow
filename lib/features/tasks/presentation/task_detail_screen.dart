import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../domain/task.dart';
import 'tasks_view_model.dart';

/// Detalle de una tarea, identificado únicamente por su id.
/// La información proviene del TasksViewModel (que a su vez la obtiene
/// del Repository), nunca de la pantalla de listado.
class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen({required this.taskId, super.key});

  final int taskId;

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  bool _isDeleting = false;
  bool _isUpdating = false;

  bool get _isBusy => _isDeleting || _isUpdating;

  Future<void> _toggleCompleted(Task task, TasksViewModel viewModel) async {
    if (!mounted || _isBusy) return;

    setState(() => _isUpdating = true);
    final failure = await viewModel.toggleCompleted(task.id);

    if (!mounted) return;
    setState(() => _isUpdating = false);

    final messenger = ScaffoldMessenger.of(context);
    if (failure != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('No se pudo actualizar la tarea. ${failure.message}'),
          action: SnackBarAction(
            label: 'Reintentar',
            onPressed: () => _toggleCompleted(task, viewModel),
          ),
        ),
      );
      return;
    }

    messenger.showSnackBar(const SnackBar(content: Text('Tarea actualizada.')));
  }

  Future<void> _confirmDelete(Task task, TasksViewModel viewModel) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Eliminar tarea'),
          content: Text(
            '¿Seguro que quieres eliminar «${task.title}»? '
            'Esta acción no se puede deshacer.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              key: const Key('confirm-delete-button'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    await _deleteTask(task, viewModel);
  }

  /// Ejecuta el DELETE sin volver a pedir confirmación. Se usa también
  /// desde la acción «Reintentar» del SnackBar.
  Future<void> _deleteTask(Task task, TasksViewModel viewModel) async {
    if (!mounted || _isDeleting) return;

    setState(() => _isDeleting = true);
    final failure = await viewModel.deleteTask(task.id);

    if (!mounted) return;
    setState(() => _isDeleting = false);

    final messenger = ScaffoldMessenger.of(context);
    if (failure != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('No se pudo eliminar la tarea. ${failure.message}'),
          action: SnackBarAction(
            label: 'Reintentar',
            onPressed: () => _deleteTask(task, viewModel),
          ),
        ),
      );
      return;
    }

    messenger.showSnackBar(const SnackBar(content: Text('Tarea eliminada.')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TasksViewModel>();
    final task = viewModel.taskById(widget.taskId);

    if (task == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Tarea no encontrada'),
          centerTitle: true,
        ),
        body: const Center(
          child: Text('No existe una tarea con ese identificador.'),
        ),
      );
    }

    final colorScheme = Theme.of(context).colorScheme;
    final statusColor = task.isCompleted
        ? const Color(0xFF2E7D32)
        : colorScheme.primary;

    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de tarea'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(task.title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                task.isCompleted ? Icons.task_alt : Icons.pending,
                color: statusColor,
              ),
              const SizedBox(width: 8),
              Text(task.isCompleted ? 'Completada' : 'Pendiente'),
              const Spacer(),
              Icon(switch (task.priority) {
                TaskPriority.high => Icons.local_fire_department,
                TaskPriority.medium => Icons.remove_circle_outline,
                TaskPriority.low => Icons.arrow_downward,
              }, color: colorScheme.primary),
              const SizedBox(width: 8),
              Text('Prioridad: ${task.priorityName}'),
            ],
          ),
          if (task.dueDate != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.event, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Fecha límite: ${MaterialLocalizations.of(context).formatMediumDate(task.dueDate!)}',
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          Text('Descripción', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(task.description, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 32),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              OutlinedButton.icon(
                key: const Key('toggle-task-button'),
                onPressed: _isBusy
                    ? null
                    : () => _toggleCompleted(task, viewModel),
                icon: Icon(
                  task.isCompleted
                      ? Icons.undo_outlined
                      : Icons.check_circle_outline,
                ),
                label: Text(
                  task.isCompleted
                      ? 'Marcar como pendiente'
                      : 'Marcar como completada',
                ),
              ),
              OutlinedButton.icon(
                key: const Key('edit-task-button'),
                onPressed: _isBusy
                    ? null
                    : () => context.push('/task/${task.id}/edit'),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Editar'),
              ),
              FilledButton.tonalIcon(
                key: const Key('delete-task-button'),
                onPressed: _isBusy
                    ? null
                    : () => _confirmDelete(task, viewModel),
                icon: const Icon(Icons.delete_outline),
                label: Text(_isDeleting ? 'Eliminando…' : 'Eliminar'),
                style: FilledButton.styleFrom(
                  foregroundColor: colorScheme.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
