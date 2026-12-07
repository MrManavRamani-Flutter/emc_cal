import 'package:intl/intl.dart';

class ActivityLogModel {
  final int? id;
  final DateTime timestamp;
  final String action; // ADD, UPDATE, DELETE, RESTORE, SETTINGS, BACKUP
  final String module; // Production, Employee, Customer, Material, Expense, Master, Settings
  final String title;
  final String details;

  ActivityLogModel({
    this.id,
    required this.timestamp,
    required this.action,
    required this.module,
    required this.title,
    this.details = '',
  });

  String get formattedTimestamp => DateFormat('dd-MM-yyyy hh:mm:ss a').format(timestamp);

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'timestamp': timestamp.toIso8601String(),
      'action': action,
      'module': module,
      'title': title,
      'details': details,
    };
  }

  factory ActivityLogModel.fromMap(Map<String, dynamic> map) {
    return ActivityLogModel(
      id: map['id'] as int?,
      timestamp: DateTime.tryParse(map['timestamp'] as String? ?? '') ?? DateTime.now(),
      action: (map['action'] as String? ?? 'INFO').toUpperCase(),
      module: map['module'] as String? ?? 'System',
      title: map['title'] as String? ?? '',
      details: map['details'] as String? ?? '',
    );
  }
}

