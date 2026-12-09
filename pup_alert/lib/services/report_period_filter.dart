import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/accessibility_settings.dart';
import '../models/report_model.dart';

/// A Year / Month / Day period used to filter reports.
/// Leave a part null to mean "all": year only = whole year,
/// year + month = whole month, year + month + day = that single day.
class ReportPeriod {
  final int? year;
  final int? month; // 1-12
  final int? day;

  const ReportPeriod({this.year, this.month, this.day});

  /// The active window (end is exclusive), or null for All Time.
  DateTimeRange? get range {
    final y = year;
    if (y == null) return null;
    final m = month;
    if (m == null) {
      return DateTimeRange(start: DateTime(y), end: DateTime(y + 1));
    }
    final d = day;
    if (d == null) {
      return DateTimeRange(start: DateTime(y, m), end: DateTime(y, m + 1));
    }
    return DateTimeRange(start: DateTime(y, m, d), end: DateTime(y, m, d + 1));
  }

  bool get isAllTime => year == null;

  String get label {
    final y = year;
    if (y == null) return 'All Time';
    final m = month;
    if (m == null) return '$y';
    final d = day;
    if (d == null) return DateFormat('MMMM yyyy').format(DateTime(y, m));
    return DateFormat('MMMM d, yyyy').format(DateTime(y, m, d));
  }

  /// Whether a millisecond timestamp falls inside this period.
  bool contains(int timestamp) {
    final r = range;
    if (r == null) return true;
    if (timestamp <= 0) return false;
    return timestamp >= r.start.millisecondsSinceEpoch &&
        timestamp < r.end.millisecondsSinceEpoch;
  }

  List<Report> apply(List<Report> reports) =>
      isAllTime ? reports : reports.where((r) => contains(r.timestamp)).toList();
}

/// Shared by Campus Analytics and Campus Reports, so choosing a date in one
/// filters the other too.
final ValueNotifier<ReportPeriod> reportPeriodFilter = ValueNotifier(
  const ReportPeriod(),
);

/// Years that have reports (plus the current year), newest first.
List<int> availableReportYears(List<Report> reports) {
  final years = <int>{
    DateTime.now().year,
    for (final r in reports)
      if (r.timestamp > 0) DateTime.fromMillisecondsSinceEpoch(r.timestamp).year,
  }.toList()..sort((a, b) => b.compareTo(a));
  return years;
}

/// "Go to: [Year ▾] [Month ▾] [Day ▾]" filter, like Facebook's post filters.
class ReportPeriodFilterBar extends StatelessWidget {
  final AccessibilitySettings settings;
  final List<int> availableYears;
  final int shownCount;
  final int allCount;

  const ReportPeriodFilterBar({
    super.key,
    required this.settings,
    required this.availableYears,
    required this.shownCount,
    required this.allCount,
  });

  static const _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  Widget _dropdown<T>({
    required String hint,
    required T? value,
    required List<T> options,
    required String Function(T) labelOf,
    required ValueChanged<T?>? onChanged,
  }) {
    final enabled = onChanged != null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: settings.cardColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: value != null ? settings.accentColor : settings.borderColor,
        ),
      ),
      child: DropdownButton<T?>(
        value: value,
        isDense: true,
        underline: const SizedBox(),
        dropdownColor: settings.cardColor,
        menuMaxHeight: 320,
        iconEnabledColor: settings.primaryTextColor,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: settings.primaryTextColor,
        ),
        disabledHint: Text(
          hint,
          style: TextStyle(fontSize: 13, color: settings.secondaryTextColor),
        ),
        items: [
          DropdownMenuItem<T?>(value: null, child: Text(hint)),
          ...options.map(
            (o) => DropdownMenuItem<T?>(value: o, child: Text(labelOf(o))),
          ),
        ],
        onChanged: enabled ? onChanged : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ReportPeriod>(
      valueListenable: reportPeriodFilter,
      builder: (context, period, _) {
        final years = [...availableYears];
        if (period.year != null && !years.contains(period.year)) {
          years.add(period.year!);
          years.sort((a, b) => b.compareTo(a));
        }
        final daysInMonth = (period.year != null && period.month != null)
            ? DateTime(period.year!, period.month! + 1, 0).day
            : 31;

        return Card(
          color: settings.cardColor,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(settings.cardBorderRadius),
            side: BorderSide(color: settings.borderColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.filter_alt_outlined,
                      color: settings.accentColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Report Filters',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: settings.primaryTextColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Use filters to find reports from a specific year, month, or day.',
                  style: TextStyle(
                    fontSize: 12,
                    color: settings.secondaryTextColor,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Go to:',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: settings.primaryTextColor,
                      ),
                    ),
                    _dropdown<int>(
                      hint: 'Year',
                      value: period.year,
                      options: years,
                      labelOf: (y) => '$y',
                      onChanged: (y) => reportPeriodFilter.value =
                          ReportPeriod(year: y),
                    ),
                    _dropdown<int>(
                      hint: 'Month',
                      value: period.month,
                      options: List.generate(12, (i) => i + 1),
                      labelOf: (m) => _monthNames[m - 1],
                      onChanged: period.year == null
                          ? null
                          : (m) => reportPeriodFilter.value = ReportPeriod(
                              year: period.year,
                              month: m,
                            ),
                    ),
                    _dropdown<int>(
                      hint: 'Day',
                      value: (period.day != null && period.day! <= daysInMonth)
                          ? period.day
                          : null,
                      options: List.generate(daysInMonth, (i) => i + 1),
                      labelOf: (d) => '$d',
                      onChanged: period.month == null
                          ? null
                          : (d) => reportPeriodFilter.value = ReportPeriod(
                              year: period.year,
                              month: period.month,
                              day: d,
                            ),
                    ),
                    if (!period.isAllTime)
                      TextButton.icon(
                        onPressed: () =>
                            reportPeriodFilter.value = const ReportPeriod(),
                        icon: const Icon(Icons.close, size: 16),
                        label: const Text('Clear'),
                        style: TextButton.styleFrom(
                          foregroundColor: settings.accentColor,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Showing $shownCount of $allCount incidents · ${period.label}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: settings.secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
