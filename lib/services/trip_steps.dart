import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:health/health.dart';

import '../models/models.dart';

/// 걸음 수를 읽은 결과
enum StepsState {
  /// 읽었다(0이면 기록이 없거나, iOS에서 읽기를 거부한 경우: 앱은 둘을 구별할 수 없다)
  ok,

  /// Android 13 이하에 헬스 커넥트 앱이 없거나 업데이트가 필요하다
  needsApp,

  /// 이 기기에서는 건강 데이터를 쓸 수 없다(헬스 커넥트 미지원, 지원하지 않는 플랫폼)
  unsupported,

  /// 권한을 거부했다(Android)
  denied,
}

class TripSteps {
  const TripSteps(this.state, [this.steps = 0, this.partial = false]);
  final StepsState state;
  final int steps;

  /// 30일보다 오래된 기간이 있는데 기록 읽기 권한이 없어 일부만 읽었다(Android)
  final bool partial;
}

/// 여행 기간: 여행 시작일 0시부터 마지막 날 다음 날 0시까지(지금을 넘지 않게).
/// 기간이 없으면 일정이 있는 첫날·마지막 날. 둘 다 없으면 null.
({DateTime start, DateTime end})? tripStepsRange(Trip trip, Iterable<TripItem> items, DateTime now) {
  final days = items.map((e) => e.day).where((d) => d.isNotEmpty).toList()..sort();
  final s = DateTime.tryParse(trip.startDay ?? '') ?? (days.isEmpty ? null : DateTime.tryParse(days.first));
  final e = DateTime.tryParse(trip.endDay ?? '') ?? (days.isEmpty ? null : DateTime.tryParse(days.last));
  if (s == null || e == null || e.isBefore(s)) return null;
  final start = DateTime(s.year, s.month, s.day);
  var end = DateTime(e.year, e.month, e.day + 1);
  if (end.isAfter(now)) end = now;
  if (!end.isAfter(start)) return null;
  return (start: start, end: end);
}

/// Apple 건강 / 헬스 커넥트에서 여행 기간의 걸음 수를 읽는다. 처음이면 권한을 묻는다.
/// 이 기기에 기록된 걸음만 있다(다른 폰·워치에서만 기록했다면 비어 있을 수 있다).
Future<TripSteps> readTripSteps(DateTime start, DateTime end) async {
  if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return const TripSteps(StepsState.unsupported);
  final health = Health();
  try {
    await health.configure();
    if (Platform.isAndroid) {
      final st = await health.getHealthConnectSdkStatus();
      if (st == HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired) return const TripSteps(StepsState.needsApp);
      if (st != HealthConnectSdkStatus.sdkAvailable) return const TripSteps(StepsState.unsupported);
    }
    const types = [HealthDataType.STEPS];
    const access = [HealthDataAccess.READ];
    final has = await health.hasPermissions(types, permissions: access) ?? false;
    if (!has) {
      final ok = await health.requestAuthorization(types, permissions: access);
      // iOS는 거부해도 true를 돌려줄 수 있다(읽기 권한은 앱이 알 수 없다)
      if (!ok && Platform.isAndroid) return const TripSteps(StepsState.denied);
    }
    var partial = false;
    if (Platform.isAndroid && start.isBefore(DateTime.now().subtract(const Duration(days: 29)))) {
      if (await health.isHealthDataHistoryAvailable() && !await health.isHealthDataHistoryAuthorized()) {
        partial = !await health.requestHealthDataHistoryAuthorization();
      }
    }
    final steps = await health.getTotalStepsInInterval(start, end);
    return TripSteps(StepsState.ok, steps, partial);
  } catch (e) {
    debugPrint('걸음 수 읽기 실패: $e');
    return const TripSteps(StepsState.unsupported);
  }
}

/// 헬스 커넥트 설치·업데이트 화면(Play 스토어)을 연다. Android 13 이하에서만 의미가 있다.
Future<void> installHealthConnect() => Health().installHealthConnect();
