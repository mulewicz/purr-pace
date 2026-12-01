import 'package:flutter/material.dart';
import '../../theme.dart';

class MetricStatDivider extends StatelessWidget {
  const MetricStatDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 48,
      color: context.appLine,
    );
  }
}
