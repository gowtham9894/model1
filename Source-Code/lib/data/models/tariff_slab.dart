/// Progressive electricity tariff slab tier.
class TariffSlab {
  const TariffSlab({
    required this.id,
    required this.label,
    required this.minKwh,
    this.maxKwh,
    required this.ratePerKwh,
  });

  final String id;
  final String label;
  final double minKwh;
  final double? maxKwh;
  final double ratePerKwh;

  double get widthKwh => (maxKwh ?? 0) - minKwh;

  TariffSlab copyWith({
    String? id,
    String? label,
    double? minKwh,
    double? maxKwh,
    bool clearMaxKwh = false,
    double? ratePerKwh,
  }) {
    return TariffSlab(
      id: id ?? this.id,
      label: label ?? this.label,
      minKwh: minKwh ?? this.minKwh,
      maxKwh: clearMaxKwh ? null : (maxKwh ?? this.maxKwh),
      ratePerKwh: ratePerKwh ?? this.ratePerKwh,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'minKwh': minKwh,
        'maxKwh': maxKwh,
        'ratePerKwh': ratePerKwh,
      };

  factory TariffSlab.fromJson(Map<String, dynamic> json) => TariffSlab(
        id: json['id'] as String,
        label: json['label'] as String,
        minKwh: (json['minKwh'] as num).toDouble(),
        maxKwh: (json['maxKwh'] as num?)?.toDouble(),
        ratePerKwh: (json['ratePerKwh'] as num).toDouble(),
      );
}
