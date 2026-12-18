import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:app_links/app_links.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/lang.dart';
import '../data/trip_repository.dart';
import '../models/models.dart';
import '../services/media_files.dart';
import 'last_login.dart';
import 'local_sync.dart';
import '../state/sample_data.dart';
import 'remote.dart';
import 'supabase_remote.dart';
import 'storage_cleanup.dart';
import 'sync_engine.dart';

/// 서버 주소와 키. 코드에 넣지 않고 `--dart-define`(config/keys.json)으로 받는다.
/// 비어 있으면 로그인·공유 메뉴가 '준비 중'으로 보이고 앱은 기기 안에서만 동작한다.
class Backend {
  static const _url = String.fromEnvironment('SUPABASE_URL');

  /// 프로젝트 주소(`https://<ref>.supabase.co`). 대시보드에서 REST 주소(…/rest/v1/)를 복사해 넣어도 받아 준다.
  static String get url => normalizeUrl(_url);
  static String normalizeUrl(String u) => u.trim().replaceFirst(RegExp(r'/+(rest|auth)/v1/*$'), '').replaceFirst(RegExp(r'/+$'), '');
  static const _anon = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const _publishable = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static String get key => _publishable.isNotEmpty ? _publishable : _anon;
  static bool get configured => url.isNotEmpty && key.isNotEmpty;

  /// 로그인 뒤 앱으로 돌아오는 주소(AndroidManifest·Info.plist의 stamply 스킴, Supabase Redirect URLs에도 등록)
  static const redirect = 'stamply://login-callback';
}

/// 서버(Supabase → Authentication → Providers)에서 아직 켜지 않은 소셜 로그인
class ProviderNotReady implements Exception {
  const ProviderNotReady(this.provider);
  final String provider;
  @override
  String toString() => 'Unsupported provider: $provider is not enabled';
}

enum SyncPhase { off, idle, syncing, error }

/// 처음 로그인했는데 기기와 계정 모두에 기록이 있을 때 고르는 방법
enum LinkChoice {
  /// 계정 데이터를 내려받는다(기기에만 있던 여행은 지운다)
  download,

  /// 기기 데이터를 계정에 합친다(양쪽 여행이 모두 남는다)
  merge,
}

/// 초대·여권 공유 링크(stamply://join/코드, stamply://passport/코드)
class IncomingLink {
  const IncomingLink(this.kind, this.code);
  final String kind, code;

  static IncomingLink? parse(Uri u) {
    if (u.scheme != 'stamply') return null;
    final kind = u.host;
    final code = u.pathSegments.firstOrNull;
    if (code == null || !(kind == 'join' || kind == 'passport')) return null;
    return IncomingLink(kind, normalizeCode(code));
  }
}

/// 공유 코드는 헷갈리는 글자(0·O, 1·I·L)를 뺀 대문자 6자리
String newShareCode([Random? r]) {
  const abc = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  final rand = r ?? Random.secure();
  return List.generate(6, (_) => abc[rand.nextInt(abc.length)]).join();
}

/// 여권 공유 코드: 로그인 없이 볼 수 있어서 초대 코드보다 길게 8자리(예전 6자리 코드도 그대로 열린다)
String newPassportCode([Random? r]) => List.generate(8, (_) {
      const abc = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
      return abc[(r ?? _secure).nextInt(abc.length)];
    }).join();
final _secure = Random.secure();

String normalizeCode(String s) => s.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

/// 계정과 동기화. 로그인은 선택이고, 로그인하지 않으면 아무것도 하지 않는다.
class AccountController extends ChangeNotifier {
  AccountController({required this.repo, this.files, this.profileName, this.onProfileName});

  final TripRepository repo;
  final MediaFiles? files;

  /// 서버 프로필에 올릴 이름(유저 탭의 이름)
  final String Function()? profileName;

  /// 계정에 저장된 이름을 기기에 되살린다(앱을 다시 깔았을 때)
  final void Function(String name)? onProfileName;

  late final LocalSync local = LocalSync(repo.db);

  SupabaseClient? _client;
  SupabaseRemote? _remote;

  SyncPhase phase = SyncPhase.off;
  DateTime? lastSynced;
  String? error;

  /// 처음 로그인했고, 기기와 계정 모두에 기록이 있어 어떻게 합칠지 물어야 한다
  bool needsChoice = false;

  /// 여행 id → 함께 쓰는 사람(나 포함). 두 명 이상이면 공유 폴더다. 맞출 때마다 새로 받는다.
  Map<String, List<Member>> tripMembers = const {};

  /// 친구와 함께 쓰는 여행(멤버가 둘 이상)
  bool isShared(String tripId) => (tripMembers[tripId]?.length ?? 0) > 1;

  /// 들어온 초대·여권 링크. 화면이 처리하면 null로 돌린다.
  final incoming = ValueNotifier<IncomingLink?>(null);

  bool get configured => _client != null;
  User? get user => _client?.auth.currentUser;
  bool get signedIn => user != null;
  SupabaseRemote? get remote => _remote;

  /// 화면에 보일 계정 이름(이메일 또는 소셜 이름)
  String get accountLabel {
    final u = user;
    if (u == null) return '';
    final meta = u.userMetadata ?? const {};
    return (meta['name'] ?? meta['full_name'] ?? meta['nickname'] ?? u.email ?? '') as String;
  }

  StreamSubscription<AuthState>? _auth;
  StreamSubscription<String>? _local;
  StreamSubscription<Uri>? _links;
  RealtimeChannel? _channel;
  AppLifecycleListener? _life;
  Timer? _debounce, _periodic;
  String? _startedFor;

  Future<void> start() async {
    _listenLinks();
    if (!Backend.configured) return;
    await Supabase.initialize(url: Backend.url, publishableKey: Backend.key, authOptions: const FlutterAuthClientOptions(authFlowType: AuthFlowType.pkce));
    _client = Supabase.instance.client;
    _auth = _client!.auth.onAuthStateChange.listen((s) {
      switch (s.event) {
        case AuthChangeEvent.initialSession:
        case AuthChangeEvent.signedIn:
          if (s.session != null) _afterSignIn();
        case AuthChangeEvent.signedOut:
          _stop();
          notifyListeners();
        default:
          break;
      }
    });
    _local = repo.localChanges.listen((_) => _schedule(const Duration(seconds: 3)));
    _life = AppLifecycleListener(onResume: () => _schedule(const Duration(milliseconds: 300)));
  }

  void _listenLinks() {
    try {
      final links = AppLinks();
      links.getInitialLink().then((u) {
        if (u != null) incoming.value = IncomingLink.parse(u) ?? incoming.value;
      }).catchError((Object _) {});
      _links = links.uriLinkStream.listen((u) {
        final l = IncomingLink.parse(u);
        if (l != null) incoming.value = l;
      }, onError: (Object _) {});
    } catch (_) {
      // 테스트 등 플러그인이 없는 환경
    }
  }

  // ── 로그인 ─────────────────────────────────────────

  /// 서버에서 켜 둔 소셜 로그인(`/auth/v1/settings`의 external). 한 번 읽으면 앱을 다시 켤 때까지 기억한다.
  Set<String>? _providers;

  /// 켜진 소셜 로그인 이름(kakao, google, apple, facebook…). 서버에 닿지 못하면 null.
  Future<Set<String>?> enabledProviders() async {
    if (_providers != null || !Backend.configured) return _providers;
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final req = await http.getUrl(Uri.parse('${Backend.url}/auth/v1/settings'));
      req.headers.set('apikey', Backend.key);
      final res = await req.close().timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return null;
      final body = await res.transform(utf8.decoder).join();
      return _providers = parseEnabledProviders(jsonDecode(body));
    } catch (_) {
      return null;
    } finally {
      http.close(force: true);
    }
  }

  /// settings 응답의 `external: {"kakao": true, "google": false, …}`에서 켜진 것만
  static Set<String> parseEnabledProviders(Object? json) {
    final ext = json is Map ? json['external'] : null;
    if (ext is! Map) return {};
    return {for (final e in ext.entries) if (e.value == true) '${e.key}'};
  }

  /// 서버에서 켜지 않은 공급자면 브라우저에 오류 화면을 띄우는 대신 [ProviderNotReady]를 던진다.
  Future<void> signInWith(OAuthProvider provider) async {
    final on = await enabledProviders();
    if (on != null && !on.contains(provider.name)) throw ProviderNotReady(provider.name);
    await _client!.auth.signInWithOAuth(provider, redirectTo: Backend.redirect, authScreenLaunchMode: LaunchMode.externalApplication);
  }

  Future<void> sendEmailCode(String email) => _client!.auth.signInWithOtp(email: email.trim(), shouldCreateUser: true);

  /// 이메일·비밀번호로 계정을 만든다. 메일 인증이 켜진 서버면 세션이 없어 false를 돌려준다(메일함 확인 필요).
  Future<bool> signUpWithPassword(String email, String password, {String name = ''}) async {
    final r = await _client!.auth.signUp(
      email: email.trim(),
      password: password,
      emailRedirectTo: Backend.redirect,
      data: name.trim().isEmpty ? null : {'name': name.trim()},
    );
    return r.session != null;
  }

  Future<void> signInWithPassword(String email, String password) => _client!.auth.signInWithPassword(email: email.trim(), password: password);

  Future<void> verifyEmailCode(String email, String code) => _client!.auth.verifyOTP(email: email.trim(), token: code.trim(), type: OtpType.email);

  Future<void> _afterSignIn() async {
    final u = user;
    if (u == null || _startedFor == u.id) return;
    _startedFor = u.id;
    final method = loginMethodFromProvider(u.appMetadata['provider'] as String?);
    if (method != null) unawaited(LastLogin.save(method, email: u.email));
    _remote = SupabaseRemote(_client!);
    phase = SyncPhase.idle;
    notifyListeners();
    try {
      final name = profileName?.call() ?? '';
      if (name.isEmpty) {
        // 앱을 다시 깔아 이름이 비었으면 계정에 올려 둔 이름을 되살린다(없으면 계정 이름을 올린다)
        final saved = await _remote!.profileName().catchError((Object _) => null);
        if (saved != null && saved.isNotEmpty && saved != u.email) {
          onProfileName?.call(saved);
        } else {
          unawaited(_remote!.saveProfile(accountLabel).catchError((Object _) {}));
        }
      } else {
        unawaited(_remote!.saveProfile(name).catchError((Object _) {}));
      }
      final linked = await local.meta('linked_user');
      if (linked != u.id) {
        final cloudTrips = {for (final m in await _remote!.memberships()) m.tripId};
        final cloud = cloudTrips.isNotEmpty;
        // 계정에 기록이 있으면(앱을 다시 깐 경우 등) 새로 들어간 예시 여행은 치우고 계정 여행을 받는다
        if (cloud) {
          final drop = await local.disposableSamples(const {sampleTripId, sampleJejuId}, cloudTrips);
          if (drop.isNotEmpty) {
            await local.dropTrips(drop);
            repo.notifyRemote(drop);
          }
        }
        final device = await local.hasUnlinked();
        if (cloud && device) {
          needsChoice = true;
          notifyListeners();
          return;
        }
        await choose(LinkChoice.merge);
        return;
      }
      _startAuto();
      await syncNow();
    } catch (e) {
      phase = SyncPhase.error;
      error = _message(e);
      notifyListeners();
    }
  }

  /// 처음 로그인 때 고른 방법대로 합치고, 자동 동기화를 시작한다
  Future<void> choose(LinkChoice c) async {
    needsChoice = false;
    if (c == LinkChoice.download) {
      final gone = await local.deleteUnlinked();
      repo.notifyRemote(gone);
    } else {
      await local.enqueueUnlinked();
    }
    await local.setMeta('linked_user', user!.id);
    _startAuto();
    await syncNow();
  }

  void _startAuto() {
    _periodic?.cancel();
    _periodic = Timer.periodic(const Duration(minutes: 2), (_) => _schedule(Duration.zero));
    _channel?.unsubscribe();
    final ch = _client!.channel('stamply-sync');
    for (final t in const ['trips', 'trip_members', 'trip_items', 'postcards', 'tab_themes']) {
      ch.onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: t, callback: (_) => _schedule(const Duration(seconds: 1)));
    }
    _channel = ch..subscribe();
  }

  void _schedule(Duration d) {
    if (!signedIn || needsChoice || _remote == null) return;
    _debounce?.cancel();
    _debounce = Timer(d, () => syncNow());
  }

  bool _running = false, _again = false;

  /// 지금 맞춘다. 이미 맞추는 중이면 끝난 뒤 한 번 더 맞춘다.
  Future<void> syncNow() async {
    final r = _remote;
    if (r == null || needsChoice) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    phase = SyncPhase.syncing;
    notifyListeners();
    try {
      do {
        _again = false;
        final report = await SyncEngine(local: local, remote: r, files: files, newId: newId).run();
        repo.notifyRemote(report.changedTrips);
      } while (_again);
      try {
        tripMembers = await r.allMembers();
      } catch (_) {
        // 멤버 표시는 다음에 다시 받는다
      }
      try {
        // 지운 사진·여행의 파일을 서버 저장소에서도 지운다(6시간에 한 번)
        await StorageCleaner(local: local, remote: r, storage: r).runIfDue();
      } catch (_) {
        // 다음에 다시 한다
      }
      phase = SyncPhase.idle;
      error = null;
      lastSynced = DateTime.now();
    } catch (e) {
      phase = SyncPhase.error;
      error = _message(e);
    } finally {
      _running = false;
      notifyListeners();
    }
  }

  static String _message(Object e) {
    final s = e.toString();
    if (s.contains('SocketException') || s.contains('ClientException') || s.contains('Failed host lookup')) return tr('인터넷에 연결되지 않았어요', 'You’re offline');
    if (e is PostgrestException) return e.message;
    if (e is AuthException) return e.message;
    return s.length > 120 ? '${s.substring(0, 120)}…' : s;
  }

  // ── 로그아웃·탈퇴 ─────────────────────────────────────

  /// [keepLocal]이면 계정 여행을 이 기기에 남겨 둔다(다시 로그인하면 이어서 맞춘다).
  Future<void> signOut({required bool keepLocal}) async {
    if (!keepLocal) {
      final gone = await local.deleteLinked();
      repo.notifyRemote(gone);
    }
    await local.resetMeta();
    await _client?.auth.signOut();
    _stop();
    notifyListeners();
  }

  Future<void> deleteAccount({required bool keepLocal}) async {
    await _remote!.deleteAccount();
    // 서버 여행이 없어졌으므로 남길 기록은 '기기에만 있는 여행'으로 돌린다
    if (keepLocal) {
      await local.db.customStatement('UPDATE trips SET owner_id = NULL');
      await local.db.enqueueAllLocal();
    } else {
      repo.notifyRemote(await local.deleteLinked());
    }
    await local.resetMeta();
    await _client?.auth.signOut();
    _stop();
    notifyListeners();
  }

  /// 유저 탭에서 이름을 바꾸면 서버 프로필에도 올린다(함께 쓰는 친구에게 보이는 이름)
  Timer? _profileTimer;
  void profileChanged() {
    final r = _remote;
    if (r == null) return;
    _profileTimer?.cancel();
    _profileTimer = Timer(const Duration(seconds: 2), () {
      final name = profileName?.call() ?? '';
      if (name.isNotEmpty) r.saveProfile(name).catchError((Object _) {});
    });
  }

  /// 함께 쓰던 여행에서 나간다(이 기기에서도 지운다). 만든 사람이면 여행이 모두에게서 지워진다.
  Future<void> leaveTrip(String tripId) async {
    await repo.deleteTrip(tripId);
    await syncNow();
  }

  void _stop() {
    _profileTimer?.cancel();
    tripMembers = const {};
    _debounce?.cancel();
    _periodic?.cancel();
    _channel?.unsubscribe();
    _channel = null;
    _remote = null;
    _startedFor = null;
    needsChoice = false;
    phase = SyncPhase.off;
  }

  // ── 함께 쓰기 ─────────────────────────────────────────

  /// 여행 초대 코드를 만든다. 아직 계정에 안 올린 여행이면 먼저 올린다.
  Future<String> inviteCode(String tripId) async {
    await _ensureUploaded(tripId);
    return _remote!.createInvite(tripId, newShareCode());
  }

  Future<void> _ensureUploaded(String tripId) async {
    final row = await local.tripRow(tripId);
    if (row?['owner_id'] == null) {
      await local.enqueueTrip(tripId);
      await syncNow();
      if ((await local.tripRow(tripId))?['owner_id'] == null) throw StateError(error ?? tr('여행을 계정에 올리지 못했어요', 'Couldn’t upload the trip to your account'));
    }
  }

  /// 초대 코드로 여행에 들어가고, 그 여행을 받아 온다. 여행 id를 돌려준다.
  Future<String> join(String code) async {
    final id = await _remote!.joinTrip(normalizeCode(code));
    await syncNow();
    return id;
  }

  Future<List<Member>> members(String tripId) async {
    if ((await local.tripRow(tripId))?['owner_id'] == null) return const [];
    return _remote!.members(tripId);
  }

  Future<void> removeMember(String tripId, String userId) async {
    await _remote!.removeMember(tripId, userId);
    tripMembers = await _remote!.allMembers();
    notifyListeners();
  }

  // ── 여권 공유 ─────────────────────────────────────────

  Future<String?> passportCode() => _remote!.passportCode();

  Future<String> sharePassport(Map<String, dynamic> snapshot) => _remote!.publishPassport(snapshot, newPassportCode);

  Future<void> stopPassportShare() => _remote!.unpublishPassport();

  /// 친구 여권은 로그인하지 않아도 볼 수 있다(서버가 설정된 경우)
  Future<Map<String, dynamic>?> friendPassport(String code) async {
    final c = _client;
    if (c == null) return null;
    return SupabaseRemote(c).sharedPassport(normalizeCode(code));
  }

  @override
  void dispose() {
    _auth?.cancel();
    _local?.cancel();
    _links?.cancel();
    _life?.dispose();
    _stop();
    incoming.dispose();
    super.dispose();
  }
}

class AccountScope extends InheritedNotifier<AccountController> {
  const AccountScope({super.key, required AccountController account, required super.child}) : super(notifier: account);
  static AccountController of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AccountScope>()!.notifier!;
  static AccountController read(BuildContext context) => context.getInheritedWidgetOfExactType<AccountScope>()!.notifier!;
  static AccountController? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AccountScope>()?.notifier;
}
