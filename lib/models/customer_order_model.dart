import 'package:intl/intl.dart';

/// Represents a jobwork order / design taken from a Customer / Party,
/// tracking total order quantity, completed quantity, remaining quantity, and design status.
class CustomerOrderModel {
  final int? id;
  final int? customerId;
  final String customerName;
  final DateTime orderDate;
  final DateTime? deliveryDate;
  final String designNo;
  final double totalQty;
  final double completedQty;
  final String unit;
  final double rate;
  final double budget;
  final String status; // 'Pending', 'In Progress', 'Completed'
  final String notes;
  final DateTime createdAt;

  CustomerOrderModel({
    this.id,
    this.customerId,
    required this.customerName,
    required this.orderDate,
    this.deliveryDate,
    required this.designNo,
    required this.totalQty,
    double completedQty = 0.0,
    this.unit = 'pcs',
    this.rate = 0.0,
    this.budget = 0.0,
    String? status,
    this.notes = '',
    DateTime? createdAt,
  })  : completedQty = completedQty.clamp(0.0, double.infinity),
        status = status ??
            (totalQty > 0 && completedQty >= totalQty
                ? 'Completed'
                : (completedQty > 0 ? 'In Progress' : 'Pending')),
        createdAt = createdAt ?? DateTime.now();

  double get pendingQty => (totalQty - completedQty).clamp(0.0, double.infinity);
  bool get isCompleted => status == 'Completed' || (totalQty > 0 && completedQty >= totalQty);
  bool get isInProgress => !isCompleted && completedQty > 0;
  double get totalOrderAmount => budget > 0 ? budget : (totalQty * rate);
  double get completedAmount => totalQty > 0 ? (completedQty / totalQty).clamp(0.0, 1.0) * totalOrderAmount : (isCompleted ? totalOrderAmount : 0.0);
  double get pendingAmount => (totalOrderAmount - completedAmount).clamp(0.0, double.infinity);
  double get progressPercent =>
      totalQty > 0 ? (completedQty / totalQty).clamp(0.0, 1.0) : (isCompleted ? 1.0 : 0.0);

  String get formattedDate => DateFormat('dd-MM-yyyy').format(orderDate);
  String get isoDate => DateFormat('yyyy-MM-dd').format(orderDate);
  String? get formattedDeliveryDate => deliveryDate != null ? DateFormat('dd-MM-yyyy').format(deliveryDate!) : null;
  String? get isoDeliveryDate => deliveryDate != null ? DateFormat('yyyy-MM-dd').format(deliveryDate!) : null;

  CustomerOrderModel copyWith({
    int? id,
    int? customerId,
    String? customerName,
    DateTime? orderDate,
    DateTime? deliveryDate,
    String? designNo,
    double? totalQty,
    double? completedQty,
    String? unit,
    double? rate,
    double? budget,
    String? status,
    String? notes,
    DateTime? createdAt,
  }) {
    final nextTotal = totalQty ?? this.totalQty;
    final nextCompleted = (completedQty ?? this.completedQty).clamp(0.0, double.infinity);
    final nextStatus = status ??
        (nextTotal > 0 && nextCompleted >= nextTotal
            ? 'Completed'
            : (nextCompleted > 0 ? 'In Progress' : 'Pending'));

    return CustomerOrderModel(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      orderDate: orderDate ?? this.orderDate,
      deliveryDate: deliveryDate ?? this.deliveryDate,
      designNo: designNo ?? this.designNo,
      totalQty: nextTotal,
      completedQty: nextCompleted,
      unit: unit ?? this.unit,
      rate: rate ?? this.rate,
      budget: budget ?? this.budget,
      status: nextStatus,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'customer_id': customerId,
      'customer_name': customerName.trim(),
      'order_date': isoDate,
      'delivery_date': isoDeliveryDate,
      'design_no': designNo.trim().toUpperCase(),
      'total_qty': totalQty,
      'completed_qty': completedQty,
      'unit': unit.trim().isEmpty ? 'pcs' : unit.trim(),
      'rate': rate,
      'budget': budget,
      'status': isCompleted ? 'Completed' : (completedQty > 0 ? 'In Progress' : 'Pending'),
      'notes': notes.trim(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory CustomerOrderModel.fromMap(Map<String, dynamic> map) {
    DateTime parsedDate;
    try {
      final dStr = map['order_date'] as String? ?? '';
      parsedDate = DateTime.parse(dStr);
    } catch (_) {
      parsedDate = DateTime.now();
    }

    DateTime? parsedDeliveryDate;
    try {
      final ddStr = map['delivery_date'] as String?;
      if (ddStr != null && ddStr.isNotEmpty) {
        parsedDeliveryDate = DateTime.parse(ddStr);
      }
    } catch (_) {}

    DateTime parsedCreatedAt;
    try {
      final cStr = map['created_at'] as String?;
      parsedCreatedAt = cStr != null ? DateTime.parse(cStr) : DateTime.now();
    } catch (_) {
      parsedCreatedAt = DateTime.now();
    }

    return CustomerOrderModel(
      id: map['id'] as int?,
      customerId: map['customer_id'] as int?,
      customerName: map['customer_name'] as String? ?? '',
      orderDate: parsedDate,
      deliveryDate: parsedDeliveryDate,
      designNo: map['design_no'] as String? ?? '',
      totalQty: (map['total_qty'] as num?)?.toDouble() ?? 0.0,
      completedQty: (map['completed_qty'] as num?)?.toDouble() ?? 0.0,
      unit: map['unit'] as String? ?? 'pcs',
      rate: (map['rate'] as num?)?.toDouble() ?? 0.0,
      budget: (map['budget'] as num?)?.toDouble() ?? 0.0,
      status: map['status'] as String?,
      notes: map['notes'] as String? ?? '',
      createdAt: parsedCreatedAt,
    );
  }
}

