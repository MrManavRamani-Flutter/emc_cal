import 'package:emb_cal/data/database_helper.dart';
import 'package:emb_cal/mobile/mobile_machines_tab.dart';
import 'package:emb_cal/mobile/mobile_overview_tab.dart';
import 'package:emb_cal/models/account_model.dart';
import 'package:emb_cal/models/app_user.dart';
import 'package:emb_cal/models/machine_model.dart';
import 'package:emb_cal/models/production_record.dart';
import 'package:emb_cal/models/user_activity_log.dart';
import 'package:emb_cal/mobile/mobile_production_analytics.dart';
import 'package:emb_cal/services/auth_service.dart';
import 'package:emb_cal/services/crypto_backup_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CryptoBackupService', () {
    test('encrypts and decrypts backup payloads and rejects tampering', () {
      const sample = '{"production_records":[{"designNo":"1081","totalStitch":450000}]}';
      final enc = CryptoBackupService.encryptText(sample);
      expect(enc.contains('1081'), isFalse);

      final dec = CryptoBackupService.decryptText(enc);
      expect(dec, sample);

      final tampered = enc.replaceFirst('"v":1', '"v":2');
      expect(() => CryptoBackupService.decryptText(tampered), throwsFormatException);
    });

    test('hashes and verifies salted passwords', () {
      final hash = CryptoBackupService.hashPassword('4321');
      expect(CryptoBackupService.verifyPassword('4321', hash), isTrue);
      expect(CryptoBackupService.verifyPassword('9999', hash), isFalse);
    });
  });

  group('AuthService RBAC & Activity', () {
    test('creates users, blocks disabled users, and scopes khatas', () async {
      final auth = AuthService.instance;
      final activeUser = await auth.upsertUser(
        username: 'ramesh_test',
        displayName: 'Ramesh',
        newPassword: '1234',
        role: UserRole.mobileKhataViewer,
        allowedKhatas: const ['Beads'],
        isActive: true,
      );
      expect(activeUser.canViewKhata('Beads'), isTrue);
      expect(activeUser.canViewKhata('250'), isFalse);

      final ok = await auth.login(username: 'ramesh_test', password: '1234');
      expect(ok.success, isTrue);
      expect(auth.activityLogs.isNotEmpty, isTrue);

      await auth.upsertUser(
        existingUserId: activeUser.userId,
        username: 'ramesh_test',
        displayName: 'Ramesh',
        role: UserRole.mobileKhataViewer,
        allowedKhatas: const ['Beads'],
        isActive: false,
      );
      final blocked = await auth.login(username: 'ramesh_test', password: '1234');
      expect(blocked.success, isFalse);

      // Verify remote login log binds deviceId onto Desktop user registry
      final deviceUser = await auth.upsertUser(
        username: 'suresh_lock',
        displayName: 'Suresh',
        newPassword: '1234',
        role: UserRole.mobileViewer,
        isActive: true,
      );
      expect(deviceUser.boundDeviceId, isNull);
      auth.mergeRemoteActivityLogs([
        UserActivityLog(
          id: 'log_1',
          userId: deviceUser.userId,
          displayName: 'Suresh',
          roleCode: UserRole.mobileViewer.code,
          eventType: ActivityEventType.loginSuccess,
          loginAt: DateTime.now(),
          lastActiveAt: DateTime.now(),
          deviceName: 'Pixel 8',
          deviceId: 'android_device_001',
          platform: 'android',
        ),
      ]);
      final updated = auth.users.firstWhere((u) => u.userId == deviceUser.userId);
      expect(updated.boundDeviceId, 'android_device_001');

      // Verify duplicate username is rejected
      expect(
        () => auth.upsertUser(
          username: 'SURESH_LOCK',
          displayName: 'Duplicate',
          newPassword: '1234',
          role: UserRole.mobileViewer,
        ),
        throwsArgumentError,
      );
    });

    test('DatabaseHelper blocks writes when isReadOnlyMode is true', () async {
      DatabaseHelper.instance.isReadOnlyMode = true;
      try {
        await expectLater(
          DatabaseHelper.instance.deleteRecord(999999),
          throwsStateError,
        );
      } finally {
        DatabaseHelper.instance.isReadOnlyMode = false;
      }
    });
  });

  group('MobileProductionAnalytics', () {
    test('computes Today vs Yesterday delta, idle NO WORK/NO OPERATOR, and Khata scoping', () {
      final today = DateTime(2026, 12, 31);
      final yesterday = DateTime(2026, 12, 30);

      final accounts = [
        AccountModel(name: 'Beads', colorHex: '#2563EB', area: ''),
        AccountModel(name: '250', colorHex: '#10B981', area: ''),
      ];
      final machines = [
        MachineModel(name: 'M-01', machineNo: 'M-01', accountName: 'Beads', headCapacity: 38),
        MachineModel(name: 'M-02', machineNo: 'M-02', accountName: '250', headCapacity: 28),
      ];
      final records = [
        ProductionRecord(
          date: today,
          designNo: '101',
          machineNo: 'M-01',
          totalStitch: 400000,
          finalStitch: 4000,
          rate: 1.0,
          amount: 4000,
          heads: 38,
          finalAmount: 4000,
          accountName: 'Beads',
          shift: 'Day',
        ),
        ProductionRecord(
          date: today,
          designNo: '',
          machineNo: 'M-02',
          totalStitch: 0,
          finalStitch: 0,
          rate: 0.6,
          amount: 0,
          heads: 28,
          finalAmount: 0,
          notes: 'NO OPERATOR',
          accountName: '250',
          shift: 'Day',
        ),
        ProductionRecord(
          date: yesterday,
          designNo: '100',
          machineNo: 'M-01',
          totalStitch: 500000,
          finalStitch: 5000,
          rate: 1.0,
          amount: 5000,
          heads: 38,
          finalAmount: 5000,
          accountName: 'Beads',
          shift: 'Day',
        ),
      ];

      final summary = MobileProductionAnalytics.compute(
        allRecords: records,
        accounts: accounts,
        machines: machines,
        mode: MobileDateFilterMode.today,
        selectedDate: today,
        selectedMonth: DateTime(2026, 12, 1),
        khataFilter: 'All Khatas',
        lowThreshold: 300000,
        nowOverride: today,
      );

      expect(summary.totalAmount, 4000);
      expect(summary.prevAmount, 5000);
      expect(summary.deltaAmount, -1000);
      expect(summary.idleRecords.length, 1);
      expect(summary.idleRecords.first.notes, 'NO OPERATOR');
      expect(summary.filledSlots, 2);
      expect(summary.expectedSlots, 4);
    });

    testWidgets('MobileOverviewTab and MobileMachinesTab render cleanly on 360x780 viewport', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final today = DateTime(2026, 12, 31);
      final summary = MobileProductionAnalytics.compute(
        allRecords: [
          ProductionRecord(
            date: today,
            designNo: '1081',
            machineNo: 'M-01',
            totalStitch: 420000,
            finalStitch: 4200,
            rate: 1.0,
            amount: 4200,
            heads: 38,
            finalAmount: 4200,
            accountName: 'Beads',
            shift: 'Day',
            operatorName: 'Ramesh',
          ),
        ],
        accounts: [AccountModel(name: 'Beads', colorHex: '#2563EB', area: '')],
        machines: [MachineModel(name: 'M-01', machineNo: 'M-01', accountName: 'Beads', headCapacity: 38)],
        mode: MobileDateFilterMode.today,
        selectedDate: today,
        selectedMonth: DateTime(2026, 12, 1),
        khataFilter: 'All Khatas',
        lowThreshold: 300000,
        nowOverride: today,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MobileOverviewTab(summary: summary),
          ),
        ),
      );
      expect(find.text('Beads (1/2 slots)'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MobileMachinesTab(
              records: summary.currentRecords,
              lowThreshold: 300000,
            ),
          ),
        ),
      );
      expect(find.text('Beads • M-01'), findsOneWidget);
    });
  });
}
