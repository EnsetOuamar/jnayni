import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/models/daily_entry.dart';
import '../../data/models/worker.dart';
import '../../data/repositories/entry_repository.dart';
import '../../providers/daily_provider.dart';

/// Opens the details page and refreshes the home screen afterwards.
Future<void> openWorkerDetails(BuildContext context, Worker w) async {
  final daily = context.read<DailyProvider>();
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => WorkerDetailScreen(worker: w)),
  );
  await daily.refreshPaid();
}

class WorkerDetailScreen extends StatefulWidget {
  const WorkerDetailScreen({super.key, required this.worker});
  final Worker worker;

  @override
  State<WorkerDetailScreen> createState() => _WorkerDetailScreenState();
}

class _WorkerDetailScreenState extends State<WorkerDetailScreen> {
  final _repo = EntryRepository();
  List<DailyEntry> _entries = [];
  bool _loading = true;
  int _filter = 0; // 0 = all, 1 = unpaid, 2 = paid

  static final _green = Colors.green.shade700;
  static final _orange = Colors.orange.shade800;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final e = await _repo.entriesForWorker(widget.worker.id!);
    if (!mounted) return;
    setState(() {
      _entries = e;
      _loading = false;
    });
  }

  String _subtitle(DailyEntry e) {
    final parts = <String>[];
    if (e.boxes > 0) parts.add('${e.boxes} صندوق × ${formatMad(e.priceCents)}');
    if (e.loadingCents > 0) parts.add('تحميل ${formatMad(e.loadingCents)}');
    return parts.join(' + ');
  }

  String _dayLabel(DateTime d) => DateFormat('EEEE d MMMM yyyy', 'ar').format(d);

  Future<bool> _confirm(String title, String body, String okLabel) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body, style: const TextStyle(fontSize: 18)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(110, 48)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(okLabel),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _toggle(DailyEntry e) async {
    final ok = e.isPaid
        ? await _confirm('إلغاء الدفع', 'هل تريد إرجاع يوم ${_dayLabel(e.date)} إلى "غير مدفوع"؟', 'نعم')
        : await _confirm(
            'تأكيد الدفع',
            'تم دفع ${formatMad(e.earningsCents)} عن يوم ${_dayLabel(e.date)}؟',
            'تم الدفع');
    if (!ok) return;
    await _repo.setPaid(e.id!, !e.isPaid);
    await _load();
  }

  Future<void> _payAll(int owedCents) async {
    final ok = await _confirm(
        'دفع كل المتبقي',
        'تأكيد دفع ${formatMad(owedCents)} لـ ${widget.worker.name}؟',
        'تم الدفع');
    if (!ok) return;
    await _repo.payAllUnpaid(widget.worker.id!);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final totalBoxes = _entries.fold<int>(0, (a, e) => a + e.boxes);
    final earned = _entries.fold<int>(0, (a, e) => a + e.earningsCents);
    final paid = _entries
        .where((e) => e.isPaid)
        .fold<int>(0, (a, e) => a + e.earningsCents);
    final owed = earned - paid;

    final shown = _entries.where((e) {
      if (_filter == 1) return !e.isPaid;
      if (_filter == 2) return e.isPaid;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(widget.worker.name)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Card(
                  margin: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _Stat('الصناديق', '$totalBoxes', null),
                            _Stat('المجموع', formatMad(earned), null),
                            _Stat('مدفوع', formatMad(paid), _green),
                          ],
                        ),
                        const Divider(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('المتبقي (غير مدفوع)',
                                style: theme.textTheme.titleMedium),
                            Text(formatMad(owed),
                                style: theme.textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: owed > 0 ? _orange : _green)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 0, label: Text('الكل')),
                        ButtonSegment(value: 1, label: Text('غير مدفوع')),
                        ButtonSegment(value: 2, label: Text('مدفوع')),
                      ],
                      selected: {_filter},
                      onSelectionChanged: (s) =>
                          setState(() => _filter = s.first),
                    ),
                  ),
                ),
                Expanded(
                  child: shown.isEmpty
                      ? const Center(
                          child: Text('لا توجد أيام',
                              style: TextStyle(fontSize: 18)))
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 12),
                          itemCount: shown.length,
                          itemBuilder: (_, i) {
                            final e = shown[i];
                            final color = e.isPaid ? _green : _orange;
                            return Card(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              child: ListTile(
                                onTap: () => _toggle(e),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 6),
                                leading: Icon(
                                    e.isPaid
                                        ? Icons.check_circle
                                        : Icons.schedule,
                                    color: color,
                                    size: 32),
                                title: Text(_dayLabel(e.date),
                                    style: const TextStyle(fontSize: 17)),
                                subtitle: Text(_subtitle(e)),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(formatMad(e.earningsCents),
                                        style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold)),
                                    Text(e.isPaid ? 'مدفوع' : 'غير مدفوع',
                                        style: TextStyle(
                                            color: color,
                                            fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      bottomNavigationBar: (!_loading && owed > 0)
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  icon: const Icon(Icons.payments),
                  label: Text('دفع كل المتبقي (${formatMad(owed)})'),
                  onPressed: () => _payAll(owed),
                ),
              ),
            )
          : null,
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(label, style: t.bodyMedium),
        const SizedBox(height: 4),
        Text(value,
            style: t.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }
}
