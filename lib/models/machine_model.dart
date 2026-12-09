class MachineModel {
  final int? id;
  final String machineNo;
  final String name;
  final int headCapacity;
  final bool isActive;
  final String notes;
  final String accountName; // Optional Khata/Department ('400 Area', '250 Area', 'Beads', or '' for All)
  final String defaultOperator; // Optional default operator assigned to this machine

  MachineModel({
    this.id,
    required this.machineNo,
    required this.name,
    required this.headCapacity,
    this.isActive = true,
    this.notes = '',
    this.accountName = '',
    this.defaultOperator = '',
  });

  MachineModel copyWith({
    int? id,
    String? machineNo,
    String? name,
    int? headCapacity,
    bool? isActive,
    String? notes,
    String? accountName,
    String? defaultOperator,
  }) {
    return MachineModel(
      id: id ?? this.id,
      machineNo: machineNo ?? this.machineNo,
      name: name ?? this.name,
      headCapacity: headCapacity ?? this.headCapacity,
      isActive: isActive ?? this.isActive,
      notes: notes ?? this.notes,
      accountName: accountName ?? this.accountName,
      defaultOperator: defaultOperator ?? this.defaultOperator,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'machine_no': machineNo,
      'name': name,
      'head_capacity': headCapacity,
      'is_active': isActive ? 1 : 0,
      'notes': notes,
      'account_name': accountName,
      'default_operator': defaultOperator,
    };
  }

  factory MachineModel.fromMap(Map<String, dynamic> map) {
    return MachineModel(
      id: map['id'] as int?,
      machineNo: map['machine_no'] as String? ?? '',
      name: map['name'] as String? ?? '',
      headCapacity: (map['head_capacity'] as num?)?.toInt() ?? 12,
      isActive: (map['is_active'] as int? ?? 1) == 1,
      notes: map['notes'] as String? ?? '',
      accountName: (map['account_name'] as String? ?? '').trim(),
      defaultOperator: (map['default_operator'] as String? ?? '').trim(),
    );
  }
}
