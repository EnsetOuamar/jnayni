import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/models/worker.dart';
import '../../providers/daily_provider.dart';
import '../../providers/workers_provider.dart';
import 'worker_detail_screen.dart';
import 'workers_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final daily = context.watch<DailyProvider>();
    final workers = context.watch<WorkersProvider>().workers;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تسجيل الإنتاج'),
        actions: [
          IconButton(
            tooltip: 'العمال',
            icon: const Icon(Icons.groups),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const WorkersScreen())),
          ),
        ],
      ),
      body: Column(
        children: [
          _PriceCard(
            priceCents: daily.priceCents,
            editable: daily.isToday,
            onSave: (cents) async {
              await context.read<DailyProvider>().setPrice(cents);
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('تم حفظ السعر')));
              }
            },
          ),
          const _DateBar(),
          Expanded(
            child: daily.loading
                ? const Center(child: CircularProgressIndicator())
                : workers.isEmpty
                    ? const _NoWorkers()
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 12),
                        itemCount: workers.length + 1,
                        itemBuilder: (_, i) => i == 0
                            ? _LoadingCard(workers: workers)
                            : _WorkerRow(worker: workers[i - 1]),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: workers.isEmpty ? null : const _BottomBar(),
    );
  }
}

// ---------------------------------------------------------------- price
class _PriceCard extends StatefulWidget {
  const _PriceCard({
    required this.priceCents,
    required this.editable,
    required this.onSave,
  });
  final int priceCents;
  final bool editable;
  final Future<void> Function(int cents) onSave;

  @override
  State<_PriceCard> createState() => _PriceCardState();
}

class _PriceCardState extends State<_PriceCard> {
  late final TextEditingController _ctrl;

  /// The price is locked by default; the user unlocks it on purpose.
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: madToField(widget.priceCents));
  }

  @override
  void didUpdateWidget(covariant _PriceCard old) {
    super.didUpdateWidget(old);
    if (old.priceCents != widget.priceCents) {
      _ctrl.text = madToField(widget.priceCents);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _askUnlock() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل السعر'),
        content: const Text(
            'هل تريد تغيير سعر الصندوق؟\nالسعر الجديد يطبق من اليوم فقط، والأيام السابقة لا تتغير.',
            style: TextStyle(fontSize: 18)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(110, 48)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('نعم، تعديل'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) setState(() => _unlocked = true);
  }

  Future<void> _save() async {
    final cents = parseMadToCents(_ctrl.text);
    if (cents == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('أدخل سعراً صحيحاً')));
      return;
    }
    FocusScope.of(context).unfocus();
    await widget.onSave(cents);
    if (mounted) setState(() => _unlocked = false); // lock again
  }

  void _cancel() {
    FocusScope.of(context).unfocus();
    _ctrl.text = madToField(widget.priceCents);
    setState(() => _unlocked = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Past days: read-only.
    if (!widget.editable) {
      return Card(
        margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Icon(Icons.sell_outlined),
              const SizedBox(width: 8),
              Text('سعر الصندوق في هذا اليوم: ${formatMad(widget.priceCents)}',
                  style: theme.textTheme.titleMedium),
            ],
          ),
        ),
      );
    }

    // No price yet (0) -> go straight to editing so the user can set it.
    final editing = _unlocked || widget.priceCents == 0;

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: editing
            ? Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      autofocus: _unlocked,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold),
                      decoration: const InputDecoration(
                        labelText: 'سعر الصندوق الواحد',
                        suffixText: 'د.م.',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _save(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(90, 56)),
                    onPressed: _save,
                    child: const Text('حفظ'),
                  ),
                  if (widget.priceCents != 0)
                    IconButton(
                      tooltip: 'إلغاء',
                      iconSize: 28,
                      icon: const Icon(Icons.close),
                      onPressed: _cancel,
                    ),
                ],
              )
            : Row(
                children: [
                  Icon(Icons.lock_outline, color: theme.colorScheme.outline),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('سعر الصندوق: ${formatMad(widget.priceCents)}',
                        style: theme.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold)),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(100, 48)),
                    icon: const Icon(Icons.edit),
                    label: const Text('تعديل'),
                    onPressed: _askUnlock,
                  ),
                ],
              ),
      ),
    );
  }
}

// ----------------------------------------------------------------- date
class _DateBar extends StatelessWidget {
  const _DateBar();

  @override
  Widget build(BuildContext context) {
    final daily = context.watch<DailyProvider>();
    final label = DateFormat('EEEE d MMMM yyyy', 'ar').format(daily.date);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          // In RTL the "previous day" arrow points right.
          IconButton(
            iconSize: 32,
            tooltip: 'اليوم السابق',
            icon: const Icon(Icons.chevron_right),
            onPressed: () => context
                .read<DailyProvider>()
                .changeDate(daily.date.subtract(const Duration(days: 1))),
          ),
          Expanded(
            child: TextButton(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: daily.date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );
                if (picked != null && context.mounted) {
                  context.read<DailyProvider>().changeDate(picked);
                }
              },
              child: Text(label, style: const TextStyle(fontSize: 18)),
            ),
          ),
          IconButton(
            iconSize: 32,
            tooltip: 'اليوم التالي',
            icon: const Icon(Icons.chevron_left),
            onPressed: daily.isToday
                ? null
                : () => context
                    .read<DailyProvider>()
                    .changeDate(daily.date.add(const Duration(days: 1))),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- worker
class _WorkerRow extends StatelessWidget {
  const _WorkerRow({required this.worker});
  final Worker worker;

  Future<void> _typeNumber(BuildContext context, int current) async {
    final result = await showDialog<int>(
      context: context,
      builder: (_) => _NumberDialog(name: worker.name, initial: current),
    );
    if (result != null && context.mounted) {
      context.read<DailyProvider>().setBoxes(worker.id!, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final daily = context.watch<DailyProvider>();
    final id = worker.id!;
    final boxes = daily.boxesOf(id);
    final paid = daily.isPaid(id);
    final loading = daily.loadingOf(id);
    final canEdit = !daily.locked && !paid;
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Tap the name -> day-by-day details and paid status.
            Expanded(
              child: InkWell(
                onTap: () => openWorkerDetails(context, worker),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(worker.name,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleLarge?.copyWith(
                                    color: theme.colorScheme.primary)),
                          ),
                          Icon(Icons.chevron_left,
                              color: theme.colorScheme.primary),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: [
                          Text(formatMad(boxes * daily.priceCents + loading),
                              style: theme.textTheme.bodyLarge),
                          if (loading > 0) ...[
                            Icon(Icons.local_shipping_outlined,
                                size: 18, color: theme.colorScheme.primary),
                            Text(formatMad(loading),
                                style: TextStyle(
                                    color: theme.colorScheme.primary)),
                          ],
                          if (paid) ...[
                            const SizedBox(width: 8),
                            Icon(Icons.check_circle,
                                size: 18, color: Colors.green.shade700),
                            const SizedBox(width: 2),
                            Text('مدفوع',
                                style: TextStyle(
                                    color: Colors.green.shade700,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (canEdit) ...[
              IconButton.filledTonal(
                iconSize: 32,
                onPressed:
                    boxes > 0 ? () => daily.setBoxes(id, boxes - 1) : null,
                icon: const Icon(Icons.remove),
              ),
              InkWell(
                onTap: () => _typeNumber(context, boxes),
                child: SizedBox(
                  width: 64,
                  height: 48,
                  child: Center(
                    child:
                        Text('$boxes', style: theme.textTheme.headlineMedium),
                  ),
                ),
              ),
              IconButton.filled(
                iconSize: 32,
                onPressed: () => daily.setBoxes(id, boxes + 1),
                icon: const Icon(Icons.add),
              ),
            ] else ...[
              // Locked: just show the number, no buttons to hit by accident.
              Icon(Icons.lock_outline,
                  size: 20, color: theme.colorScheme.outline),
              const SizedBox(width: 8),
              Text('$boxes', style: theme.textTheme.headlineMedium),
              const SizedBox(width: 8),
              Text('صندوق', style: theme.textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}

class _NumberDialog extends StatefulWidget {
  const _NumberDialog({required this.name, required this.initial});
  final String name;
  final int initial;

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
        text: widget.initial == 0 ? '' : '${widget.initial}');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _ok() {
    final n = int.tryParse(normalizeDigits(_ctrl.text.trim())) ?? 0;
    Navigator.pop(context, n);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('عدد صناديق ${widget.name}'),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 28),
        onSubmitted: (_) => _ok(),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(100, 48)),
          onPressed: _ok,
          child: const Text('تأكيد'),
        ),
      ],
    );
  }
}

// --------------------------------------------------------------- bottom
class _BottomBar extends StatelessWidget {
  const _BottomBar();

  Future<void> _confirmUnlock(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل اليوم'),
        content: const Text('هذا اليوم محفوظ. هل تريد فتحه للتعديل؟',
            style: TextStyle(fontSize: 18)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(110, 48)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('نعم، تعديل'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      context.read<DailyProvider>().unlock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final daily = context.watch<DailyProvider>();
    final theme = Theme.of(context);

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainer,
          border: Border(top: BorderSide(color: theme.dividerColor)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('المجموع: ${daily.totalBoxes} صندوق',
                    style: theme.textTheme.titleMedium),
                Text(formatMad(daily.totalEarningsCents),
                    style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary)),
              ],
            ),
            const SizedBox(height: 10),
            if (daily.locked)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    textStyle: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                icon: const Icon(Icons.lock),
                label: const Text('اليوم محفوظ - تعديل اليوم'),
                onPressed: () => _confirmUnlock(context),
              )
            else
              FilledButton.icon(
                icon: const Icon(Icons.lock),
                label: const Text('حفظ وقفل اليوم'),
                onPressed: () async {
                  await context.read<DailyProvider>().save();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تم حفظ اليوم')));
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------------- loading
/// "تحميل الصناديق": pick the workers who loaded the boxes and give the
/// fixed amount each of them earns for it.
class _LoadingCard extends StatelessWidget {
  const _LoadingCard({required this.workers});
  final List<Worker> workers;

  Future<void> _open(BuildContext context, List<int> selected, int amount) async {
    final daily = context.read<DailyProvider>();
    final res = await showDialog<({Set<int> ids, int cents})>(
      context: context,
      builder: (_) => _LoadingDialog(
        workers: workers,
        initialIds: selected.toSet(),
        initialCents: amount,
        paidIds: workers.map((w) => w.id!).where(daily.isPaid).toSet(),
      ),
    );
    if (res != null && context.mounted) {
      context.read<DailyProvider>().applyLoading(res.ids, res.cents);
    }
  }

  @override
  Widget build(BuildContext context) {
    final daily = context.watch<DailyProvider>();
    final theme = Theme.of(context);
    final ids = workers
        .map((w) => w.id!)
        .where((id) => daily.loadingOf(id) > 0)
        .toList();
    final amount = ids.isEmpty ? 0 : daily.loadingOf(ids.first);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.local_shipping_outlined,
                size: 32, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('تحميل الصناديق',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  Text(
                      ids.isEmpty
                          ? 'لم يتم تحديد عمال'
                          : '${ids.length} عامل × ${formatMad(amount)}',
                      style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(minimumSize: const Size(100, 48)),
              icon: const Icon(Icons.group_add),
              label: const Text('تحديد'),
              // Locked together with the rest of the day.
              onPressed:
                  daily.locked ? null : () => _open(context, ids, amount),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingDialog extends StatefulWidget {
  const _LoadingDialog({
    required this.workers,
    required this.initialIds,
    required this.initialCents,
    required this.paidIds,
  });
  final List<Worker> workers;
  final Set<int> initialIds;
  final int initialCents;
  final Set<int> paidIds;

  @override
  State<_LoadingDialog> createState() => _LoadingDialogState();
}

class _LoadingDialogState extends State<_LoadingDialog> {
  late final TextEditingController _ctrl;
  late final Set<int> _sel;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
        text: widget.initialCents == 0 ? '' : madToField(widget.initialCents));
    _sel = {...widget.initialIds};
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _ok() {
    if (_sel.isEmpty) {
      Navigator.pop(context, (ids: <int>{}, cents: 0)); // clears the loading
      return;
    }
    final cents = parseMadToCents(_ctrl.text);
    if (cents == null || cents == 0) {
      setState(() => _error = 'أدخل سعر التحميل');
      return;
    }
    Navigator.pop(context, (ids: {..._sel}, cents: cents));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('تحميل الصناديق'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _ctrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                labelText: 'سعر التحميل لكل عامل',
                suffixText: 'د.م.',
                errorText: _error,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text('اختر العمال الذين قاموا بالتحميل:',
                  style: Theme.of(context).textTheme.bodyLarge),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final w in widget.workers)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _sel.contains(w.id),
                      title: Text(w.name, style: const TextStyle(fontSize: 18)),
                      subtitle:
                          widget.paidIds.contains(w.id) ? const Text('مدفوع') : null,
                      onChanged: widget.paidIds.contains(w.id)
                          ? null
                          : (v) => setState(() {
                                if (v == true) {
                                  _sel.add(w.id!);
                                } else {
                                  _sel.remove(w.id);
                                }
                              }),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(100, 48)),
          onPressed: _ok,
          child: const Text('تأكيد'),
        ),
      ],
    );
  }
}

class _NoWorkers extends StatelessWidget {
  const _NoWorkers();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.groups_outlined, size: 72),
            const SizedBox(height: 12),
            const Text('لا يوجد عمال بعد', style: TextStyle(fontSize: 20)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const WorkersScreen())),
              child: const Text('إضافة عامل'),
            ),
          ],
        ),
      ),
    );
  }
}
