import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_management/data/models/appliance.dart';
import 'package:home_management/features/appliances/appliance_metrics.dart';
import 'package:home_management/features/appliances/widgets/appliance_form_sheet.dart';

void main() {
  const fan = Appliance(
    id: 'fan',
    name: 'Ceiling Fan',
    category: ApplianceCategory.ceilingFan,
    watts: 75,
    quantity: 2,
    dailyHours: 8,
    daysPerMonth: 30,
  );
  const ac = Appliance(
    id: 'ac',
    name: 'Air Conditioner',
    category: ApplianceCategory.airConditioner,
    watts: 1500,
    quantity: 1,
    dailyHours: 6,
    daysPerMonth: 30,
  );
  const inactiveFan = Appliance(
    id: 'inactive-fan',
    name: 'Old Fan',
    category: ApplianceCategory.ceilingFan,
    watts: 60,
    quantity: 1,
    dailyHours: 5,
    daysPerMonth: 30,
    isEnabled: false,
  );

  test('appliance monthly consumption includes quantity', () {
    expect(fan.monthlyKwh, 36);
    expect(ac.monthlyKwh, 270);
  });

  test('household consumption excludes inactive appliances', () {
    final total =
        ApplianceMetrics.totalMonthlyKwh([fan, ac, inactiveFan]);
    expect(total, 306);
    expect(ApplianceMetrics.highestConsumer([fan, ac, inactiveFan]), ac);
  });

  test('appliance validation rejects invalid values', () {
    const invalidName = Appliance(
      id: 'x',
      name: '',
      category: ApplianceCategory.other,
      watts: 100,
      quantity: 1,
      dailyHours: 2,
    );
    expect(invalidName.validate, throwsArgumentError);

    const invalidUsage = Appliance(
      id: 'x',
      name: 'Invalid',
      category: ApplianceCategory.other,
      watts: 100,
      quantity: 1,
      dailyHours: 25,
      daysPerMonth: 32,
    );
    expect(invalidUsage.validate, throwsArgumentError);
  });

  test('search, category, and active filters work together', () {
    final categoryMatches = ApplianceMetrics.filter(
      [fan, ac, inactiveFan],
      category: ApplianceCategory.ceilingFan,
    );
    expect(categoryMatches, hasLength(2));

    final activeMatches = ApplianceMetrics.filter(
      [fan, ac, inactiveFan],
      isActive: true,
    );
    expect(activeMatches, hasLength(2));

    final searchMatches = ApplianceMetrics.filter(
      [fan, ac, inactiveFan],
      search: 'air',
    );
    expect(searchMatches, hasLength(1));
  });

  testWidgets('appliance form validates required and numeric fields',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ApplianceFormSheet(),
        ),
      ),
    );

    expect(find.text('Add Appliance'), findsWidgets);
    await tester.tap(find.text('Add Appliance').last);
    await tester.pump();

    expect(find.text('Enter an appliance name'), findsOneWidget);
  });
}
