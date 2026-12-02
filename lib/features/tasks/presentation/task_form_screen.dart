import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../domain/task.dart';
import 'tasks_view_model.dart';

/// Formulario para crear o editar una tarea.
///
/// Solo captura y valida datos locales; no hace HTTP. Al confirmar, invoca
/// la operación correspondiente del ViewModel (POST o PATCH a través del
/// Repository) y vuelve a la pantalla anterior si la API responde bien.
class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({super.key, this.initialTask});

  /// Tarea a editar. Si es `null`, el formulario crea una tarea nueva.
  final Task? initialTask;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  TaskPriority? _priority;
  late TaskStatus _status;
  DateTime? _dueDate;
  bool _isSaving = false;

  bool get _isEditing => widget.initialTask != null;

  @override
  void initState() {
    super.initState();
    final task = widget.initialTask;
    _titleController = TextEditingController(text: task?.title ?? '');
    _descriptionController = TextEditingController(
      text: task?.description ?? '',
    );
    _priority = task?.priority;
    _status = task?.status ?? TaskStatus.pending;
    _dueDate = task?.dueDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final today = DateTime.now();
    final firstDate = DateTime(today.year, today.month, today.day);
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? firstDate,
      firstDate: firstDate,
      lastDate: DateTime(today.year + 1, 12, 31),
      helpText: 'Selecciona la fecha límite',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
      fieldLabelText: 'Fecha límite',
    );

    if (!mounted || selected == null) return;
    setState(() => _dueDate = selected);
  }

  Future<void> _submit() async {
    if (!mounted || _isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final viewModel = context.read<TasksViewModel>();
    final original = widget.initialTask;
    final description = _descriptionController.text.trim();

    final task = Task(
      id: original?.id ?? viewModel.nextTaskId,
      title: _titleController.text.trim(),
      description: description.isEmpty ? 'Sin descripción' : description,
      priority: _priority!,
      status: _status,
      userId: original?.userId ?? 1,
      dueDate: _dueDate,
    );

    setState(() => _isSaving = true);

    final failure = original == null
        ? await viewModel.createTask(task)
        : await viewModel.updateTask(task);

    if (!mounted) return;
    setState(() => _isSaving = false);

    final messenger = ScaffoldMessenger.of(context);
    if (failure != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('No se pudo guardar la tarea. ${failure.message}'),
          action: SnackBarAction(label: 'Reintentar', onPressed: _submit),
        ),
      );
      return;
    }

    messenger.showSnackBar(
      SnackBar(
        content: Text(_isEditing ? 'Tarea actualizada.' : 'Tarea creada.'),
      ),
    );
    context.pop();
  }

  String _priorityLabel(TaskPriority priority) => switch (priority) {
    TaskPriority.high => 'Alta',
    TaskPriority.medium => 'Media',
    TaskPriority.low => 'Baja',
  };

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar tarea' : 'Nueva tarea'),
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              _isEditing ? 'Modifica los datos y guarda los cambios.' : 'Completa los datos. El título y la prioridad son obligatorios.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('task-title-field'),
              controller: _titleController,
              textInputAction: TextInputAction.next,
              maxLength: 80,
              decoration: const InputDecoration(
                labelText: 'Título *',
                hintText: 'Por ejemplo: Entregar informe del taller',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final title = value?.trim() ?? '';
                if (title.isEmpty) {
                  return 'Escribe un título para la tarea.';
                }
                if (title.length < 3) {
                  return 'Usa al menos 3 caracteres.';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('task-description-field'),
              controller: _descriptionController,
              minLines: 3,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Descripción (opcional)',
                hintText: 'Detalla qué debes hacer',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 20),
            FormField<TaskPriority>(
              key: const Key('task-priority-field'),
              initialValue: _priority,
              validator: (value) =>
                  value == null ? 'Selecciona una prioridad.' : null,
              builder: (state) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Prioridad *',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final priority in TaskPriority.values)
                          ChoiceChip(
                            key: Key('priority-${priority.name}'),
                            label: Text(_priorityLabel(priority)),
                            selected: state.value == priority,
                            onSelected: (selected) {
                              final value = selected ? priority : null;
                              state.didChange(value);
                              setState(() => _priority = value);
                            },
                          ),
                      ],
                    ),
                    if (state.hasError)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          state.errorText!,
                          style: TextStyle(
                            color: colorScheme.error,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            if (_isEditing) ...[
              const SizedBox(height: 20),
              Text('Estado', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final status in TaskStatus.values)
                    ChoiceChip(
                      key: Key('status-${status.name}'),
                      label: Text(
                        status == TaskStatus.completed
                            ? 'Completada'
                            : 'Pendiente',
                      ),
                      selected: _status == status,
                      onSelected: _isSaving
                          ? null
                          : (selected) {
                              if (selected) {
                                setState(() => _status = status);
                              }
                            },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Text(
              'Fecha límite (opcional)',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isSaving ? null : _pickDueDate,
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      _dueDate == null
                          ? 'Sin fecha'
                          : MaterialLocalizations.of(context)
                                .formatMediumDate(_dueDate!),
                    ),
                  ),
                ),
                if (_dueDate != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Quitar fecha',
                    onPressed: _isSaving
                        ? null
                        : () => setState(() => _dueDate = null),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              key: const Key('save-task-button'),
              onPressed: _isSaving ? null : _submit,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                _isSaving
                    ? 'Guardando…'
                    : _isEditing
                    ? 'Guardar cambios'
                    : 'Guardar',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
