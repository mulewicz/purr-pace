import 'package:health_tracker_ui/screens/account/auth_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patrol/patrol.dart';

void main() {
  patrolTest('Reject an empty email before contacting Firebase', ($) async {
    await $.pumpWidgetAndSettle(const MaterialApp(home: AuthScreen()));
    await $('SIGN IN').scrollTo().tap();
    await $('Enter a valid email address.').waitUntilVisible();
  });

  patrolTest('Open the sample dashboard without signing in', ($) async {
    await $.pumpWidgetAndSettle(const MaterialApp(home: AuthScreen()));
    await $('Visualisation').tap(settlePolicy: SettlePolicy.noSettle);
    await $('Steps goal').waitUntilVisible();
  });
}
