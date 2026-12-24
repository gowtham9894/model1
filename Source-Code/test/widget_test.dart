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
}
