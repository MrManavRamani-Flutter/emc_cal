class EmployeeModel {
  final int? id;
  final String name;
  final String role; // 'OPERATOR', 'MASTER', 'KARIGAR', 'HELPER', etc.
  final String phone;
  final String gender; // 'Male', 'Female', 'Other'
  final DateTime joiningDate;
  final double monthlySalary;
  final bool isActive;
  final String notes;
  final List<String> allowedAccounts; // Empty = allowed in ALL Khatas

  EmployeeModel({
    this.id,
    required this.name,
    String role = 'OPERATOR',
    this.phone = '',
    this.gender = 'Male',
    DateTime? joiningDate,
    required this.monthlySalary,
    this.isActive = true,
    this.notes = '',
    this.allowedAccounts = const [],
  })  : role = role.trim().toUpperCase(),
        joiningDate = joiningDate ?? DateTime.now();

  /// Returns true if this employee can operate in [accountName].
  /// Empty [allowedAccounts] means unrestricted (all Khatas) for legacy compatibility.
  bool isAllowedInAccount(String accountName) {
    if (allowedAccounts.isEmpty) return true;
    final target = accountName.trim().toLowerCase();
    if (target.isEmpty || target == 'all accounts') return true;
    return allowedAccounts.any((a) => a.trim().toLowerCase() == target);
  }

  EmployeeModel copyWith({
    int? id,
    String? name,
    String? role,
    String? phone,
    String? gender,
    DateTime? joiningDate,
    double? monthlySalary,
    bool? isActive,
    String? notes,
    List<String>? allowedAccounts,
  }) {
    return EmployeeModel(
      id: id ?? this.id,
      name: name ?? this.name,
      role: (role ?? this.role).trim().toUpperCase(),
      phone: phone ?? this.phone,
      gender: gender ?? this.gender,
      joiningDate: joiningDate ?? this.joiningDate,
      monthlySalary: monthlySalary ?? this.monthlySalary,
      isActive: isActive ?? this.isActive,
      notes: notes ?? this.notes,
      allowedAccounts: allowedAccounts ?? this.allowedAccounts,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name.trim(),
      'role': role.trim().toUpperCase(),
      'phone': phone.trim(),
      'gender': gender.trim(),
      'joining_date': joiningDate.toIso8601String().split('T').first,
      'monthly_salary': monthlySalary,
      'is_active': isActive ? 1 : 0,
      'notes': notes.trim(),
      'allowed_accounts': allowedAccounts.map((e) => e.trim()).where((e) => e.isNotEmpty).join(','),
    };
  }

  factory EmployeeModel.fromMap(Map<String, dynamic> map) {
    DateTime parsedDate;
    try {
      final dateStr = map['joining_date']?.toString();
      parsedDate = dateStr != null ? DateTime.parse(dateStr) : DateTime.now();
    } catch (_) {
      parsedDate = DateTime.now();
    }

    List<String> parsedAccounts = const [];
    final rawAcc = map['allowed_accounts'];
    if (rawAcc is String && rawAcc.trim().isNotEmpty) {
      parsedAccounts = rawAcc.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    } else if (rawAcc is List) {
      parsedAccounts = rawAcc.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
    }

    return EmployeeModel(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      role: (map['role'] as String? ?? 'OPERATOR').trim().toUpperCase(),
      phone: map['phone'] as String? ?? '',
      gender: map['gender'] as String? ?? 'Male',
      joiningDate: parsedDate,
      monthlySalary: (map['monthly_salary'] as num?)?.toDouble() ?? 0.0,
      isActive: (map['is_active'] as int? ?? 1) == 1,
      notes: map['notes'] as String? ?? '',
      allowedAccounts: parsedAccounts,
    );
  }
}
