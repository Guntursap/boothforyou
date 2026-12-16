import 'update_controller.dart';
import 'update_models.dart';
import 'update_service.dart';

/// Nilai `--dart-define=UPDATE_DEBUG=<spec>`; kosong = alur update normal.
///
/// Spec: `found`, `downloading`, `ready`, `installing`, `installed`,
/// `checking`, `upToDate`, `idle`, atau `failed:<error>` (default `network`,
/// mis. `failed:permissionDenied`, `failed:checksum`).
const debugUpdatePhase = String.fromEnvironment('UPDATE_DEBUG');

/// Controller palsu untuk debug UI update di device tanpa GitHub/network.
/// Transisi dipalsukan: download 2 detik (0% -> 50% -> ready), install 1 detik
/// (installing -> installed), cek 0,6 detik (checking -> found).
class DebugUpdateController extends UpdateController {
  DebugUpdateController(this.spec);

  final String spec;

  static final _release = AppRelease(
    tag: 'v0.0.2+2',
    versionName: '0.0.2',
    buildNumber: 2,
    notes: 'Catatan rilis contoh (UPDATE_DEBUG).',
    apkUrl: Uri.parse(
      'https://github.com/owner/repo/releases/download/v0.0.2/app.apk',
    ),
    apkSize: 1000000,
    sha256: List.filled(64, '0').join(),
  );

  @override
  UpdateState build() => _initial();

  UpdateState _initial() {
    final parts = spec.split(':');
    final phase = parts.first.trim().toLowerCase();
    switch (phase) {
      case 'found':
        return _base(UpdatePhase.found);
      case 'downloading':
        return _base(
          UpdatePhase.downloading,
          received: 420000,
          total: _release.apkSize,
        );
      case 'ready':
        return _base(
          UpdatePhase.ready,
          received: _release.apkSize,
          total: _release.apkSize,
        );
      case 'installing':
        return _base(UpdatePhase.installing);
      case 'installed':
        return _base(UpdatePhase.installed,
            status: InstallStatus.installed);
      case 'failed':
        final name = parts.length > 1 ? parts[1] : 'network';
        return _base(UpdatePhase.failed, error: _parseError(name));
      case 'checking':
        return _plain(UpdatePhase.checking);
      case 'upToDate':
        return _plain(UpdatePhase.upToDate);
      default:
        return const UpdateState.initial();
    }
  }

  UpdateError _parseError(String name) => UpdateError.values.firstWhere(
        (e) => e.name.toLowerCase() == name.toLowerCase(),
        orElse: () => UpdateError.network,
      );

  UpdateState _base(
    UpdatePhase phase, {
    int received = 0,
    int total = 0,
    UpdateError? error,
    InstallStatus? status,
  }) =>
      UpdateState(
        phase: phase,
        release: _release,
        currentVersion: '0.0.1',
        received: received,
        total: total,
        error: error,
        installStatus: status,
      );

  UpdateState _plain(UpdatePhase phase) =>
      UpdateState(phase: phase, currentVersion: '0.0.1');

  Future<void> _later(Duration d, UpdateState next) async {
    await Future<void>.delayed(d);
    if (ref.mounted) state = next;
  }

  /// Tanpa network: Home langsung membuka sheet untuk spec yang punya fase
  /// tawaran (found/downloading/ready/installing/installed/failed).
  @override
  Future<AppRelease?> checkOnStart() async {
    if (state.phase == UpdatePhase.idle ||
        state.phase == UpdatePhase.checking ||
        state.phase == UpdatePhase.upToDate) {
      return null;
    }
    return state.release;
  }

  @override
  Future<void> check() async {
    state = _plain(UpdatePhase.checking);
    await _later(
      const Duration(milliseconds: 600),
      _base(UpdatePhase.found),
    );
  }

  @override
  Future<void> download() async {
    state = _base(UpdatePhase.downloading, total: _release.apkSize);
    for (final frac in const [0.22, 0.54, 0.84]) {
      await _later(
        const Duration(milliseconds: 500),
        _base(
          UpdatePhase.downloading,
          received: (_release.apkSize * frac).round(),
          total: _release.apkSize,
        ),
      );
    }
    await _later(
      const Duration(milliseconds: 500),
      _base(
        UpdatePhase.ready,
        received: _release.apkSize,
        total: _release.apkSize,
      ),
    );
  }

  @override
  Future<void> install() async {
    state = _base(UpdatePhase.installing);
    await _later(
      const Duration(seconds: 1),
      _base(UpdatePhase.installed, status: InstallStatus.installed),
    );
  }

  @override
  Future<void> retry() async {
    if (state.phase != UpdatePhase.failed) return;
    await check();
  }

  @override
  Future<void> skip() async {
    state = const UpdateState.initial();
  }
}
