class HouseholdSettings {
  const HouseholdSettings({
    required this.id,
    this.userProfile,
    this.householdName,
    this.householdSize = 1,
    this.location,
    this.electricityProvider,
    this.tariffCategory,
    this.meterNumber,
    this.preferences = const <String, Object>{},
  });

  final String id;
  final String? userProfile;
  final String? householdName;
  final int householdSize;
  final String? location;
  final String? electricityProvider;
  final String? tariffCategory;
  final String? meterNumber;
  final Map<String, Object> preferences;

  void validate() {
    if (householdSize < 1) {
      throw ArgumentError('Household size must be positive.');
    }
  }
}
