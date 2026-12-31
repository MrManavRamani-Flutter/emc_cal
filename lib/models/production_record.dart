import 'package:intl/intl.dart';

class ProductionRecord {
  static const String methodStitch = 'stitch';
  static const String methodRateMeter = 'rate_meter';
  static const String methodRatePieces = 'rate_pieces';
  static const List<String> itemTypes = ['TOP', 'SLEEV', 'KALI', 'LACE'];
  static const List<String> quickNoteOptions = [
    'NO WORK',
    'NO OPERATOR',
    'MAAL NATHI',
    'MACHINE BANDH',
  ];

  final int? id;
  final DateTime date;
  final DateTime? createdAt;
  final String designNo;
  final String machineNo;
  final int totalStitch;
  final double finalStitch;
  final double rate;
  final double amount;
  final int heads;
  final double finalAmount;
  final String notes;
  final String accountName;
  final String shift; // 'Day' or 'Night'
  final String operatorName;
  final String frame;
  final int threadBreakingCount;
  final String embDesignTime; // Fixed HH:MM format, e.g. '02:30'
  final String calculationMethod; // 'stitch', 'rate_meter', or 'rate_pieces'
  final double meter;
  final int pieces;
  final String itemType; // '', 'TOP', 'SLEEV', 'KALI', 'LACE'
  final bool isSample; // Sample entries are tracked separately from real production

  bool get isRateMeterMethod => calculationMethod == methodRateMeter;
  bool get isRatePiecesMethod => calculationMethod == methodRatePieces;
  bool get isCustomCalcMethod => isRateMeterMethod || isRatePiecesMethod;

  ProductionRecord({
    this.id,
    required this.date,
    this.createdAt,
    required this.designNo,
    required this.machineNo,
    required this.totalStitch,
    required this.finalStitch,
    required this.rate,
    required this.amount,
    required this.heads,
    required this.finalAmount,
    this.notes = '',
    this.accountName = '250 Area',
    this.shift = 'Day',
    this.operatorName = '',
    this.frame = '',
    this.threadBreakingCount = 0,
    this.embDesignTime = '00:00',
    String calculationMethod = methodStitch,
    this.meter = 0.0,
    this.pieces = 0,
    this.itemType = '',
    this.isSample = false,
  }) : calculationMethod = (calculationMethod == methodRateMeter || calculationMethod == methodRatePieces)
            ? calculationMethod
            : methodStitch;

  ProductionRecord copyWith({
    int? id,
    DateTime? date,
    DateTime? createdAt,
    String? designNo,
    String? machineNo,
    int? totalStitch,
    double? finalStitch,
    double? rate,
    double? amount,
    int? heads,
    double? finalAmount,
    String? notes,
    String? accountName,
    String? shift,
    String? operatorName,
    String? frame,
    int? threadBreakingCount,
    String? embDesignTime,
    String? calculationMethod,
    double? meter,
    int? pieces,
    String? itemType,
    bool? isSample,
  }) {
    return ProductionRecord(
      id: id ?? this.id,
      date: date ?? this.date,
      createdAt: createdAt ?? this.createdAt,
      designNo: designNo ?? this.designNo,
      machineNo: machineNo ?? this.machineNo,
      totalStitch: totalStitch ?? this.totalStitch,
      finalStitch: finalStitch ?? this.finalStitch,
      rate: rate ?? this.rate,
      amount: amount ?? this.amount,
      heads: heads ?? this.heads,
      finalAmount: finalAmount ?? this.finalAmount,
      notes: notes ?? this.notes,
      accountName: accountName ?? this.accountName,
      shift: shift ?? this.shift,
      operatorName: operatorName ?? this.operatorName,
      frame: frame ?? this.frame,
      threadBreakingCount: threadBreakingCount ?? this.threadBreakingCount,
      embDesignTime: embDesignTime ?? this.embDesignTime,
      calculationMethod: calculationMethod ?? this.calculationMethod,
      meter: meter ?? this.meter,
      pieces: pieces ?? this.pieces,
      itemType: itemType ?? this.itemType,
      isSample: isSample ?? this.isSample,
    );
  }

  String get formattedDate => DateFormat('dd-MM-yyyy').format(date);
  String get isoDate => DateFormat('yyyy-MM-dd').format(date);
  String get formattedCreatedAt => createdAt != null ? DateFormat('dd-MM-yyyy HH:mm:ss').format(createdAt!) : '';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': isoDate,
      'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
      'design_no': designNo,
      'machine_no': machineNo,
      'total_stitch': totalStitch,
      'final_stitch': finalStitch,
      'rate': rate,
      'amount': amount,
      'heads': heads,
      'final_amount': finalAmount,
      'notes': notes,
      'account_name': accountName,
      'shift': shift,
      'operator_name': operatorName,
      'frame': frame,
      'thread_breaking_count': threadBreakingCount,
      'emb_design_time': embDesignTime,
      'calculation_method': calculationMethod,
      'meter': meter,
      'pieces': pieces,
      'item_type': itemType,
      'is_sample': isSample ? 1 : 0,
    };
  }

  factory ProductionRecord.fromMap(Map<String, dynamic> map) {
    DateTime parsedDate;
    try {
      final dateStr = map['date'] as String? ?? '';
      if (dateStr.contains('-')) {
        final parts = dateStr.split('-');
        if (parts[0].length == 4) {
          parsedDate = DateTime.parse(dateStr);
        } else {
          // dd-MM-yyyy
          parsedDate = DateFormat('dd-MM-yyyy').parse(dateStr);
        }
      } else {
        parsedDate = DateTime.now();
      }
    } catch (_) {
      parsedDate = DateTime.now();
    }

    final createdAtStr = map['created_at']?.toString();
    final DateTime? parsedCreatedAt =
        (createdAtStr != null && createdAtStr.isNotEmpty) ? DateTime.tryParse(createdAtStr) : null;

    return ProductionRecord(
      id: map['id'] as int?,
      date: parsedDate,
      createdAt: parsedCreatedAt,
      designNo: map['design_no'] as String? ?? '',
      machineNo: map['machine_no'] as String? ?? '',
      totalStitch: (map['total_stitch'] as num?)?.toInt() ?? 0,
      finalStitch: (map['final_stitch'] as num?)?.toDouble() ?? 0.0,
      rate: (map['rate'] as num?)?.toDouble() ?? 0.0,
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      heads: (map['heads'] as num?)?.toInt() ?? 0,
      finalAmount: (map['final_amount'] as num?)?.toDouble() ?? 0.0,
      notes: map['notes'] as String? ?? '',
      accountName: map['account_name'] as String? ?? (map['category'] as String? ?? '250 Area'),
      shift: map['shift'] as String? ?? 'Day',
      operatorName: map['operator_name'] as String? ?? '',
      frame: map['frame'] as String? ?? '',
      threadBreakingCount: (map['thread_breaking_count'] as num?)?.toInt() ?? 0,
      embDesignTime: (map['emb_design_time'] as String?)?.isNotEmpty == true
          ? map['emb_design_time'] as String
          : '00:00',
      calculationMethod: () {
        final m = (map['calculation_method'] as String? ?? '').trim();
        if (m == methodRateMeter || m == 'rate_head') return methodRateMeter;
        if (m == methodRatePieces) return methodRatePieces;
        return methodStitch;
      }(),
      meter: (map['meter'] as num?)?.toDouble() ?? 0.0,
      pieces: (map['pieces'] as num?)?.toInt() ?? 0,
      itemType: (map['item_type'] as String? ?? '').trim().toUpperCase(),
      isSample: (map['is_sample'] as num?)?.toInt() == 1 || map['is_sample'] == true,
    );
  }
}
