import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/worker.dart';
import '../../providers/daily_provider.dart';
import '../../providers/workers_provider.dart';
import 'worker_detail_screen.dart';

class WorkersScreen extends StatelessWidget {
  const WorkersScreen({super.key});

  Future<void> _openForm(BuildContext context, {Worker? worker}) async {
    final result = await showDialog<({String name, String phone})>(
      context: context,
      builder: (_) => _WorkerDialog(worker: worker),
    );
    if (result == null || !context.mounted) return;
    final provider = context.read<WorkersProvider>();
    if (worker == null) {
      await provider.add(result.name, result.phone);
    } else {
      await provider.update(worker, name: result.name, phone: result.phone);
    }
  }

  Future<void> _confirmDelete(BuildContext context, Worker w) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف العامل'),
        content: Text(
            'هل تريد حذف ${w.name}؟\nسيبقى سجله القديم محفوظاً في التقارير.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(
                minimumSize: const Size(100, 48),
                backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<WorkersProvider>().remove(w.id!);
      // Refresh today's screen so the deleted worker disappears from it.
      if (context.mounted) await context.read<DailyProvider>().load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final workers = context.watch<WorkersProvider>().workers;

    return Scaffold(
      appBar: AppBar(title: const Text('العمال')),
      body: workers.isEmpty
          ? const Center(
              child: Text('لا يوجد عمال بعد', style: TextStyle(fontSize: 20)))
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: workers.length,
              itemBuilder: (_, i) {
                final w = workers[i];
                return Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: ListTile(
                    onTap: () => openWorkerDetails(context, w),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    leading: CircleAvatar(
                      radius: 26,
                      child: Text(w.name.characters.first,
                          style: const TextStyle(fontSize: 22)),
                    ),
                    title: Text(w.name, style: const TextStyle(fontSize: 20)),
                    subtitle: w.phone == null ? null : Text(w.phone!),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'تعديل',
                          icon: const Icon(Icons.edit),
                          onPressed: () => _openForm(context, worker: w),
                        ),
                        IconButton(
                          tooltip: 'حذف',
                          icon: Icon(Icons.delete,
                              color: Theme.of(context).colorScheme.error),
                          onPressed: () => _confirmDelete(context, w),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.person_add),
        label: const Text('إضافة عامل', style: TextStyle(fontSize: 18)),
      ),
    );
  }
}

class _WorkerDialog extends StatefulWidget {
  const _WorkerDialog({this.worker});
  final Worker? worker;

  @override
  State<_WorkerDialog> createState() => _WorkerDialogState();
}

class _WorkerDialogState extends State<_WorkerDialog> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.worker?.name ?? '');
    _phone = TextEditingController(text: widget.worker?.phone ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _submit() {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'الاسم مطلوب');
      return;
    }
    Navigator.pop(context, (name: _name.text, phone: _phone.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.worker == null ? 'إضافة عامل' : 'تعديل العامل'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'الاسم',
              errorText: _error,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'رقم الهاتف (اختياري)',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(100, 48)),
          onPressed: _submit,
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}
