import 'package:flutter/material.dart';

/// Modal sheet for logging or editing an electricity meter reading.
class MeterReadingSheet extends StatelessWidget {
  const MeterReadingSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(padding: EdgeInsets.all(16), child: Text('Meter Reading Form'));
  }
}
