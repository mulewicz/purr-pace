import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/calendar/calendar_data_provider.dart';
import '../common.dart';
import '../shared/storage_retry_notice.dart';
import 'calendar_form_fields.dart';
import 'calendar_presentation.dart';
import 'calendar_sheet.dart';

Future<void> showCalendarWorkEventForm(
        BuildContext context, DateTime initialDate,
        {WorkCalendarEvent? existing}) =>
    showCalendarSheet(
      context,
      title: existing == null ? 'Add work event' : 'Edit work event',
      subtitle: 'Set the time, place, category and reminder.',
      builder: (_) =>
          _WorkEventForm(initialDate: initialDate, existing: existing),
    );

class _WorkEventForm extends StatefulWidget {
  const _WorkEventForm({required this.initialDate, this.existing});
  final DateTime initialDate;
  final WorkCalendarEvent? existing;
  @override
  State<_WorkEventForm> createState() => _WorkEventFormState();
}

class _WorkEventFormState extends State<_WorkEventForm> {
  final saveAction = FormStorageAction();
  final formKey = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.existing?.title ?? '');
  late final location =
      TextEditingController(text: widget.existing?.location ?? '');
  late DateTime date = widget.existing?.date ?? widget.initialDate;
  late TimeOfDay start =
      widget.existing?.startTime ?? const TimeOfDay(hour: 9, minute: 0);
  late TimeOfDay end =
      widget.existing?.endTime ?? const TimeOfDay(hour: 10, minute: 0);
  late int reminder = widget.existing?.reminderMinutes ?? 15;
  late String category = widget.existing?.category ?? 'Meeting';
  static const categories = [
    'Lecture',
    'Deadline',
    'Meeting',
    'Study',
    'Personal'
  ];
  @override
  void dispose() {
    title.dispose();
    location.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return Form(
      key: formKey,
      child: Column(
        children: [
          TextFormField(
              controller: title,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: (value) =>
                  (value?.trim().isEmpty ?? true) ? 'Enter a title' : null),
          const SizedBox(height: 12),
          CalendarDateButton(
              label: 'Date',
              value: calendarWeekdayDate(date),
              onTap: () async {
                final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(date.year < 2020 ? date.year : 2020),
                    lastDate:
                        DateTime(date.year >= 2100 ? date.year + 1 : 2100));
                if (picked != null && mounted) setState(() => date = picked);
              }),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
                child: CalendarDateButton(
                    label: 'Starts',
                    value: calendarTimeLabel(start),
                    onTap: () async {
                      final picked = await showTimePicker(
                          context: context, initialTime: start);
                      if (picked != null && mounted) {
                        setState(() => start = picked);
                      }
                    })),
            const SizedBox(width: 10),
            Expanded(
                child: CalendarDateButton(
                    label: 'Ends',
                    value: calendarTimeLabel(end),
                    onTap: () async {
                      final picked = await showTimePicker(
                          context: context, initialTime: end);
                      if (picked != null && mounted) {
                        setState(() => end = picked);
                      }
                    })),
          ]),
          const SizedBox(height: 12),
          TextFormField(
              controller: location,
              decoration: const InputDecoration(
                  labelText: 'Location (optional)',
                  prefixIcon: Icon(Icons.location_on_outlined))),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
              initialValue: category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: {...categories, if (existing != null) existing.category}
                  .map((value) =>
                      DropdownMenuItem(value: value, child: Text(value)))
                  .toList(),
              onChanged: (value) => setState(() => category = value!)),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
              initialValue: reminder,
              decoration: const InputDecoration(labelText: 'Reminder'),
              items: ({
                0,
                5,
                15,
                30,
                60,
                if (existing != null) existing.reminderMinutes
              }.toList()
                    ..sort())
                  .map((value) => DropdownMenuItem(
                      value: value,
                      child: Text(value == 0
                          ? 'No reminder'
                          : '$value minutes before')))
                  .toList(),
              onChanged: (value) => setState(() => reminder = value!)),
          const SizedBox(height: 20),
          PrimaryButton(
              label: existing == null ? 'Add event' : 'Save changes',
              onPressed: () async {
                if (!(formKey.currentState?.validate() ?? false)) return;
                final event = WorkCalendarEvent(
                  id: existing?.id ??
                      DateTime.now().microsecondsSinceEpoch.toString(),
                  title: title.text.trim(),
                  date: calendarDateOnly(date),
                  startMinute: start.hour * 60 + start.minute,
                  endMinute: end.hour * 60 + end.minute,
                  reminderMinutes: reminder,
                  location: location.text.trim(),
                  category: category,
                );
                final provider = context.read<CalendarDataProvider>();
                final saved = await saveAction.run(
                    context,
                    () => existing == null
                        ? provider.addWorkEvent(event)
                        : provider.updateWorkEvent(event));
                if (!saved) return;
                if (context.mounted) closeCalendarSheet(context);
              }),
        ],
      ),
    );
  }
}
