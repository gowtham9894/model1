class EnergySavingTip {
  const EnergySavingTip({
    required this.title,
    required this.description,
    required this.category,
  });

  final String title;
  final String description;
  final String category;
}

/// General, non-personalized energy-saving guidance.
class TipsEngine {
  const TipsEngine();

  List<EnergySavingTip> get generalTips => const [
        EnergySavingTip(
          title: 'Switch off unused lights',
          description:
              'Turn off lights when leaving a room and use natural light where practical.',
          category: 'Lighting',
        ),
        EnergySavingTip(
          title: 'Reduce standby power',
          description:
              'Switch off chargers, televisions, computers, and accessories when not in use.',
          category: 'Standby power',
        ),
        EnergySavingTip(
          title: 'Maintain air-conditioner filters',
          description:
              'Clean filters regularly and avoid blocking indoor or outdoor airflow.',
          category: 'Air conditioning',
        ),
        EnergySavingTip(
          title: 'Use full washing-machine loads',
          description:
              'Avoid small loads and use the shortest suitable cycle for the laundry.',
          category: 'Kitchen appliances',
        ),
        EnergySavingTip(
          title: 'Schedule water heating',
          description:
              'Heat water only for required periods and switch off water heaters after use.',
          category: 'Water heating',
        ),
        EnergySavingTip(
          title: 'Close doors and windows',
          description:
              'Keep conditioned spaces closed so cooling or heating is not wasted.',
          category: 'General household energy use',
        ),
        EnergySavingTip(
          title: 'Review unusual consumption',
          description:
              'Compare meter readings over time and investigate sudden or unexplained increases.',
          category: 'General household energy use',
        ),
      ];
}
