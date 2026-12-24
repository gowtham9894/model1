import 'package:flutter_test/flutter_test.dart';
import 'package:home_management/app.dart';

void main() {
  testWidgets('HomeManagementApp renders bottom navigation shell', (tester) async {
    await tester.pumpWidget(const HomeManagementApp());

    expect(find.text('Home Management'), findsOneWidget);
    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Appliances'), findsOneWidget);
    expect(find.text('Meters'), findsOneWidget);
    expect(find.text('Forecast'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
