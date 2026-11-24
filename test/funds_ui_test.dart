import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stone_wallet/main.dart';
import 'package:stone_wallet/wallet_core.dart';
import 'package:stone_wallet/l10n/generated/app_localizations.dart';
import 'widget_test.dart' show MapSecretStore;
import 'asset_test_helpers.dart' show TestQuoteService, assetTap;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    if (const bool.fromEnvironment('RENDER_FUNDS')) {
      final bytes = ByteData.sublistView(
        await File('/System/Library/Fonts/STHeiti Light.ttc').readAsBytes(),
      );
      await (FontLoader('Roboto')..addFont(Future.value(bytes))).load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    }
  });
  for (final size in [const Size(1200, 900), const Size(800, 900)]) {
    testWidgets('supervision selection classification and all tabs at $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final vault = WalletVault(store: MapSecretStore({}));
      await vault.importPrivateKeyWallet(
        privateKey: '1'.padLeft(64, '0'),
        networkId: 56,
      );
      final repo = FundRepository(vault, OmniAddressPools(vault));
      final controller = FundController(
        repository: repo,
        makeService: (_) => throw StateError('UI test must not contact RPC'),
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      await repo.saveProject('project', 'CARDPIE');
      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: MaterialApp(
            locale: const Locale('zh'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: ThemeData.dark(useMaterial3: true),
            home: FundsPage(
              controller: controller,
              quoteService: TestQuoteService(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('资金监管'), findsOneWidget);
      expect(find.textContaining('仅监测'), findsNothing);
      await assetTap(tester, find.text('选择本页'));
      await assetTap(tester, find.text('设置归属与预留'));
      await assetTap(tester, find.byKey(const ValueKey('fund-field-project')));
      await assetTap(tester, find.text('CARDPIE').last);
      await tester.enterText(
        find.byKey(const ValueKey('fund-field-platform')),
        'CARDPIE',
      );
      await assetTap(tester, find.byKey(const ValueKey('fund-field-purpose')));
      await assetTap(tester, find.text('普通钱包').last);
      await assetTap(tester, find.byKey(const ValueKey('fund-form-save')));
      expect(repo.accounts.values.single.binding.classified, true);
      if (const bool.fromEnvironment('RENDER_FUNDS')) {
        await tester.runAsync(() async {
          final image =
              await (boundary.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final dir = Directory('build/fund-previews');
          await dir.create(recursive: true);
          await File(
            '${dir.path}/funds-${size.width.toInt()}.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      for (final tab in ['归集策略', '归集任务', '手续费与资源']) {
        await assetTap(tester, find.text(tab).first);
        expect(tester.takeException(), isNull);
      }
      await assetTap(tester, find.text('租赁服务商').first);
      expect(find.byKey(const ValueKey('fund-field-config')), findsOneWidget);
      expect(find.byKey(const ValueKey('fund-field-key')), findsOneWidget);
      await assetTap(tester, find.text('取消').last);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
      await tester.pumpAndSettle();
    });
  }
  for (final locale in [
    const Locale('en'),
    const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ]) {
    testWidgets('localized supervision fits 800x600 at large text $locale', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 600);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final vault = WalletVault(store: MapSecretStore({}));
      await vault.importPrivateKeyWallet(
        privateKey: '1'.padLeft(64, '0'),
        networkId: 56,
      );
      final controller = FundController(
        repository: FundRepository(vault, OmniAddressPools(vault)),
        makeService: (_) => throw StateError('No RPC in layout tests'),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: ThemeData.light(useMaterial3: true),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: FundsPage(
            controller: controller,
            quoteService: TestQuoteService(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final strings = AppLocalizations.of(
        tester.element(find.byType(FundsPage)),
      );
      for (final tab in ['policies', 'tasks', 'resources', 'funds']) {
        await assetTap(tester, find.text(strings.fundsText(tab)).first);
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
      await tester.pumpAndSettle();
    });
  }
}
