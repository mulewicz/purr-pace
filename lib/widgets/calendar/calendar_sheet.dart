import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

Future<void> showCalendarSheet(BuildContext context,
    {required String title,
    required String subtitle,
    required WidgetBuilder builder}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: Container(
        constraints: BoxConstraints(
            maxHeight: (MediaQuery.sizeOf(sheetContext).height -
                    MediaQuery.viewInsetsOf(sheetContext).bottom) *
                .9),
        decoration: BoxDecoration(
            color: sheetContext.appCard,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(30))),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 30),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(
                child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                        color: sheetContext.appLine,
                        borderRadius: BorderRadius.circular(99)))),
            const SizedBox(height: 22),
            Text(title, style: Theme.of(sheetContext).textTheme.titleLarge),
            const SizedBox(height: 5),
            Text(subtitle,
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 22),
            builder(sheetContext),
          ]),
        ),
      ),
    ),
  );
}

void closeCalendarSheet(BuildContext context) {
  if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
    Navigator.pop(context);
  }
}
