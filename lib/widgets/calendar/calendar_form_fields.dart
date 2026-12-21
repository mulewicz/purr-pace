import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

class CalendarNumericField extends StatelessWidget {
  const CalendarNumericField(
      {super.key,
      required this.controller,
      required this.label,
      this.decimals = false,
      this.allowZero = true});
  final TextEditingController controller;
  final String label;
  final bool decimals;
  final bool allowZero;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        keyboardType: TextInputType.numberWithOptions(decimal: decimals),
        inputFormatters: [
          TextInputFormatter.withFunction((oldValue, newValue) {
            final pattern =
                decimals ? RegExp(r'^\d*(\.\d?)?$') : RegExp(r'^\d*$');
            return pattern.hasMatch(newValue.text) ? newValue : oldValue;
          }),
        ],
        decoration: InputDecoration(labelText: label),
        validator: (value) {
          final number = decimals
              ? double.tryParse(value ?? '')
              : int.tryParse(value ?? '');
          if (number == null || !number.isFinite) return 'Enter a valid number';
          if (number < 0 || (!allowZero && number == 0)) {
            return allowZero ? 'Enter 0 or more' : 'Enter more than 0';
          }
          return null;
        },
      );
}

class CalendarDateButton extends StatelessWidget {
  const CalendarDateButton(
      {super.key,
      required this.label,
      required this.value,
      required this.onTap});
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
              color: context.appField,
              border: Border.all(color: context.appLine),
              borderRadius: BorderRadius.circular(15)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: const TextStyle(color: AppColors.muted, fontSize: 11)),
            const SizedBox(height: 3),
            Row(children: [
              Expanded(child: Text(value)),
              const Icon(Icons.calendar_today_outlined, size: 17)
            ]),
          ]),
        ),
      );
}

class CalendarFieldLabel extends StatelessWidget {
  const CalendarFieldLabel(this.value, {super.key});
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Text(value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      );
}

class CalendarSliderField extends StatelessWidget {
  const CalendarSliderField(
      {super.key,
      required this.label,
      required this.value,
      required this.onChanged});
  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  @override
  Widget build(BuildContext context) => Row(children: [
        SizedBox(
            width: 65,
            child: Text(label, style: const TextStyle(fontSize: 12))),
        Expanded(
            child: Slider(
                value: value,
                min: 0,
                max: 5,
                divisions: 5,
                label: value.round().toString(),
                activeColor: AppColors.pink,
                onChanged: onChanged)),
        SizedBox(
            width: 16,
            child: Text(value.round().toString(),
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 12))),
      ]);
}
