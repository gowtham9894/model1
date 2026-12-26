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

  HouseholdSettings copyWith({
    String? id,
    String? userProfile,
    String? householdName,
    int? householdSize,
    String? location,
    String? electricityProvider,
    String? tariffCategory,
    String? meterNumber,
    Map<String, Object>? preferences,
  }) =>
      HouseholdSettings(
        id: id ?? this.id,
        userProfile: userProfile ?? this.userProfile,
        householdName: householdName ?? this.householdName,
        householdSize: householdSize ?? this.householdSize,
        location: location ?? this.location,
        electricityProvider: electricityProvider ?? this.electricityProvider,
        tariffCategory: tariffCategory ?? this.tariffCategory,
        meterNumber: meterNumber ?? this.meterNumber,
        preferences: preferences ?? this.preferences,
      );

  void validate() {
    if (householdSize < 1) {
      throw ArgumentError('Household size must be positive.');
    }
  }
}
