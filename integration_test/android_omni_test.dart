import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:stone_wallet/wallet_core.dart';

const _password = 'Isolated Android test wallet';
const _phrase =
    'abandon abandon abandon abandon abandon abandon abandon abandon '
    'abandon abandon abandon about';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android preserves Omni cursors and pending batches after lock', (
    tester,
  ) async {
    if (!Platform.isAndroid) return;
    // Run on a fresh emulator because this test enrolls a wallet password.
    final vault = WalletVault();
    await vault.protection!.load();
    expect(vault.protection!.configured, isFalse);
    await vault.setUpProtection(_password);
    final requests = <http.Request>[];
    final pools = OmniAddressPools(
      vault,
      clientFactory: () => MockClient((request) async {
        requests.add(request);
        return http.Response('', 401);
      }),
    );
    final device = await pools.device();
    final connection = OmniPoolConnection(
      'https://omni-fixture.invalid',
      device.id,
      device.publicKey,
      device.fingerprint,
    );
    const platform = 'integration-test';

    await expectLater(
      pools.addProject('Offline fixture', connection),
      throwsA(
        isA<AddressPoolException>().having(
          (error) => error.code,
          'code',
          'device_auth',
        ),
      ),
    );
    final signed = requests.single;
    expect(signed.headers['x-vault-device'], device.id);
    expect(base64.decode(signed.headers['x-vault-signature']!).length, 384);

    await pools.initialize(connection, 'new-fixture', pools.newMnemonic());
    expect(await pools.derivationProgress(connection, 'new-fixture'), (
      bsc: 0,
      tron: 0,
    ));

    await expectLater(
      pools.initialize(connection, platform, 'invalid fixture words'),
      throwsA(isA<AddressPoolException>()),
    );
    await pools.initialize(connection, platform, _phrase);
    await pools.generate(connection, platform, 'bsc', 3);
    await pools.generate(connection, platform, 'tron', 1);
    await pools.generate(connection, platform, 'bsc', 2);
    expect(await pools.derivationProgress(connection, platform), (
      bsc: 5,
      tron: 1,
    ));
    final original = await pools.batches(connection, platform);
    expect(original.map((batch) => batch['first_index']), [3, 0, 0]);
    expect(original.every((batch) => batch['uploaded'] == 0), isTrue);

    final temp = await Directory.systemTemp.createTemp('omni-integration-');
    addTearDown(() => temp.delete(recursive: true));
    await pools.backup(
      connection,
      platform,
      File('${temp.path}/platform.akpool'),
      _password,
    );
    await vault.protection!.lock();
    await expectLater(
      pools.derivationProgress(connection, platform),
      throwsA(isA<WalletInputException>()),
    );

    final reopened = WalletVault();
    await reopened.protection!.load();
    await reopened.protection!.unlock(_password);
    final restored = OmniAddressPools(reopened);
    expect((await restored.device()).fingerprint, device.fingerprint);
    expect(await restored.derivationProgress(connection, platform), (
      bsc: 5,
      tron: 1,
    ));
    final batches = await restored.batches(connection, platform);
    expect(
      batches.map((batch) => batch['id']),
      original.map((batch) => batch['id']),
    );
    expect(
      batches.every(
        (batch) => batch['backed_up'] == 1 && batch['uploaded'] == 0,
      ),
      isTrue,
    );
    expect(
      await restored.batchAddresses(
        connection,
        platform,
        batches.first['id'] as String,
      ),
      deriveOmniPoolAddresses(_phrase, 'bsc', 3, 2),
    );
  });
}
