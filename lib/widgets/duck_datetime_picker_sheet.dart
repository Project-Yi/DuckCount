import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme/duck_colors.dart';
import '../theme/duck_typography.dart';
import '../utils/date_utils.dart';

/// 从底部滑出的奶油风「日期 / 时刻」上下滚动选择器：
/// - 默认显示「左年 / 中月 / 右日」三列上下滚动滚轮，日期上限锁定至今天（不可选择未来日期），
///   滚轮下方显示可点击的「时刻」切换栏；
/// - 点击「时刻」后，上方显示可点击的「日期」切换栏，下方切换为「时 / 分」双列上下滚动滚轮；
/// - 最底部始终固定保留「取消」与「确认」按钮。
Future<DateTime?> showDuckDateTimePickerSheet(
  BuildContext context, {
  required DateTime initialDateTime,
  int minYear = 2015,
  DateTime? maxDate,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => DuckDateTimePickerSheet(
      initialDateTime: initialDateTime,
      minYear: minYear,
      maxDate: maxDate,
    ),
  );
}

enum _PickerMode { date, time }

class DuckDateTimePickerSheet extends StatefulWidget {
  const DuckDateTimePickerSheet({
    super.key,
    required this.initialDateTime,
    this.minYear = 2015,
    this.maxDate,
  });

  final DateTime initialDateTime;
  final int minYear;
  final DateTime? maxDate;

  @override
  State<DuckDateTimePickerSheet> createState() =>
      _DuckDateTimePickerSheetState();
}

class _DuckDateTimePickerSheetState extends State<DuckDateTimePickerSheet> {
  _PickerMode _mode = _PickerMode.date;

  late final DateTime _maxDate;
  late final int _minYear;

  late int _year;
  late int _month;
  late int _day;
  late int _hour;
  late int _minute;
  bool _isClampingJump = false;

  FixedExtentScrollController? _yearCtrl;
  FixedExtentScrollController? _monthCtrl;
  FixedExtentScrollController? _dayCtrl;
  FixedExtentScrollController? _hourCtrl;
  FixedExtentScrollController? _minuteCtrl;

  @override
  void initState() {
    super.initState();
    _maxDate = DuckDateUtils.dateOnly(widget.maxDate ?? DateTime.now());
    _minYear = math.min(widget.minYear, _maxDate.year);

    final dt = widget.initialDateTime;
    _year = dt.year.clamp(_minYear, _maxDate.year);
    _month = dt.month.clamp(1, _maxMonthFor(_year));
    _day = dt.day.clamp(1, _maxDayFor(_year, _month));
    _hour = dt.hour.clamp(0, 23);
    _minute = dt.minute.clamp(0, 59);
    _createDateControllers();
  }

  static int _daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  int _maxMonthFor(int year) => year >= _maxDate.year ? _maxDate.month : 12;

  int _maxDayFor(int year, int month) {
    final monthDays = _daysInMonth(year, month);
    if (year >= _maxDate.year && month >= _maxDate.month) {
      return math.min(monthDays, _maxDate.day);
    }
    return monthDays;
  }

  void _createDateControllers() {
    _yearCtrl = FixedExtentScrollController(initialItem: _year - _minYear);
    _monthCtrl = FixedExtentScrollController(initialItem: _month - 1);
    _dayCtrl = FixedExtentScrollController(initialItem: _day - 1);
  }

  void _createTimeControllers() {
    _hourCtrl = FixedExtentScrollController(initialItem: _hour);
    _minuteCtrl = FixedExtentScrollController(initialItem: _minute);
  }

  void _disposeControllersList(List<FixedExtentScrollController?> list) {
    for (final c in list) {
      c?.dispose();
    }
  }

  @override
  void dispose() {
    _disposeControllersList([
      _yearCtrl,
      _monthCtrl,
      _dayCtrl,
      _hourCtrl,
      _minuteCtrl,
    ]);
    super.dispose();
  }

  void _switchMode(_PickerMode next) {
    if (_mode == next) return;
    HapticFeedback.selectionClick();
    if (next == _PickerMode.time) {
      final stale = [_yearCtrl, _monthCtrl, _dayCtrl];
      _yearCtrl = null;
      _monthCtrl = null;
      _dayCtrl = null;
      _createTimeControllers();
      setState(() => _mode = _PickerMode.time);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _disposeControllersList(stale);
      });
    } else {
      final stale = [_hourCtrl, _minuteCtrl];
      _hourCtrl = null;
      _minuteCtrl = null;
      _createDateControllers();
      setState(() => _mode = _PickerMode.date);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _disposeControllersList(stale);
      });
    }
  }

  void _jumpIfNeeded(FixedExtentScrollController? ctrl, int targetIndex) {
    if (ctrl == null || !ctrl.hasClients) return;
    if (ctrl.selectedItem == targetIndex) return;
    _isClampingJump = true;
    try {
      ctrl.jumpToItem(targetIndex);
    } finally {
      _isClampingJump = false;
    }
  }

  void _onYearChanged(int index) {
    if (_isClampingJump) return;
    final nextYear = (_minYear + index).clamp(_minYear, _maxDate.year);
    if (_year == nextYear) return;
    HapticFeedback.selectionClick();

    final maxMonth = _maxMonthFor(nextYear);
    final clampedMonth = _month.clamp(1, maxMonth);
    final maxDays = _maxDayFor(nextYear, clampedMonth);
    final clampedDay = _day.clamp(1, maxDays);

    setState(() {
      _year = nextYear;
      _month = clampedMonth;
      _day = clampedDay;
    });
    _jumpIfNeeded(_monthCtrl, clampedMonth - 1);
    _jumpIfNeeded(_dayCtrl, clampedDay - 1);
  }

  void _onMonthChanged(int index) {
    if (_isClampingJump) return;
    final maxMonth = _maxMonthFor(_year);
    final nextMonth = (index + 1).clamp(1, maxMonth);
    if (_month == nextMonth) return;
    HapticFeedback.selectionClick();

    final maxDays = _maxDayFor(_year, nextMonth);
    final clampedDay = _day.clamp(1, maxDays);

    setState(() {
      _month = nextMonth;
      _day = clampedDay;
    });
    _jumpIfNeeded(_dayCtrl, clampedDay - 1);
  }

  void _onDayChanged(int index) {
    if (_isClampingJump) return;
    final maxDays = _maxDayFor(_year, _month);
    final nextDay = (index + 1).clamp(1, maxDays);
    if (_day == nextDay) return;
    HapticFeedback.selectionClick();
    setState(() => _day = nextDay);
  }

  String get _formattedDate => '$_year年$_month月$_day日';

  String get _formattedTime =>
      '${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 10, 20, 18 + bottomPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: dc.borderHairline,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  _mode == _PickerMode.date ? '选择日期' : '选择时刻',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: dc.textPrimary,
                  ),
                ),
                const Spacer(),
                Text(
                  DuckDateUtils.weekdayLabel(DateTime(_year, _month, _day)),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: dc.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_mode == _PickerMode.date) ...[
              _buildDateWheels(dc),
              const SizedBox(height: 12),
              _SwitchModeBanner(
                key: const ValueKey('picker_switch_to_time'),
                icon: Icons.schedule_rounded,
                label: '时刻',
                value: _formattedTime,
                hint: '点按选择时分',
                onTap: () => _switchMode(_PickerMode.time),
              ),
            ] else ...[
              _SwitchModeBanner(
                key: const ValueKey('picker_switch_to_date'),
                icon: Icons.calendar_today_rounded,
                label: '日期',
                value: _formattedDate,
                hint: '点按修改年月日',
                onTap: () => _switchMode(_PickerMode.date),
              ),
              const SizedBox(height: 12),
              _buildTimeWheels(dc),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey('picker_cancel'),
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text('取消'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('picker_confirm'),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      Navigator.pop(
                        context,
                        DateTime(_year, _month, _day, _hour, _minute),
                      );
                    },
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text('确认'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWheelFrame(DuckColors dc, {required Widget child}) {
    return Container(
      height: 210,
      decoration: BoxDecoration(
        color: dc.bgSubtle.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: dc.borderHairline, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          IgnorePointer(
            child: Container(
              height: 44,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: dc.brandSoft.withValues(alpha: dc.isDark ? 0.55 : 0.82),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: dc.brandPrimary.withValues(alpha: 0.24),
                  width: 1,
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }

  Widget _buildWheelItem(DuckColors dc, String text, {required bool selected}) {
    return Center(
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(
          fontSize: selected ? 17.5 : 15.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? dc.textPrimary : dc.textSecondary,
          fontFeatures: DuckTypography.tabularFeatures,
        ),
      ),
    );
  }

  Widget _buildDateWheels(DuckColors dc) {
    final yearCount = _maxDate.year - _minYear + 1;
    final monthCount = _maxMonthFor(_year);
    final dayCount = _maxDayFor(_year, _month);

    return _buildWheelFrame(
      dc,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: CupertinoPicker(
                key: const ValueKey('picker_wheel_year'),
                scrollController: _yearCtrl,
                itemExtent: 42,
                diameterRatio: 1.25,
                squeeze: 1.05,
                useMagnifier: true,
                magnification: 1.06,
                selectionOverlay: const SizedBox.shrink(),
                onSelectedItemChanged: _onYearChanged,
                children: [
                  for (var i = 0; i < yearCount; i++)
                    _buildWheelItem(
                      dc,
                      '${_minYear + i}年',
                      selected: _minYear + i == _year,
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: CupertinoPicker(
                key: const ValueKey('picker_wheel_month'),
                scrollController: _monthCtrl,
                itemExtent: 42,
                diameterRatio: 1.25,
                squeeze: 1.05,
                useMagnifier: true,
                magnification: 1.06,
                selectionOverlay: const SizedBox.shrink(),
                onSelectedItemChanged: _onMonthChanged,
                children: [
                  for (var m = 1; m <= monthCount; m++)
                    _buildWheelItem(dc, '$m月', selected: m == _month),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: CupertinoPicker(
                key: const ValueKey('picker_wheel_day'),
                scrollController: _dayCtrl,
                itemExtent: 42,
                diameterRatio: 1.25,
                squeeze: 1.05,
                useMagnifier: true,
                magnification: 1.06,
                selectionOverlay: const SizedBox.shrink(),
                onSelectedItemChanged: _onDayChanged,
                children: [
                  for (var d = 1; d <= dayCount; d++)
                    _buildWheelItem(dc, '$d日', selected: d == _day),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeWheels(DuckColors dc) {
    return _buildWheelFrame(
      dc,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          children: [
            Expanded(
              child: CupertinoPicker(
                key: const ValueKey('picker_wheel_hour'),
                scrollController: _hourCtrl,
                itemExtent: 42,
                looping: true,
                diameterRatio: 1.25,
                squeeze: 1.05,
                useMagnifier: true,
                magnification: 1.06,
                selectionOverlay: const SizedBox.shrink(),
                onSelectedItemChanged: (idx) {
                  final nextHour = idx % 24;
                  if (_hour == nextHour) return;
                  HapticFeedback.selectionClick();
                  setState(() => _hour = nextHour);
                },
                children: [
                  for (var h = 0; h < 24; h++)
                    _buildWheelItem(
                      dc,
                      '${h.toString().padLeft(2, '0')}时',
                      selected: h == _hour,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                ':',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: dc.brandPrimary,
                ),
              ),
            ),
            Expanded(
              child: CupertinoPicker(
                key: const ValueKey('picker_wheel_minute'),
                scrollController: _minuteCtrl,
                itemExtent: 42,
                looping: true,
                diameterRatio: 1.25,
                squeeze: 1.05,
                useMagnifier: true,
                magnification: 1.06,
                selectionOverlay: const SizedBox.shrink(),
                onSelectedItemChanged: (idx) {
                  final nextMin = idx % 60;
                  if (_minute == nextMin) return;
                  HapticFeedback.selectionClick();
                  setState(() => _minute = nextMin);
                },
                children: [
                  for (var m = 0; m < 60; m++)
                    _buildWheelItem(
                      dc,
                      '${m.toString().padLeft(2, '0')}分',
                      selected: m == _minute,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SwitchModeBanner extends StatelessWidget {
  const _SwitchModeBanner({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.hint,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    return Material(
      color: dc.surfaceCard,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: dc.borderHairline, width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: dc.brandSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: dc.brandPrimary),
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: dc.textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: dc.textPrimary,
                    fontFeatures: DuckTypography.tabularFeatures,
                  ),
                ),
              ),
              Text(
                hint,
                style: TextStyle(
                  fontSize: 12,
                  color: dc.textTertiary,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.swap_vert_rounded,
                size: 18,
                color: dc.brandPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
