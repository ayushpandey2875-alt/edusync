/// Represents one row from the fee_type_master reference table —
/// e.g. { code: 'monthly_apr', label: 'Monthly Fee - April' }.
class FeeTypeMaster {
  const FeeTypeMaster({
    required this.id,
    required this.code,
    required this.label,
    required this.displayOrder,
  });

  final String id;
  final String code;
  final String label;
  final int displayOrder;

  factory FeeTypeMaster.fromJson(Map<String, dynamic> json) {
    return FeeTypeMaster(
      id: json['id'] as String,
      code: json['code'] as String,
      label: json['label'] as String,
      displayOrder: json['display_order'] as int,
    );
  }
}
