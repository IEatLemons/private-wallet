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

Future<void> _previewFunds(
  WidgetTester tester,
  GlobalKey boundary,
  String name,
) async {
  if (!const bool.fromEnvironment('RENDER_FUNDS')) return;
  await tester.runAsync(() async {
    final image =
        await (boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary)
            .toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('build/fund-previews');
    await dir.create(recursive: true);
    await File(
      '${dir.path}/$name.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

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
            debugShowCheckedModeBanner: false,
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
      await _previewFunds(tester, boundary, 'funds-${size.width.toInt()}');
      for (final tab in ['policies', 'tasks', 'resources']) {
        await assetTap(tester, find.byKey(ValueKey('fund-tab-$tab')));
        expect(tester.takeException(), isNull);
      }
      await _previewFunds(tester, boundary, 'resources-${size.width.toInt()}');
      await assetTap(
        tester,
        find.byTooltip('内部 Gas 钱包 · ${bnbSmartChainNetwork.name}'),
      );
      await assetTap(
        tester,
        find.byKey(const ValueKey('fund-field-gasWallet')),
      );
      await assetTap(
        tester,
        find.textContaining(repo.accounts.values.single.address).last,
      );
      await assetTap(tester, find.byKey(const ValueKey('fund-form-save')));
      expect(repo.gasWallets[56]?.account, repo.accounts.keys.single);
      await assetTap(tester, find.byKey(const ValueKey('fund-add-provider')));
      expect(find.byKey(const ValueKey('fund-field-config')), findsOneWidget);
      expect(find.byKey(const ValueKey('fund-field-key')), findsOneWidget);
      await assetTap(tester, find.text('取消').last);
      expect(tester.takeException(), isNull);
      await assetTap(tester, find.byKey(const ValueKey('fund-tab-funds')));
      await assetTap(tester, find.text('单次归集'));
      expect(find.text('全部归集'), findsOneWidget);
      expect(find.text('选择币种（可多选）'), findsOneWidget);
      final token = builtinTokens.firstWhere((t) => t.networkId == 56);
      await assetTap(
        tester,
        find.byKey(const ValueKey('sweep-asset-56:native')),
      );
      await assetTap(tester, find.byKey(ValueKey('sweep-asset-${token.key}')));
      expect(find.byKey(const ValueKey('sweep-recipient-56')), findsOneWidget);
      await assetTap(tester, find.byTooltip('关闭'));
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
      await tester.pumpAndSettle();
    });
  }
  testWidgets(
    'sweep home opens on history and exposes recurring multi-asset presets',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1000, 760);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final store = MapSecretStore({});
      await WalletVault(
        store: store,
      ).importPrivateKeyWallet(privateKey: '1'.padLeft(64, '0'), networkId: 56);
      final vault = WalletVault(store: store, requirePassword: true);
      await tester.runAsync(
        () => vault.setUpProtection('synthetic-sweep-ui-password'),
      );
      final c = FundController(
        repository: FundRepository(vault, OmniAddressPools(vault)),
        makeService: (_) => throw StateError('Preview has not been submitted'),
      );
      addTearDown(c.dispose);
      await c.initialize();
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: FundsPage(
            controller: c,
            quoteService: TestQuoteService(),
            sweepsOnly: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ChoiceChip>(find.byKey(const ValueKey('sweep-history')))
            .selected,
        isTrue,
      );
      expect(find.text('暂无归集任务。'), findsOneWidget);
      expect(find.byKey(const ValueKey('fund-tab-policies')), findsNothing);
      await assetTap(tester, find.byKey(const ValueKey('new-sweep')));
      await assetTap(tester, find.byKey(const ValueKey('sweep-scope-custom')));
      expect(find.text('助记词钱包'), findsOneWidget);
      expect(find.text('独立私钥地址'), findsOneWidget);
      expect(find.byKey(const ValueKey('sweep-sources-omni')), findsOneWidget);
      await assetTap(tester, find.byKey(const ValueKey('sweep-sources-omni')));
      expect(find.text('Omni 平台'), findsOneWidget);
      expect(find.text('导入标签'), findsOneWidget);
      await assetTap(tester, find.byKey(const ValueKey('sweep-scope-all')));
      await assetTap(
        tester,
        find.byKey(const ValueKey('sweep-mode-recurring')),
      );
      expect(find.text('每周归集'), findsOneWidget);
      expect(find.text('每月归集'), findsOneWidget);
      await assetTap(
        tester,
        find.byKey(const ValueKey('sweep-preset-threshold')),
      );
      final token = builtinTokens.firstWhere((t) => t.networkId == 56);
      await assetTap(
        tester,
        find.byKey(const ValueKey('sweep-asset-56:native')),
      );
      await assetTap(tester, find.byKey(ValueKey('sweep-asset-${token.key}')));
      expect(
        find.byKey(
          const ValueKey('sweep-threshold-56:native'),
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          ValueKey('sweep-threshold-${token.key}'),
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      await assetTap(tester, find.byTooltip('关闭'));
      expect(c.recurring.rules, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      c.dispose();
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'generate and bind a private-key gas wallet from each chain row',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 650);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final vault = WalletVault(store: MapSecretStore({}));
      await vault.importPrivateKeyWallet(
        privateKey: '1'.padLeft(64, '0'),
        networkId: 56,
      );
      final active = (await vault.loadPortfolio()).activeAccountId;
      final pools = OmniAddressPools(vault);
      final repo = FundRepository(vault, pools);
      final controller = FundController(
        repository: repo,
        makeService: (_) => throw StateError('Gas setup must not contact RPC'),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: FundsPage(
            controller: controller,
            quoteService: TestQuoteService(),
            initialTab: 3,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final bsc = find.byKey(const ValueKey('generate-gas-wallet-56'));
      final save = find.byKey(const ValueKey('save-generated-private-key'));
      final secret = find.byKey(const ValueKey('generated-private-key'));
      final address = find.byKey(const ValueKey('generated-wallet-address'));
      final backup = find.byKey(
        const ValueKey('generated-private-key-backed-up'),
      );

      await assetTap(tester, bsc);
      expect(secret, findsNothing);
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      await assetTap(tester, find.text('显示私钥'));
      await assetTap(tester, find.byTooltip('关闭'));
      expect(repo.gasWallets, isEmpty);
      expect((await vault.loadPortfolio()).groups, hasLength(1));

      for (final network in [bnbSmartChainNetwork, tronMainnetNetwork]) {
        await assetTap(
          tester,
          find.byKey(ValueKey('generate-gas-wallet-${network.id}')),
        );
        expect(
          tester
              .widget<DropdownButtonFormField<int>>(
                find.byType(DropdownButtonFormField<int>),
              )
              .initialValue,
          network.id,
        );
        await assetTap(tester, find.text('显示私钥'));
        final generated = WalletAccount.fromPrivateKey(
          tester.widget<SelectableText>(secret).data!,
        );
        final shown = tester.widget<SelectableText>(address).data!;
        expect(shown, generated.addressFor(network));
        expect(repo.gasWallets[network.id], isNull);
        await assetTap(tester, backup);
        await assetTap(tester, save);
        expect(find.text('手续费与资源'), findsOneWidget);
        expect(find.text(shown), findsOneWidget);
        final configuration = repo.gasWallets[network.id]!;
        expect(configuration.account, fundAccountKey(network.id, shown));
        final defaults = FundGasWallet.defaultLimits(network.id);
        expect(configuration.topUpCap, defaults.topUpCap);
        expect(configuration.dailyCap, defaults.dailyCap);
      }

      final previous = repo.gasWallets[56]!.account;
      await repo.configureGasWallet(
        56,
        FundGasWallet(
          account: previous,
          topUpCap: BigInt.from(100),
          dailyCap: BigInt.from(200),
        ),
      );
      expect(find.text('更换 Gas 钱包'), findsNWidgets(2));
      await assetTap(tester, bsc);
      await assetTap(tester, find.text('显示私钥'));
      await assetTap(tester, backup);
      await assetTap(tester, save);
      final reopened = FundRepository(vault, pools);
      await reopened.load();
      final replacement = reopened.gasWallets[56]!;
      expect(replacement.account, isNot(previous));
      expect(replacement.topUpCap, BigInt.from(100));
      expect(replacement.dailyCap, BigInt.from(200));
      expect(reopened.accounts.containsKey(previous), isTrue);
      expect(
        reopened.gasWallets[tronMainnetNetwork.id]?.account,
        repo.gasWallets[tronMainnetNetwork.id]?.account,
      );
      expect((await vault.loadPortfolio()).activeAccountId, active);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
      await tester.pumpAndSettle();
    },
  );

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
        expect(find.text(strings.fundsText(tab)), findsWidgets);
        await assetTap(tester, find.byKey(ValueKey('fund-tab-$tab')));
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
      await tester.pumpAndSettle();
    });
  }
}
