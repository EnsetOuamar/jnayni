/// Totals for one worker over a period.
class WorkerTotal {
  final int workerId;
  final String workerName;
  final int boxes;
  final int earningsCents;
  const WorkerTotal({
    required this.workerId,
    required this.workerName,
    required this.boxes,
    required this.earningsCents,
  });
}

/// Totals for one day (all workers).
class DayTotal {
  final DateTime date;
  final int boxes;
  final int earningsCents;
  const DayTotal({
    required this.date,
    required this.boxes,
    required this.earningsCents,
  });
}
