import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_management/app.dart';

void main() {
  testWidgets('HomeManagementApp renders responsive navigation shell', (tester) async {
    await tester.pumpWidget(const HomeManagementApp());

    expect(find.text('PowerPlan'), findsOneWidget);
    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Appliances'), findsOneWidget);
    expect(find.text('Meter Reading'), findsOneWidget);
    expect(find.text('Bill Calculator'), findsWidgets);
    expect(find.text('Forecast'), findsWidgets);
    expect(find.text('Energy Saving'), findsWidgets);
    expect(find.text('Reports'), findsWidgets);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('navigation shell lays out at phone, tablet, and desktop sizes',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const HomeManagementApp());

    for (final size in [
      const Size(360, 800),
      const Size(768, 1024),
      const Size(1440, 900),
    ]) {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'Layout at $size');
    }
  });
}
