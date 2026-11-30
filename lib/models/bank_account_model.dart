/// Represents a factory Bank & UPI account used for payments and receipts.
class BankAccountModel {
  final int? id;
  final String bankName;
  final String holderName;
  final String accountNumber;
  final String upiId;
  final bool isActive;
  final DateTime createdAt;

  BankAccountModel({
    this.id,
    required this.bankName,
    required this.holderName,
    this.accountNumber = '',
    this.upiId = '',
    this.isActive = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  String get displayLabel {
    final parts = <String>[bankName.trim()];
    if (holderName.trim().isNotEmpty) parts.add(holderName.trim());
    if (upiId.trim().isNotEmpty) {
      parts.add('UPI: ${upiId.trim()}');
    } else if (accountNumber.trim().isNotEmpty) {
      final acc = accountNumber.trim();
      final masked = acc.length > 4 ? 'A/c ••••${acc.substring(acc.length - 4)}' : 'A/c $acc';
      parts.add(masked);
    }
    return parts.join(' • ');
  }

  BankAccountModel copyWith({
    int? id,
    String? bankName,
    String? holderName,
    String? accountNumber,
    String? upiId,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return BankAccountModel(
      id: id ?? this.id,
      bankName: bankName ?? this.bankName,
      holderName: holderName ?? this.holderName,
      accountNumber: accountNumber ?? this.accountNumber,
      upiId: upiId ?? this.upiId,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'bank_name': bankName.trim(),
      'holder_name': holderName.trim(),
      'account_number': accountNumber.trim(),
      'upi_id': upiId.trim(),
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory BankAccountModel.fromMap(Map<String, dynamic> map) {
    DateTime parsedCreatedAt;
    try {
      final cStr = map['created_at'] as String?;
      parsedCreatedAt = cStr != null ? DateTime.parse(cStr) : DateTime.now();
    } catch (_) {
      parsedCreatedAt = DateTime.now();
    }

    return BankAccountModel(
      id: map['id'] as int?,
      bankName: map['bank_name'] as String? ?? '',
      holderName: map['holder_name'] as String? ?? '',
      accountNumber: map['account_number'] as String? ?? '',
      upiId: map['upi_id'] as String? ?? '',
      isActive: (map['is_active'] as int? ?? 1) == 1,
      createdAt: parsedCreatedAt,
    );
  }
}

