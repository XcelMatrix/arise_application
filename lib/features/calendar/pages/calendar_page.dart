import 'package:arise_application/core/widgets/app_drawer.dart';
import 'package:arise_application/features/account/widgets/profile_menu_button.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:arise_application/core/widgets/flashing_logo.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:arise_application/features/account/cubit/account_cubit.dart';
import 'package:arise_application/features/calendar/cubit/calendar_cubit.dart';
import 'package:arise_application/features/attendance/models/attendance_models.dart' show emergencyTypes;
import 'package:arise_application/translations/translated_text.dart';
import 'package:arise_application/translations/translation.dart';
import 'package:arise_application/features/calendar/models/calendar_event.dart';
import 'package:arise_application/core/theme/app_colors.dart';
import 'package:arise_application/core/widgets/form_style.dart';

/// School calendar. Everyone can read it; teachers and admins can edit.
class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute(builder: (context) => const CalendarPage());
  }

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  static const _blue = Color(0xFF3C6E87);

  late DateTime _month; // first day of the month on show
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selected = DateTime(now.year, now.month, now.day);
    _month = DateTime(now.year, now.month, 1);
    context.read<CalendarCubit>().load();
  }

  static bool _same(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  String _dateText(DateTime d) =>
      '${Tr.months[d.month - 1]} ${d.day}, ${d.year}';

  void _goMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta, 1));
  }

  Future<void> _openForm({CalendarEvent? existing}) async {
    final cubit = context.read<CalendarCubit>();
    final result = await showDialog<_EventInput>(
      context: context,
      builder: (_) => _EventDialog(existing: existing, day: _selected),
    );
    if (result == null) return;
    try {
      if (existing == null) {
        await cubit.add(result.title, result.details, result.date, result.time,
            drillType: result.drillType);
      } else {
        await cubit.update(
            existing.id, result.title, result.details, result.date, result.time,
            drillType: result.drillType);
      }
      if (mounted) {
        setState(() {
          _selected = result.date;
          _month = DateTime(result.date.year, result.date.month, 1);
        });
      }
    } catch (e) {
      _toast('Could not save event: $e');
    }
  }

  Future<void> _delete(CalendarEvent e) async {
    final cubit = context.read<CalendarCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this event?'),
        content: Text.verbatim(e.title),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await cubit.delete(e.id);
    } catch (err) {
      _toast('Could not save event: $err');
    }
  }

  static const _eventRed = Color(0xFFB3261E);
  static const _drillOrange = Color(0xFFEF6C00);

  Color _kindColor(CalendarEvent e) => e.isDrill ? _drillOrange : _eventRed;

  @override
  Widget build(BuildContext context) {
    LangScope.of(context); // rebuild when the language changes
    final canEdit = context.select<AccountCubit, bool>(
        (c) => c.state.canAccess(Feature.calendarEdit));

    return Scaffold(
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: _blue,
        title: const Text("Calendar"),
        titleTextStyle: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            fontFamily: 'Geist'),
        centerTitle: true,
        actions: const [ProfileMenuButton()],
      ),
      endDrawer: const AppDrawer(),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              backgroundColor: _blue,
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Add event',
                  style: TextStyle(color: Colors.white, fontFamily: 'Geist')),
            )
          : null,
      body: BlocBuilder<CalendarCubit, CalendarState>(
        builder: (context, state) {
          if (!state.loaded) {
            return const FlashingLogo();
          }
          final today = DateTime.now();
          final todayKey = DateTime(today.year, today.month, today.day);
          final monthEvents = state.events
              .where((e) =>
                  e.date.year == _month.year && e.date.month == _month.month)
              .toList();
          final accent = AppColors.accent(context);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
            children: [
              if (state.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text.verbatim(
                    state.error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),

              // the month, in one bordered card
              Container(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  border:
                      Border.all(color: AppColors.border(context), width: 1.2),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    _monthHeader(context),
                    const SizedBox(height: 6),
                    _weekdayRow(context),
                    const SizedBox(height: 4),
                    _grid(context, state, todayKey),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _legend(context, _eventRed, 'Event'),
                        const SizedBox(width: 18),
                        _legend(context, _drillOrange, 'Scheduled drill'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // every event this month, visible without tapping anything
              Row(children: [
                Icon(Icons.event_note, size: 20, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text.verbatim(
                    '${tr(context, 'Events in')} ${Tr.months[_month.month - 1]} ${_month.year}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: accent,
                      fontFamily: 'Geist',
                    ),
                  ),
                ),
                if (monthEvents.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.soft(context),
                      border: Border.all(
                          color: AppColors.border(context), width: 1.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text.verbatim('${monthEvents.length}',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: accent,
                            fontFamily: 'Geist')),
                  ),
              ]),
              const SizedBox(height: 10),
              if (monthEvents.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 26),
                  decoration: BoxDecoration(
                    color: AppColors.soft(context),
                    border: Border.all(
                        color: AppColors.border(context), width: 1.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(children: [
                    Icon(Icons.event_available, size: 34, color: accent),
                    const SizedBox(height: 8),
                    Text('No events this month.',
                        style: TextStyle(color: accent, fontFamily: 'Geist')),
                  ]),
                )
              else
                for (final e in monthEvents)
                  _eventCard(context, e, canEdit),

              if (!canEdit)
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: Text(
                    'Only teachers and admins can add or edit events.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12,
                        color: AppColors.body(context),
                        fontFamily: 'Geist'),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _legend(BuildContext context, Color color, String label) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(label,
          style: TextStyle(
              fontSize: 12,
              color: AppColors.body(context),
              fontFamily: 'Geist')),
    ]);
  }

  void _goToday() {
    final now = DateTime.now();
    setState(() {
      _month = DateTime(now.year, now.month, 1);
      _selected = DateTime(now.year, now.month, now.day);
    });
  }

  Widget _monthHeader(BuildContext context) {
    final accent = AppColors.accent(context);
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          color: accent,
          onPressed: () => _goMonth(-1),
        ),
        Expanded(
          child: GestureDetector(
            onTap: _goToday,
            child: Text.verbatim(
              '${Tr.months[_month.month - 1]} ${_month.year}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: accent,
                fontFamily: 'Geist',
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: tr(context, 'Today'),
          icon: const Icon(Icons.today),
          color: accent,
          onPressed: _goToday,
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          color: accent,
          onPressed: () => _goMonth(1),
        ),
      ],
    );
  }

  Widget _weekdayRow(BuildContext context) {
    return Row(
      children: [
        for (final d in Tr.weekdays)
          Expanded(
            child: Center(
              child: Text.verbatim(
                d,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.body(context),
                  fontFamily: 'Geist',
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _grid(BuildContext context, CalendarState state, DateTime today) {
    final first = DateTime(_month.year, _month.month, 1);
    final leading = first.weekday % 7; // Sunday = 0
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final rows = ((leading + days) / 7).ceil();

    return Column(
      children: [
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(child: _cell(context, state, today, r * 7 + c - leading + 1, days)),
            ],
          ),
      ],
    );
  }

  Widget _cell(BuildContext context, CalendarState state, DateTime today,
      int dayNumber, int daysInMonth) {
    const cellHeight = 52.0;
    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return const SizedBox(height: cellHeight);
    }
    final date = DateTime(_month.year, _month.month, dayNumber);
    final selected = _same(date, _selected);
    final isToday = _same(date, today);
    final events = state.on(date);
    final accent = AppColors.accent(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _selected = date),
      child: Container(
        height: cellHeight,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.16) : null,
          borderRadius: BorderRadius.circular(12),
          border: selected ? Border.all(color: accent, width: 1.5) : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isToday ? _blue : null,
                shape: BoxShape.circle,
              ),
              child: Text.verbatim(
                '$dayNumber',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight:
                      isToday || selected ? FontWeight.bold : FontWeight.w500,
                  color: isToday ? Colors.white : AppColors.text(context),
                  fontFamily: 'Geist',
                ),
              ),
            ),
            const SizedBox(height: 3),
            // one dot per event (up to three), red = event, orange = drill
            SizedBox(
              height: 7,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final e in events.take(3))
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                          color: _kindColor(e), shape: BoxShape.circle),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _eventCard(BuildContext context, CalendarEvent e, bool canEdit) {
    final color = _kindColor(e);
    final accent = AppColors.accent(context);
    final onSelectedDay = _same(e.date, _selected);
    final weekday = Tr.weekdays[e.date.weekday % 7];

    Widget chip(IconData icon, String text, Color c, {bool verbatim = true}) {
      final style = TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: c,
          fontFamily: 'Geist');
      return Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: c),
        const SizedBox(width: 4),
        verbatim ? Text.verbatim(text, style: style) : Text(text, style: style),
      ]);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: onSelectedDay ? accent : AppColors.border(context),
            width: onSelectedDay ? 2 : 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // date badge
          Container(
            width: 54,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(children: [
              Text.verbatim(weekday.toUpperCase(),
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      fontFamily: 'Geist')),
              Text.verbatim('${e.date.day}',
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      fontFamily: 'Geist')),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.verbatim(
                  e.title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text(context),
                    fontFamily: 'Geist',
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(spacing: 14, runSpacing: 4, children: [
                  chip(Icons.calendar_today, _dateText(e.date), accent),
                  if (e.time != null)
                    chip(Icons.schedule, e.time!.format(context), accent),
                  if (e.isDrill)
                    chip(
                        Icons.directions_run,
                        '${tr(context, 'Scheduled drill')} · ${tr(context, e.drillType!)}',
                        _drillOrange),
                ]),
                if (e.details != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text.verbatim(
                      e.details!,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.3,
                        color: AppColors.body(context),
                        fontFamily: 'Geist',
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (canEdit)
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: accent),
              onSelected: (v) {
                if (v == 'edit') _openForm(existing: e);
                if (v == 'delete') _delete(e);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit event')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
        ],
      ),
    );
  }
}

class _EventInput {
  final String title;
  final String? details;
  final DateTime date;
  final TimeOfDay? time;
  final String? drillType;
  const _EventInput(this.title, this.details, this.date, this.time,
      [this.drillType]);
}

class _EventDialog extends StatefulWidget {
  const _EventDialog({this.existing, required this.day});

  final CalendarEvent? existing;
  final DateTime day;

  @override
  State<_EventDialog> createState() => _EventDialogState();
}

class _EventDialogState extends State<_EventDialog> {
  late final TextEditingController _title;
  late final TextEditingController _details;
  late DateTime _date;
  TimeOfDay? _time;
  String? _drillType;
  bool _showError = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _details = TextEditingController(text: e?.details ?? '');
    _date = e?.date ?? widget.day;
    _time = e?.time;
    _drillType = e?.drillType;
  }

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    super.dispose();
  }

  InputDecoration _dec(BuildContext context, String label) =>
      formDec(context, label);

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 8, minute: 0),
    );
    if (t != null) setState(() => _time = t);
  }

  void _save() {
    if (_title.text.trim().isEmpty) {
      setState(() => _showError = true);
      return;
    }
    Navigator.pop(
      context,
      _EventInput(_title.text.trim(), _details.text, _date, _time, _drillType),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add event' : 'Edit event',
          style: kFormTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _title,
              style: kFormText,
              maxLength: 120,
              textCapitalization: TextCapitalization.sentences,
              decoration: _dec(context, 'Event title').copyWith(
                counterText: '',
                errorText: _showError ? tr(context, 'Enter a title') : null,
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: const Color(0xFFEF6C00),
              title: const Text('Scheduled drill', style: kFormText),
              value: _drillType != null,
              onChanged: (v) => setState(() => _drillType = v ? 'Fire' : null),
            ),
            if (_drillType != null)
              DropdownButtonFormField<String>(
                key: ValueKey(_drillType),
                initialValue: _drillType,
                style: kFormText,
                decoration: _dec(context, 'Type of emergency'),
                items: [
                  for (final t in emergencyTypes)
                    DropdownMenuItem(value: t, child: Text(t)),
                ],
                onChanged: (v) => setState(() => _drillType = v),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _details,
              style: kFormText,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: _dec(context, 'Details (optional)'),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event, color: Color(0xFF3C6E87)),
              title: Text.verbatim(
                  '${Tr.months[_date.month - 1]} ${_date.day}, ${_date.year}',
                  style: kFormText),
              onTap: _pickDate,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule, color: Color(0xFF3C6E87)),
              title: _time == null
                  ? const Text('Time (optional)', style: kFormText)
                  : Text.verbatim(_time!.format(context), style: kFormText),
              trailing: _time == null
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: tr(context, 'Clear time'),
                      onPressed: () => setState(() => _time = null),
                    ),
              onTap: _pickTime,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
