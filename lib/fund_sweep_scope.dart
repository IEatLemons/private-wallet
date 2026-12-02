part of 'wallet_core.dart';

enum SweepSourceKind { mnemonic, privateKey, omni, importTag }

typedef SweepSourceKey = (SweepSourceKind, String);
typedef SweepPlatform = ({String project, String code});

class SweepSourceOption {
  SweepSourceOption._(this.key, this.label, this._platform);

  final SweepSourceKey key;
  final String label;
  final SweepPlatform? _platform;
  final _accounts = <String>{};
  SweepSourceKind get kind => key.$1;
  int get addressCount => _accounts.length;
}

/// The address set resolved from the wallet groups and platform selectors.
class SweepSources {
  SweepSources._(Set<String> wallets, Map<String, Set<SweepPlatform>> platforms)
    : wallets = Set.unmodifiable(wallets),
      platforms = Map.unmodifiable(
        platforms.map((key, owners) => MapEntry(key, Set.unmodifiable(owners))),
      );

  factory SweepSources.select(
    Iterable<SweepSourceOption> options, {
    Set<SweepSourceKey>? selected,
  }) {
    final wallets = <String>{};
    final platforms = <String, Set<SweepPlatform>>{};
    for (final option in options) {
      if (selected != null && !selected.contains(option.key)) continue;
      final owner = option._platform;
      if (owner == null) {
        wallets.addAll(option._accounts);
      } else {
        for (final key in option._accounts) {
          (platforms[key] ??= {}).add(owner);
        }
      }
    }
    wallets.removeAll(platforms.keys);
    return SweepSources._(wallets, platforms);
  }

  final Set<String> wallets;
  final Map<String, Set<SweepPlatform>> platforms;
  Set<String> get accounts => {...wallets, ...platforms.keys};
  Set<int> get walletChains => wallets.map(_sweepAccountChain).toSet();
  Set<int> get chains => accounts.map(_sweepAccountChain).toSet();

  void _validateTargets(Iterable<String> assets, SweepTargets targets) {
    final requested = assets.map(_sweepAccountChain).toSet();
    if (accounts.isEmpty) {
      throw const FundsException('sweep_sources_required');
    }
    if (!chains.containsAll(requested)) {
      throw const FundsException('no_sweep_wallets');
    }
    if (!targets.keys.toSet().containsAll(
      walletChains.intersection(requested),
    )) {
      throw const FundsException('sweep_target_required');
    }
  }
}

int _sweepAccountChain(String key) => int.parse(key.split(':').first);

SweepPlatform _sweepOwner(FundSource source) =>
    (project: source.project, code: source.platform);

extension _StandaloneSweepAccount on FundAccount {
  FundSource? get _standalonePlatformSource {
    final source = collectionSource;
    return !needsRelease &&
            binding.purpose == FundPurpose.userDeposit &&
            source?.state == 'allocated' &&
            source?.purpose == FundPurpose.userDeposit
        ? source
        : null;
  }

  String get _standalonePlatformError {
    if (conflict) return 'binding_conflict';
    if (binding.frozen) return 'frozen';
    if (binding.purpose == FundPurpose.fee ||
        binding.purpose == FundPurpose.resource) {
      return 'sweep_fee_wallet';
    }
    if (needsRelease) return 'release_required';
    if (!signable) return 'cannot_sign';
    return 'omni_source_required';
  }
}

SweepPolicy _platformPolicy(
  FundAccount account,
  TokenDefinition? token,
  Iterable<SweepPolicy> policies,
) {
  final policy = matchSweepPolicy(account, token, policies);
  if (policy == null) throw const FundsException('no_policy');
  policy.validate();
  return policy;
}
