import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skincare_routine_app/main.dart';
import 'package:skincare_routine_app/services/api_sync_service.dart';
import 'package:skincare_routine_app/services/export_service.dart';
import 'package:skincare_routine_app/services/local_storage_service.dart';
import 'package:skincare_routine_app/services/notification_service.dart';
import 'package:skincare_routine_app/services/sandbox_file_service.dart';
import 'package:skincare_routine_app/services/security_service.dart';
import 'package:skincare_routine_app/ui/widgets/botanical_widgets.dart';

void main() {
  late Directory tempDir;
  late LocalStorageService localStorage;
  late SandboxFileService fileService;
  late SecurityService securityService;
  late NotificationService notificationService;
  late ExportService exportService;
  late ApiSyncService apiSyncService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    localStorage = LocalStorageService(prefs);
    await localStorage.ensureSchemaVersion();
    tempDir = await Directory.systemTemp.createTemp('beauty_ui_test_');
    fileService = SandboxFileService(
      documentsDirProvider: () async => tempDir,
      prefs: prefs,
    );
    securityService = SecurityService(prefs);
    notificationService = NotificationService();
    exportService = ExportService(fileService);
    apiSyncService = ApiSyncService();
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Widget buildTestApp() {
    return SkincareRoutineApp(
      localStorage: localStorage,
      fileService: fileService,
      notificationService: notificationService,
      securityService: securityService,
      exportService: exportService,
      apiSyncService: apiSyncService,
    );
  }

  testWidgets(
      'renders home, routine builder, step editor, progress, products, settings, and active timer',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> tapTab(String label) async {
      await tester.tap(
        find.descendant(
          of: find.byType(BotanicalBottomNavBar),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    // Home dashboard with hero banner, streak card and seeded routines.
    expect(find.text('GLOW and GO !'), findsOneWidget);
    expect(find.text('Your Skincare Routine'), findsOneWidget);
    expect(find.text('Morning Basic Routine'), findsOneWidget);
    expect(find.text('Night Basic Routine'), findsOneWidget);
    expect(find.text('0 Day Streak'), findsOneWidget);

    // Routine builder
    await tester.tap(find.byTooltip('Edit routine').first);
    await tester.pumpAndSettle();
    expect(find.text('Edit Routine'), findsOneWidget);
    expect(find.text('Routine Name'), findsOneWidget);
    expect(find.text('Auto-Advance'), findsOneWidget);
    expect(find.textContaining('Drag to reorder'), findsOneWidget);

    // Step editor bottom sheet
    await tester.tap(find.text('+ Add Step'));
    await tester.pumpAndSettle();
    expect(find.text('Add Step'), findsOneWidget);
    expect(find.text('Product Name'), findsOneWidget);
    expect(find.text('Save Step'), findsOneWidget);
    Navigator.of(tester.element(find.text('Save Step'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Your Skincare Routine'), findsOneWidget);

    // Progress tab
    await tapTab('Progress');
    expect(find.text('Current Streak'), findsOneWidget);
    expect(find.text('Longest Streak'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);

    // Products tab
    await tapTab('Products');
    expect(find.text('Product Shelf'), findsOneWidget);
    expect(find.textContaining('No products yet'), findsOneWidget);

    await tester.tap(find.text('+  Add'));
    await tester.pumpAndSettle();
    expect(find.text('Add new product'), findsOneWidget);
    expect(find.text('PAO period (After opening)'), findsOneWidget);
    Navigator.of(tester.element(find.text('Add new product'))).pop();
    await tester.pumpAndSettle();

    // Settings tab
    await tapTab('Settings');
    expect(find.text('Enable dark mode'), findsOneWidget);
    expect(find.text('Sound Alert'), findsOneWidget);
    expect(find.text('Security & Privacy'), findsOneWidget);
    expect(find.text('Optional Cloud Sync'), findsOneWidget);

    // Start a routine and pause the active timer.
    await tapTab('Home');
    await tester.tap(find.text('Morning Basic Routine'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Step 1 / 4 • Cleanser'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);

    await tester.tap(find.text('Pause'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Resume'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Your Skincare Routine'), findsOneWidget);
  });
}
