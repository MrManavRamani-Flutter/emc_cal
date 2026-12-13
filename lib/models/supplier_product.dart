/// Represents a product supplied by a specific supplier/party,
/// including supplier-specific rate, meter, size (mm), default qty, unit, and category.
class SupplierProduct {
  final int? id;
  final String supplierName;
  final int? productId;
  final String productName;
  final String category; // 'Sequence', 'Beads', 'Thread'
  final double rate;
  final double mtr;
  final double mm;
  final double defaultQty;
  final String unit;
  final String notes;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? rateUpdatedAt;
  final double? previousRate;

  SupplierProduct({
    this.id,
    required this.supplierName,
    this.productId,
    required this.productName,
    this.category = 'Sequence',
    this.rate = 0.0,
    this.mtr = 0.0,
    this.mm = 0.0,
    this.defaultQty = 0.0,
    this.unit = 'piece',
    this.notes = '',
    this.isActive = true,
    DateTime? createdAt,
    this.rateUpdatedAt,
    this.previousRate,
  }) : createdAt = createdAt ?? DateTime.now();

  SupplierProduct copyWith({
    int? id,
    String? supplierName,
    int? productId,
    String? productName,
    String? category,
    double? rate,
    double? mtr,
    double? mm,
    double? defaultQty,
    String? unit,
    String? notes,
    bool? isActive,
    DateTime? createdAt,
    DateTime? rateUpdatedAt,
    double? previousRate,
  }) {
    return SupplierProduct(
      id: id ?? this.id,
      supplierName: supplierName ?? this.supplierName,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      category: category ?? this.category,
      rate: rate ?? this.rate,
      mtr: mtr ?? this.mtr,
      mm: mm ?? this.mm,
      defaultQty: defaultQty ?? this.defaultQty,
      unit: unit ?? this.unit,
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      rateUpdatedAt: rateUpdatedAt ?? this.rateUpdatedAt,
      previousRate: previousRate ?? this.previousRate,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'supplier_name': supplierName,
      'product_id': productId,
      'product_name': productName,
      'category': category,
      'rate': rate,
      'mtr': mtr,
      'mm': mm,
      'default_qty': defaultQty,
      'unit': unit,
      'notes': notes,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'rate_updated_at': rateUpdatedAt?.toIso8601String(),
      'previous_rate': previousRate,
    };
  }

  factory SupplierProduct.fromMap(Map<String, dynamic> map) {
    var cat = map['category'] as String? ?? 'Sequence';
    if (cat.toLowerCase() == 'dhaga' || cat.toLowerCase() == 'daga') {
      cat = 'Thread';
    }
    return SupplierProduct(
      id: map['id'] as int?,
      supplierName: map['supplier_name'] as String? ?? '',
      productId: map['product_id'] as int?,
      productName: map['product_name'] as String? ?? '',
      category: cat,
      rate: (map['rate'] as num?)?.toDouble() ?? 0.0,
      mtr: (map['mtr'] as num?)?.toDouble() ?? 0.0,
      mm: (map['mm'] as num?)?.toDouble() ?? 0.0,
      defaultQty: (map['default_qty'] as num?)?.toDouble() ?? 0.0,
      unit: map['unit'] as String? ?? 'piece',
      notes: map['notes'] as String? ?? '',
      isActive: (map['is_active'] as int? ?? 1) == 1,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      rateUpdatedAt: map['rate_updated_at'] != null
          ? DateTime.tryParse(map['rate_updated_at'].toString())
          : null,
      previousRate: map['previous_rate'] == null
          ? null
          : (map['previous_rate'] is num
              ? (map['previous_rate'] as num).toDouble()
              : double.tryParse(map['previous_rate'].toString())),
    );
  }
}

