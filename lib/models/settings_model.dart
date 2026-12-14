import '../core/utils/decimal_utils.dart';

class SettingsModel {
  final String companyName;
  final String operatorName;
  final String currencySymbol;
  final double stitchDivider;
  final String stitchFormulaMode; // 'stitch_head_first' (image default) or 'divide_first_legacy'

  static const String formulaImageHeadFirst = 'stitch_head_first';
  static const String formulaClassicDivideFirst = 'divide_first_legacy';
  final List<double> availableRates;
  final List<int> availableHeads;
  final double defaultRate;
  final int defaultHeads;
  final String dateFormat;
  final int autoRefreshIntervalSeconds;
  final bool isDarkMode;
  final String themeColorHex;
  final List<String> employeeRoles;
  final List<String> expenseCategories;
  final String senderPhone;
  final bool whatsappAutoSend;
  final String whatsappMessageLanguage;
  final String appLanguage; // 'en', 'gu', 'hi' (English default)
  final double fontScale; // 0.85 to 1.30, default 1.0
  final String companyAddress;
  final String companyPhone;
  final String companyGst;
  final String pdfFooterNote;
  final String uiDensity; // 'comfortable' or 'compact'
  final int lowProductionStitchThreshold;
  final String appLogoPath;
  final String editPassword;
  final List<String> designItems;
  final Map<String, double> designItemRates;

  static const List<String> defaultDesignItems = [
    'TOP',
    'SLEEV',
    'KALI',
    'LACE',
  ];

  static const List<String> defaultRoles = [
    'MACHINE OPERATOR',
    'OPERATOR',
    'MASTER',
    'KARIGAR',
    'HELPER',
    'DESIGNER',
    'CHECKER',
    'MANAGER',
    'OTHER',
  ];

  static const List<String> defaultExpenseCategories = [
    'LIGHT_BILL',
    'RENT',
    'MACHINE_REPAIR',
    'MACHINE_OIL',
    'TEA_SNACKS',
    'TRANSPORT_TEMPO',
    'PETROL_CONVEYANCE',
    'BOBBIN_ACCESSORIES',
    'THREAD_CUTTING',
    'OFFICE_EXPENSE',
    'COMPUTER_WIFI',
    'CURTAINS_COVERS',
    'WATER_EXPENSE',
    'IRONING_FOLDING',
    'ELECTRIC_MAINTENANCE',
    'CLIENT_HOSPITALITY',
    'NEW_MACHINERY',
    'PETTY_CASH',
    'OTHER',
  ];

  SettingsModel({
    this.companyName = 'OM MAVTAR GROUP',
    this.operatorName = 'Single User',
    this.currencySymbol = '₹',
    this.stitchDivider = 1000.0,
    this.stitchFormulaMode = formulaImageHeadFirst,
    this.availableRates = const [1.00, 1.25, 1.50, 1.75, 2.00],
    this.availableHeads = const [6, 8, 10, 12, 14, 15, 16, 18, 20],
    this.defaultRate = 1.25,
    this.defaultHeads = 12,
    this.dateFormat = 'dd-MM-yyyy',
    this.autoRefreshIntervalSeconds = 120,
    this.isDarkMode = false,
    this.themeColorHex = '#0066FF',
    this.employeeRoles = defaultRoles,
    this.expenseCategories = defaultExpenseCategories,
    this.senderPhone = '',
    this.whatsappAutoSend = false,
    this.whatsappMessageLanguage = 'English',
    this.appLanguage = 'en',
    this.fontScale = 1.0,
    this.companyAddress = '',
    this.companyPhone = '',
    this.companyGst = '',
    this.pdfFooterNote = '',
    this.uiDensity = 'comfortable',
    this.lowProductionStitchThreshold = 300000,
    this.appLogoPath = '',
    this.editPassword = '1234',
    this.designItems = defaultDesignItems,
    this.designItemRates = const {},
  });

  /// Returns the configured default rate (> 0) for a design item, or null.
  double? defaultRateForItem(String itemType) {
    final key = itemType.trim().toUpperCase();
    if (key.isEmpty) return null;
    final r = designItemRates[key];
    return (r != null && r > 0) ? r : null;
  }

  SettingsModel copyWith({
    String? companyName,
    String? operatorName,
    String? currencySymbol,
    double? stitchDivider,
    String? stitchFormulaMode,
    List<double>? availableRates,
    List<int>? availableHeads,
    double? defaultRate,
    int? defaultHeads,
    String? dateFormat,
    int? autoRefreshIntervalSeconds,
    bool? isDarkMode,
    String? themeColorHex,
    List<String>? employeeRoles,
    List<String>? expenseCategories,
    String? senderPhone,
    bool? whatsappAutoSend,
    String? whatsappMessageLanguage,
    String? appLanguage,
    double? fontScale,
    String? companyAddress,
    String? companyPhone,
    String? companyGst,
    String? pdfFooterNote,
    String? uiDensity,
    int? lowProductionStitchThreshold,
    String? appLogoPath,
    String? editPassword,
    List<String>? designItems,
    Map<String, double>? designItemRates,
  }) {
    return SettingsModel(
      companyName: companyName ?? this.companyName,
      operatorName: operatorName ?? this.operatorName,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      stitchDivider: stitchDivider ?? this.stitchDivider,
      stitchFormulaMode: stitchFormulaMode ?? this.stitchFormulaMode,
      availableRates: availableRates ?? this.availableRates,
      availableHeads: availableHeads ?? this.availableHeads,
      defaultRate: defaultRate ?? this.defaultRate,
      defaultHeads: defaultHeads ?? this.defaultHeads,
      dateFormat: dateFormat ?? this.dateFormat,
      autoRefreshIntervalSeconds: autoRefreshIntervalSeconds ?? this.autoRefreshIntervalSeconds,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      themeColorHex: themeColorHex ?? this.themeColorHex,
      employeeRoles: employeeRoles != null
          ? employeeRoles.map((e) => e.trim().toUpperCase()).where((e) => e.isNotEmpty).toSet().toList()
          : this.employeeRoles,
      expenseCategories: expenseCategories != null
          ? expenseCategories.map((e) => e.trim().toUpperCase()).where((e) => e.isNotEmpty).toSet().toList()
          : this.expenseCategories,
      senderPhone: senderPhone ?? this.senderPhone,
      whatsappAutoSend: whatsappAutoSend ?? this.whatsappAutoSend,
      whatsappMessageLanguage: whatsappMessageLanguage ?? this.whatsappMessageLanguage,
      appLanguage: appLanguage ?? this.appLanguage,
      fontScale: fontScale ?? this.fontScale,
      companyAddress: companyAddress ?? this.companyAddress,
      companyPhone: companyPhone ?? this.companyPhone,
      companyGst: companyGst ?? this.companyGst,
      pdfFooterNote: pdfFooterNote ?? this.pdfFooterNote,
      uiDensity: uiDensity ?? this.uiDensity,
      lowProductionStitchThreshold: lowProductionStitchThreshold ?? this.lowProductionStitchThreshold,
      appLogoPath: appLogoPath ?? this.appLogoPath,
      editPassword: editPassword ?? this.editPassword,
      designItems: designItems != null
          ? designItems.map((e) => e.trim().toUpperCase()).where((e) => e.isNotEmpty).toSet().toList()
          : this.designItems,
      designItemRates: designItemRates != null
          ? Map<String, double>.unmodifiable({
              for (final e in designItemRates.entries)
                if (e.key.trim().isNotEmpty && e.value > 0)
                  e.key.trim().toUpperCase(): DecimalUtils.round4(e.value),
            })
          : this.designItemRates,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'company_name': companyName,
      'operator_name': operatorName,
      'currency_symbol': currencySymbol,
      'stitch_divider': stitchDivider,
      'stitch_formula_mode': stitchFormulaMode,
      'available_rates': availableRates.join(','),
      'available_heads': availableHeads.join(','),
      'default_rate': defaultRate,
      'default_heads': defaultHeads,
      'date_format': dateFormat,
      'auto_refresh_seconds': autoRefreshIntervalSeconds,
      'is_dark_mode': isDarkMode ? 1 : 0,
      'theme_color_hex': themeColorHex,
      'employee_roles': employeeRoles.join(','),
      'expense_categories': expenseCategories.join(','),
      'sender_phone': senderPhone,
      'whatsapp_auto_send': whatsappAutoSend ? 1 : 0,
      'whatsapp_message_language': whatsappMessageLanguage,
      'app_language': appLanguage,
      'font_scale': fontScale,
      'company_address': companyAddress,
      'company_phone': companyPhone,
      'company_gst': companyGst,
      'pdf_footer_note': pdfFooterNote,
      'ui_density': uiDensity,
      'low_production_stitch_threshold': lowProductionStitchThreshold,
      'app_logo_path': appLogoPath,
      'edit_password': editPassword,
      'design_items': designItems.map((item) {
        final key = item.trim().toUpperCase();
        final r = designItemRates[key];
        if (r != null && r > 0) {
          return '$key:${DecimalUtils.formatInput(r, blankIfZero: false)}';
        }
        return key;
      }).join(','),
    };
  }

  factory SettingsModel.fromMap(Map<String, dynamic> map) {
    List<double> parseRates(dynamic val) {
      if (val is String && val.isNotEmpty) {
        return val.split(',').map((e) => double.tryParse(e.trim()) ?? 1.25).toList();
      }
      return const [1.00, 1.25, 1.50, 1.75, 2.00];
    }

    List<int> parseHeads(dynamic val) {
      if (val is String && val.isNotEmpty) {
        return val.split(',').map((e) => int.tryParse(e.trim()) ?? 12).toList();
      }
      return const [6, 8, 10, 12, 14, 15, 16, 18, 20];
    }

    List<String> parseRoles(dynamic val) {
      if (val is String && val.trim().isNotEmpty) {
        final list = val
            .split(',')
            .map((e) => e.trim().toUpperCase())
            .where((e) => e.isNotEmpty)
            .toSet()
            .toList();
        if (list.isNotEmpty) return list;
      }
      return SettingsModel.defaultRoles;
    }

    List<String> parseExpenseCategories(dynamic val) {
      if (val is String && val.trim().isNotEmpty) {
        final list = val
            .split(',')
            .map((e) => e.trim().toUpperCase())
            .where((e) => e.isNotEmpty)
            .toSet()
            .toList();
        if (list.isNotEmpty) return list;
      }
      return SettingsModel.defaultExpenseCategories;
    }

    final parsedDesignItems = <String>[];
    final parsedDesignItemRates = <String, double>{};
    final rawDesignVal = map['design_items'];
    if (rawDesignVal is String && rawDesignVal.trim().isNotEmpty) {
      for (final rawToken in rawDesignVal.split(',')) {
        final token = rawToken.trim();
        if (token.isEmpty) continue;
        final colonIdx = token.lastIndexOf(':');
        if (colonIdx > 0) {
          final name = token.substring(0, colonIdx).trim().toUpperCase();
          final rateVal = double.tryParse(token.substring(colonIdx + 1).trim());
          if (name.isNotEmpty) {
            if (!parsedDesignItems.contains(name)) parsedDesignItems.add(name);
            if (rateVal != null && rateVal > 0) {
              parsedDesignItemRates[name] = DecimalUtils.round4(rateVal);
            }
            continue;
          }
        }
        final upper = token.toUpperCase();
        if (!parsedDesignItems.contains(upper)) parsedDesignItems.add(upper);
      }
    }
    if (parsedDesignItems.isEmpty) {
      parsedDesignItems.addAll(SettingsModel.defaultDesignItems);
    }

    return SettingsModel(
      companyName: map['company_name'] as String? ?? 'OM MAVTAR GROUP',
      operatorName: map['operator_name'] as String? ?? 'Single User',
      currencySymbol: map['currency_symbol'] as String? ?? '₹',
      stitchDivider: (map['stitch_divider'] as num?)?.toDouble() ?? 1000.0,
      stitchFormulaMode: (map['stitch_formula_mode'] as String?)?.isNotEmpty == true
          ? map['stitch_formula_mode'] as String
          : formulaImageHeadFirst,
      availableRates: parseRates(map['available_rates']),
      availableHeads: parseHeads(map['available_heads']),
      defaultRate: (map['default_rate'] as num?)?.toDouble() ?? 1.25,
      defaultHeads: (map['default_heads'] as num?)?.toInt() ?? 12,
      dateFormat: map['date_format'] as String? ?? 'dd-MM-yyyy',
      autoRefreshIntervalSeconds: (map['auto_refresh_seconds'] as num?)?.toInt() ?? 120,
      isDarkMode: (map['is_dark_mode'] as num?)?.toInt() == 1,
      themeColorHex: map['theme_color_hex'] as String? ?? '#0066FF',
      employeeRoles: parseRoles(map['employee_roles']),
      expenseCategories: parseExpenseCategories(map['expense_categories']),
      senderPhone: map['sender_phone'] as String? ?? '',
      whatsappAutoSend: (map['whatsapp_auto_send'] as num?)?.toInt() == 1,
      whatsappMessageLanguage: () {
        final wLang = map['whatsapp_message_language'] as String?;
        if (wLang == null || wLang.isEmpty || wLang.toLowerCase() == 'both') {
          return 'English';
        }
        return wLang;
      }(),
      appLanguage: () {
        final lang = map['app_language'] as String? ?? 'en';
        if (lang == 'en_gu' || lang == 'en_hi' || lang.isEmpty) {
          return 'en';
        }
        return lang;
      }(),
      fontScale: (map['font_scale'] as num?)?.toDouble() ?? 1.0,
      companyAddress: map['company_address'] as String? ?? '',
      companyPhone: map['company_phone'] as String? ?? '',
      companyGst: map['company_gst'] as String? ?? '',
      pdfFooterNote: map['pdf_footer_note'] as String? ?? '',
      uiDensity: map['ui_density'] as String? ?? 'comfortable',
      lowProductionStitchThreshold: (map['low_production_stitch_threshold'] as num?)?.toInt() ?? 300000,
      appLogoPath: map['app_logo_path'] as String? ?? '',
      editPassword: (map['edit_password'] as String?)?.isNotEmpty == true ? map['edit_password'] as String : '1234',
      designItems: parsedDesignItems,
      designItemRates: Map<String, double>.unmodifiable(parsedDesignItemRates),
    );
  }
}
