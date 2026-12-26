/// Progressive electricity tariff slab tier.
class TariffSlab {
  const TariffSlab({
    required this.id,
    required this.label,
    required this.minKwh,
    this.maxKwh,
    required this.ratePerKwh,
    this.fixedCharge = 0,
    this.provider,
    this.region,
    this.effectiveDate,
    this.expiryDate,
    this.calculationMethod = 'progressive',
  });

  final String id;
  final String label;
  final double minKwh;
  final double? maxKwh;
  final double ratePerKwh;
  final double fixedCharge;
  final String? provider;
  final String? region;
  final DateTime? effectiveDate;
  final DateTime? expiryDate;
  final String calculationMethod;

  double get widthKwh => (maxKwh ?? 0) - minKwh;

  void validate() {
    if (id.trim().isEmpty || label.trim().isEmpty) {
      throw ArgumentError('Tariff ID and name cannot be empty.');
    }
    if (!minKwh.isFinite || minKwh < 0) {
      throw ArgumentError('Minimum units must be non-negative.');
    }
    if (!ratePerKwh.isFinite || ratePerKwh < 0) {
      throw ArgumentError('Rate per unit must be non-negative.');
    }
    if (!fixedCharge.isFinite || fixedCharge < 0) {
      throw ArgumentError('Fixed charges must be non-negative.');
    }
    if (effectiveDate != null &&
        expiryDate != null &&
        expiryDate!.isBefore(effectiveDate!)) {
      throw ArgumentError('Tariff expiry cannot precede its effective date.');
    }
    if (maxKwh != null && (!maxKwh!.isFinite || maxKwh! <= minKwh)) {
      throw ArgumentError('Maximum units must be greater than minimum units.');
    }
  }

  TariffSlab copyWith({
    String? id,
    String? label,
    double? minKwh,
    double? maxKwh,
    bool clearMaxKwh = false,
    double? ratePerKwh,
    double? fixedCharge,
    String? provider,
    String? region,
    DateTime? effectiveDate,
    DateTime? expiryDate,
    bool clearExpiryDate = false,
    String? calculationMethod,
  }) {
    return TariffSlab(
      id: id ?? this.id,
      label: label ?? this.label,
      minKwh: minKwh ?? this.minKwh,
      maxKwh: clearMaxKwh ? null : (maxKwh ?? this.maxKwh),
      ratePerKwh: ratePerKwh ?? this.ratePerKwh,
      fixedCharge: fixedCharge ?? this.fixedCharge,
      provider: provider ?? this.provider,
      region: region ?? this.region,
      effectiveDate: effectiveDate ?? this.effectiveDate,
      expiryDate: clearExpiryDate ? null : (expiryDate ?? this.expiryDate),
      calculationMethod: calculationMethod ?? this.calculationMethod,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'minKwh': minKwh,
        'maxKwh': maxKwh,
        'ratePerKwh': ratePerKwh,
        'fixedCharge': fixedCharge,
        'provider': provider,
        'region': region,
        'effectiveDate': effectiveDate?.toIso8601String(),
        'expiryDate': expiryDate?.toIso8601String(),
        'calculationMethod': calculationMethod,
      };

  factory TariffSlab.fromJson(Map<String, dynamic> json) => TariffSlab(
        id: json['id'] as String,
        label: json['label'] as String,
        minKwh: (json['minKwh'] as num).toDouble(),
        maxKwh: (json['maxKwh'] as num?)?.toDouble(),
        ratePerKwh: (json['ratePerKwh'] as num).toDouble(),
        fixedCharge: (json['fixedCharge'] as num?)?.toDouble() ?? 0,
        provider: json['provider'] as String?,
        region: json['region'] as String?,
        effectiveDate: json['effectiveDate'] == null
            ? null
            : DateTime.parse(json['effectiveDate'] as String),
        expiryDate: json['expiryDate'] == null
            ? null
            : DateTime.parse(json['expiryDate'] as String),
        calculationMethod:
            json['calculationMethod'] as String? ?? 'progressive',
      );
}
