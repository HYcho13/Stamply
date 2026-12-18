// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $TripsTable extends Trips with TableInfo<$TripsTable, TripRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TripsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _startDayMeta =
      const VerificationMeta('startDay');
  @override
  late final GeneratedColumn<String> startDay = GeneratedColumn<String>(
      'start_day', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _endDayMeta = const VerificationMeta('endDay');
  @override
  late final GeneratedColumn<String> endDay = GeneratedColumn<String>(
      'end_day', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _sortOrderMeta =
      const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
      'sort_order', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _countryMeta =
      const VerificationMeta('country');
  @override
  late final GeneratedColumn<String> country = GeneratedColumn<String>(
      'country', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _stampPathMeta =
      const VerificationMeta('stampPath');
  @override
  late final GeneratedColumn<String> stampPath = GeneratedColumn<String>(
      'stamp_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _decoMeta = const VerificationMeta('deco');
  @override
  late final GeneratedColumn<String> deco = GeneratedColumn<String>(
      'deco', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _ownerIdMeta =
      const VerificationMeta('ownerId');
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
      'owner_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _cityMeta = const VerificationMeta('city');
  @override
  late final GeneratedColumn<String> city = GeneratedColumn<String>(
      'city', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _destinationsMeta =
      const VerificationMeta('destinations');
  @override
  late final GeneratedColumn<String> destinations = GeneratedColumn<String>(
      'destinations', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        title,
        startDay,
        endDay,
        sortOrder,
        country,
        stampPath,
        deco,
        ownerId,
        city,
        destinations,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trips';
  @override
  VerificationContext validateIntegrity(Insertable<TripRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('start_day')) {
      context.handle(_startDayMeta,
          startDay.isAcceptableOrUnknown(data['start_day']!, _startDayMeta));
    }
    if (data.containsKey('end_day')) {
      context.handle(_endDayMeta,
          endDay.isAcceptableOrUnknown(data['end_day']!, _endDayMeta));
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta,
          sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    }
    if (data.containsKey('country')) {
      context.handle(_countryMeta,
          country.isAcceptableOrUnknown(data['country']!, _countryMeta));
    }
    if (data.containsKey('stamp_path')) {
      context.handle(_stampPathMeta,
          stampPath.isAcceptableOrUnknown(data['stamp_path']!, _stampPathMeta));
    }
    if (data.containsKey('deco')) {
      context.handle(
          _decoMeta, deco.isAcceptableOrUnknown(data['deco']!, _decoMeta));
    }
    if (data.containsKey('owner_id')) {
      context.handle(_ownerIdMeta,
          ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta));
    }
    if (data.containsKey('city')) {
      context.handle(
          _cityMeta, city.isAcceptableOrUnknown(data['city']!, _cityMeta));
    }
    if (data.containsKey('destinations')) {
      context.handle(
          _destinationsMeta,
          destinations.isAcceptableOrUnknown(
              data['destinations']!, _destinationsMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TripRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TripRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      startDay: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}start_day']),
      endDay: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}end_day']),
      sortOrder: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
      country: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}country']),
      stampPath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stamp_path']),
      deco: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}deco']),
      ownerId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}owner_id']),
      city: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}city']),
      destinations: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}destinations']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $TripsTable createAlias(String alias) {
    return $TripsTable(attachedDatabase, alias);
  }
}

class TripRow extends DataClass implements Insertable<TripRow> {
  final String id;
  final String title;
  final String? startDay;
  final String? endDay;
  final int sortOrder;
  final String? country;
  final String? stampPath;
  final String? deco;
  final String? ownerId;
  final String? city;
  final String? destinations;
  final DateTime createdAt;
  final DateTime updatedAt;
  const TripRow(
      {required this.id,
      required this.title,
      this.startDay,
      this.endDay,
      required this.sortOrder,
      this.country,
      this.stampPath,
      this.deco,
      this.ownerId,
      this.city,
      this.destinations,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || startDay != null) {
      map['start_day'] = Variable<String>(startDay);
    }
    if (!nullToAbsent || endDay != null) {
      map['end_day'] = Variable<String>(endDay);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || country != null) {
      map['country'] = Variable<String>(country);
    }
    if (!nullToAbsent || stampPath != null) {
      map['stamp_path'] = Variable<String>(stampPath);
    }
    if (!nullToAbsent || deco != null) {
      map['deco'] = Variable<String>(deco);
    }
    if (!nullToAbsent || ownerId != null) {
      map['owner_id'] = Variable<String>(ownerId);
    }
    if (!nullToAbsent || city != null) {
      map['city'] = Variable<String>(city);
    }
    if (!nullToAbsent || destinations != null) {
      map['destinations'] = Variable<String>(destinations);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  TripsCompanion toCompanion(bool nullToAbsent) {
    return TripsCompanion(
      id: Value(id),
      title: Value(title),
      startDay: startDay == null && nullToAbsent
          ? const Value.absent()
          : Value(startDay),
      endDay:
          endDay == null && nullToAbsent ? const Value.absent() : Value(endDay),
      sortOrder: Value(sortOrder),
      country: country == null && nullToAbsent
          ? const Value.absent()
          : Value(country),
      stampPath: stampPath == null && nullToAbsent
          ? const Value.absent()
          : Value(stampPath),
      deco: deco == null && nullToAbsent ? const Value.absent() : Value(deco),
      ownerId: ownerId == null && nullToAbsent
          ? const Value.absent()
          : Value(ownerId),
      city: city == null && nullToAbsent ? const Value.absent() : Value(city),
      destinations: destinations == null && nullToAbsent
          ? const Value.absent()
          : Value(destinations),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory TripRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TripRow(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      startDay: serializer.fromJson<String?>(json['startDay']),
      endDay: serializer.fromJson<String?>(json['endDay']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      country: serializer.fromJson<String?>(json['country']),
      stampPath: serializer.fromJson<String?>(json['stampPath']),
      deco: serializer.fromJson<String?>(json['deco']),
      ownerId: serializer.fromJson<String?>(json['ownerId']),
      city: serializer.fromJson<String?>(json['city']),
      destinations: serializer.fromJson<String?>(json['destinations']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'startDay': serializer.toJson<String?>(startDay),
      'endDay': serializer.toJson<String?>(endDay),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'country': serializer.toJson<String?>(country),
      'stampPath': serializer.toJson<String?>(stampPath),
      'deco': serializer.toJson<String?>(deco),
      'ownerId': serializer.toJson<String?>(ownerId),
      'city': serializer.toJson<String?>(city),
      'destinations': serializer.toJson<String?>(destinations),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  TripRow copyWith(
          {String? id,
          String? title,
          Value<String?> startDay = const Value.absent(),
          Value<String?> endDay = const Value.absent(),
          int? sortOrder,
          Value<String?> country = const Value.absent(),
          Value<String?> stampPath = const Value.absent(),
          Value<String?> deco = const Value.absent(),
          Value<String?> ownerId = const Value.absent(),
          Value<String?> city = const Value.absent(),
          Value<String?> destinations = const Value.absent(),
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      TripRow(
        id: id ?? this.id,
        title: title ?? this.title,
        startDay: startDay.present ? startDay.value : this.startDay,
        endDay: endDay.present ? endDay.value : this.endDay,
        sortOrder: sortOrder ?? this.sortOrder,
        country: country.present ? country.value : this.country,
        stampPath: stampPath.present ? stampPath.value : this.stampPath,
        deco: deco.present ? deco.value : this.deco,
        ownerId: ownerId.present ? ownerId.value : this.ownerId,
        city: city.present ? city.value : this.city,
        destinations:
            destinations.present ? destinations.value : this.destinations,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  TripRow copyWithCompanion(TripsCompanion data) {
    return TripRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      startDay: data.startDay.present ? data.startDay.value : this.startDay,
      endDay: data.endDay.present ? data.endDay.value : this.endDay,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      country: data.country.present ? data.country.value : this.country,
      stampPath: data.stampPath.present ? data.stampPath.value : this.stampPath,
      deco: data.deco.present ? data.deco.value : this.deco,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      city: data.city.present ? data.city.value : this.city,
      destinations: data.destinations.present
          ? data.destinations.value
          : this.destinations,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TripRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('startDay: $startDay, ')
          ..write('endDay: $endDay, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('country: $country, ')
          ..write('stampPath: $stampPath, ')
          ..write('deco: $deco, ')
          ..write('ownerId: $ownerId, ')
          ..write('city: $city, ')
          ..write('destinations: $destinations, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      title,
      startDay,
      endDay,
      sortOrder,
      country,
      stampPath,
      deco,
      ownerId,
      city,
      destinations,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TripRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.startDay == this.startDay &&
          other.endDay == this.endDay &&
          other.sortOrder == this.sortOrder &&
          other.country == this.country &&
          other.stampPath == this.stampPath &&
          other.deco == this.deco &&
          other.ownerId == this.ownerId &&
          other.city == this.city &&
          other.destinations == this.destinations &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class TripsCompanion extends UpdateCompanion<TripRow> {
  final Value<String> id;
  final Value<String> title;
  final Value<String?> startDay;
  final Value<String?> endDay;
  final Value<int> sortOrder;
  final Value<String?> country;
  final Value<String?> stampPath;
  final Value<String?> deco;
  final Value<String?> ownerId;
  final Value<String?> city;
  final Value<String?> destinations;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const TripsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.startDay = const Value.absent(),
    this.endDay = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.country = const Value.absent(),
    this.stampPath = const Value.absent(),
    this.deco = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.city = const Value.absent(),
    this.destinations = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TripsCompanion.insert({
    required String id,
    required String title,
    this.startDay = const Value.absent(),
    this.endDay = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.country = const Value.absent(),
    this.stampPath = const Value.absent(),
    this.deco = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.city = const Value.absent(),
    this.destinations = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        title = Value(title),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<TripRow> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? startDay,
    Expression<String>? endDay,
    Expression<int>? sortOrder,
    Expression<String>? country,
    Expression<String>? stampPath,
    Expression<String>? deco,
    Expression<String>? ownerId,
    Expression<String>? city,
    Expression<String>? destinations,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (startDay != null) 'start_day': startDay,
      if (endDay != null) 'end_day': endDay,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (country != null) 'country': country,
      if (stampPath != null) 'stamp_path': stampPath,
      if (deco != null) 'deco': deco,
      if (ownerId != null) 'owner_id': ownerId,
      if (city != null) 'city': city,
      if (destinations != null) 'destinations': destinations,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TripsCompanion copyWith(
      {Value<String>? id,
      Value<String>? title,
      Value<String?>? startDay,
      Value<String?>? endDay,
      Value<int>? sortOrder,
      Value<String?>? country,
      Value<String?>? stampPath,
      Value<String?>? deco,
      Value<String?>? ownerId,
      Value<String?>? city,
      Value<String?>? destinations,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return TripsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      startDay: startDay ?? this.startDay,
      endDay: endDay ?? this.endDay,
      sortOrder: sortOrder ?? this.sortOrder,
      country: country ?? this.country,
      stampPath: stampPath ?? this.stampPath,
      deco: deco ?? this.deco,
      ownerId: ownerId ?? this.ownerId,
      city: city ?? this.city,
      destinations: destinations ?? this.destinations,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (startDay.present) {
      map['start_day'] = Variable<String>(startDay.value);
    }
    if (endDay.present) {
      map['end_day'] = Variable<String>(endDay.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (country.present) {
      map['country'] = Variable<String>(country.value);
    }
    if (stampPath.present) {
      map['stamp_path'] = Variable<String>(stampPath.value);
    }
    if (deco.present) {
      map['deco'] = Variable<String>(deco.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (city.present) {
      map['city'] = Variable<String>(city.value);
    }
    if (destinations.present) {
      map['destinations'] = Variable<String>(destinations.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TripsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('startDay: $startDay, ')
          ..write('endDay: $endDay, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('country: $country, ')
          ..write('stampPath: $stampPath, ')
          ..write('deco: $deco, ')
          ..write('ownerId: $ownerId, ')
          ..write('city: $city, ')
          ..write('destinations: $destinations, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TripItemsTable extends TripItems
    with TableInfo<$TripItemsTable, TripItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TripItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _tripIdMeta = const VerificationMeta('tripId');
  @override
  late final GeneratedColumn<String> tripId = GeneratedColumn<String>(
      'trip_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES trips (id) ON DELETE CASCADE'));
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
      'day', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<String> time = GeneratedColumn<String>(
      'time', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
      'text', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _placeMeta = const VerificationMeta('place');
  @override
  late final GeneratedColumn<String> place = GeneratedColumn<String>(
      'place', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _placeIdMeta =
      const VerificationMeta('placeId');
  @override
  late final GeneratedColumn<String> placeId = GeneratedColumn<String>(
      'place_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _placeLatMeta =
      const VerificationMeta('placeLat');
  @override
  late final GeneratedColumn<double> placeLat = GeneratedColumn<double>(
      'place_lat', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _placeLngMeta =
      const VerificationMeta('placeLng');
  @override
  late final GeneratedColumn<double> placeLng = GeneratedColumn<double>(
      'place_lng', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _placeCountryMeta =
      const VerificationMeta('placeCountry');
  @override
  late final GeneratedColumn<String> placeCountry = GeneratedColumn<String>(
      'place_country', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _placeAddressMeta =
      const VerificationMeta('placeAddress');
  @override
  late final GeneratedColumn<String> placeAddress = GeneratedColumn<String>(
      'place_address', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _memoMeta = const VerificationMeta('memo');
  @override
  late final GeneratedColumn<String> memo = GeneratedColumn<String>(
      'memo', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _doneMeta = const VerificationMeta('done');
  @override
  late final GeneratedColumn<bool> done = GeneratedColumn<bool>(
      'done', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("done" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _sortOrderMeta =
      const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
      'sort_order', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        tripId,
        day,
        time,
        body,
        place,
        placeId,
        placeLat,
        placeLng,
        placeCountry,
        placeAddress,
        memo,
        done,
        sortOrder,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trip_items';
  @override
  VerificationContext validateIntegrity(Insertable<TripItemRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('trip_id')) {
      context.handle(_tripIdMeta,
          tripId.isAcceptableOrUnknown(data['trip_id']!, _tripIdMeta));
    } else if (isInserting) {
      context.missing(_tripIdMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
          _dayMeta, day.isAcceptableOrUnknown(data['day']!, _dayMeta));
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('time')) {
      context.handle(
          _timeMeta, time.isAcceptableOrUnknown(data['time']!, _timeMeta));
    }
    if (data.containsKey('text')) {
      context.handle(
          _bodyMeta, body.isAcceptableOrUnknown(data['text']!, _bodyMeta));
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('place')) {
      context.handle(
          _placeMeta, place.isAcceptableOrUnknown(data['place']!, _placeMeta));
    }
    if (data.containsKey('place_id')) {
      context.handle(_placeIdMeta,
          placeId.isAcceptableOrUnknown(data['place_id']!, _placeIdMeta));
    }
    if (data.containsKey('place_lat')) {
      context.handle(_placeLatMeta,
          placeLat.isAcceptableOrUnknown(data['place_lat']!, _placeLatMeta));
    }
    if (data.containsKey('place_lng')) {
      context.handle(_placeLngMeta,
          placeLng.isAcceptableOrUnknown(data['place_lng']!, _placeLngMeta));
    }
    if (data.containsKey('place_country')) {
      context.handle(
          _placeCountryMeta,
          placeCountry.isAcceptableOrUnknown(
              data['place_country']!, _placeCountryMeta));
    }
    if (data.containsKey('place_address')) {
      context.handle(
          _placeAddressMeta,
          placeAddress.isAcceptableOrUnknown(
              data['place_address']!, _placeAddressMeta));
    }
    if (data.containsKey('memo')) {
      context.handle(
          _memoMeta, memo.isAcceptableOrUnknown(data['memo']!, _memoMeta));
    }
    if (data.containsKey('done')) {
      context.handle(
          _doneMeta, done.isAcceptableOrUnknown(data['done']!, _doneMeta));
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta,
          sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TripItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TripItemRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      tripId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}trip_id'])!,
      day: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}day'])!,
      time: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}time'])!,
      body: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}text'])!,
      place: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}place'])!,
      placeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}place_id']),
      placeLat: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}place_lat']),
      placeLng: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}place_lng']),
      placeCountry: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}place_country']),
      placeAddress: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}place_address']),
      memo: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}memo'])!,
      done: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}done'])!,
      sortOrder: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $TripItemsTable createAlias(String alias) {
    return $TripItemsTable(attachedDatabase, alias);
  }
}

class TripItemRow extends DataClass implements Insertable<TripItemRow> {
  final String id;
  final String tripId;
  final String day;
  final String time;
  final String body;
  final String place;
  final String? placeId;
  final double? placeLat;
  final double? placeLng;
  final String? placeCountry;
  final String? placeAddress;
  final String memo;
  final bool done;
  final int sortOrder;
  final DateTime updatedAt;
  const TripItemRow(
      {required this.id,
      required this.tripId,
      required this.day,
      required this.time,
      required this.body,
      required this.place,
      this.placeId,
      this.placeLat,
      this.placeLng,
      this.placeCountry,
      this.placeAddress,
      required this.memo,
      required this.done,
      required this.sortOrder,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['trip_id'] = Variable<String>(tripId);
    map['day'] = Variable<String>(day);
    map['time'] = Variable<String>(time);
    map['text'] = Variable<String>(body);
    map['place'] = Variable<String>(place);
    if (!nullToAbsent || placeId != null) {
      map['place_id'] = Variable<String>(placeId);
    }
    if (!nullToAbsent || placeLat != null) {
      map['place_lat'] = Variable<double>(placeLat);
    }
    if (!nullToAbsent || placeLng != null) {
      map['place_lng'] = Variable<double>(placeLng);
    }
    if (!nullToAbsent || placeCountry != null) {
      map['place_country'] = Variable<String>(placeCountry);
    }
    if (!nullToAbsent || placeAddress != null) {
      map['place_address'] = Variable<String>(placeAddress);
    }
    map['memo'] = Variable<String>(memo);
    map['done'] = Variable<bool>(done);
    map['sort_order'] = Variable<int>(sortOrder);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  TripItemsCompanion toCompanion(bool nullToAbsent) {
    return TripItemsCompanion(
      id: Value(id),
      tripId: Value(tripId),
      day: Value(day),
      time: Value(time),
      body: Value(body),
      place: Value(place),
      placeId: placeId == null && nullToAbsent
          ? const Value.absent()
          : Value(placeId),
      placeLat: placeLat == null && nullToAbsent
          ? const Value.absent()
          : Value(placeLat),
      placeLng: placeLng == null && nullToAbsent
          ? const Value.absent()
          : Value(placeLng),
      placeCountry: placeCountry == null && nullToAbsent
          ? const Value.absent()
          : Value(placeCountry),
      placeAddress: placeAddress == null && nullToAbsent
          ? const Value.absent()
          : Value(placeAddress),
      memo: Value(memo),
      done: Value(done),
      sortOrder: Value(sortOrder),
      updatedAt: Value(updatedAt),
    );
  }

  factory TripItemRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TripItemRow(
      id: serializer.fromJson<String>(json['id']),
      tripId: serializer.fromJson<String>(json['tripId']),
      day: serializer.fromJson<String>(json['day']),
      time: serializer.fromJson<String>(json['time']),
      body: serializer.fromJson<String>(json['body']),
      place: serializer.fromJson<String>(json['place']),
      placeId: serializer.fromJson<String?>(json['placeId']),
      placeLat: serializer.fromJson<double?>(json['placeLat']),
      placeLng: serializer.fromJson<double?>(json['placeLng']),
      placeCountry: serializer.fromJson<String?>(json['placeCountry']),
      placeAddress: serializer.fromJson<String?>(json['placeAddress']),
      memo: serializer.fromJson<String>(json['memo']),
      done: serializer.fromJson<bool>(json['done']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'tripId': serializer.toJson<String>(tripId),
      'day': serializer.toJson<String>(day),
      'time': serializer.toJson<String>(time),
      'body': serializer.toJson<String>(body),
      'place': serializer.toJson<String>(place),
      'placeId': serializer.toJson<String?>(placeId),
      'placeLat': serializer.toJson<double?>(placeLat),
      'placeLng': serializer.toJson<double?>(placeLng),
      'placeCountry': serializer.toJson<String?>(placeCountry),
      'placeAddress': serializer.toJson<String?>(placeAddress),
      'memo': serializer.toJson<String>(memo),
      'done': serializer.toJson<bool>(done),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  TripItemRow copyWith(
          {String? id,
          String? tripId,
          String? day,
          String? time,
          String? body,
          String? place,
          Value<String?> placeId = const Value.absent(),
          Value<double?> placeLat = const Value.absent(),
          Value<double?> placeLng = const Value.absent(),
          Value<String?> placeCountry = const Value.absent(),
          Value<String?> placeAddress = const Value.absent(),
          String? memo,
          bool? done,
          int? sortOrder,
          DateTime? updatedAt}) =>
      TripItemRow(
        id: id ?? this.id,
        tripId: tripId ?? this.tripId,
        day: day ?? this.day,
        time: time ?? this.time,
        body: body ?? this.body,
        place: place ?? this.place,
        placeId: placeId.present ? placeId.value : this.placeId,
        placeLat: placeLat.present ? placeLat.value : this.placeLat,
        placeLng: placeLng.present ? placeLng.value : this.placeLng,
        placeCountry:
            placeCountry.present ? placeCountry.value : this.placeCountry,
        placeAddress:
            placeAddress.present ? placeAddress.value : this.placeAddress,
        memo: memo ?? this.memo,
        done: done ?? this.done,
        sortOrder: sortOrder ?? this.sortOrder,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  TripItemRow copyWithCompanion(TripItemsCompanion data) {
    return TripItemRow(
      id: data.id.present ? data.id.value : this.id,
      tripId: data.tripId.present ? data.tripId.value : this.tripId,
      day: data.day.present ? data.day.value : this.day,
      time: data.time.present ? data.time.value : this.time,
      body: data.body.present ? data.body.value : this.body,
      place: data.place.present ? data.place.value : this.place,
      placeId: data.placeId.present ? data.placeId.value : this.placeId,
      placeLat: data.placeLat.present ? data.placeLat.value : this.placeLat,
      placeLng: data.placeLng.present ? data.placeLng.value : this.placeLng,
      placeCountry: data.placeCountry.present
          ? data.placeCountry.value
          : this.placeCountry,
      placeAddress: data.placeAddress.present
          ? data.placeAddress.value
          : this.placeAddress,
      memo: data.memo.present ? data.memo.value : this.memo,
      done: data.done.present ? data.done.value : this.done,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TripItemRow(')
          ..write('id: $id, ')
          ..write('tripId: $tripId, ')
          ..write('day: $day, ')
          ..write('time: $time, ')
          ..write('body: $body, ')
          ..write('place: $place, ')
          ..write('placeId: $placeId, ')
          ..write('placeLat: $placeLat, ')
          ..write('placeLng: $placeLng, ')
          ..write('placeCountry: $placeCountry, ')
          ..write('placeAddress: $placeAddress, ')
          ..write('memo: $memo, ')
          ..write('done: $done, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      tripId,
      day,
      time,
      body,
      place,
      placeId,
      placeLat,
      placeLng,
      placeCountry,
      placeAddress,
      memo,
      done,
      sortOrder,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TripItemRow &&
          other.id == this.id &&
          other.tripId == this.tripId &&
          other.day == this.day &&
          other.time == this.time &&
          other.body == this.body &&
          other.place == this.place &&
          other.placeId == this.placeId &&
          other.placeLat == this.placeLat &&
          other.placeLng == this.placeLng &&
          other.placeCountry == this.placeCountry &&
          other.placeAddress == this.placeAddress &&
          other.memo == this.memo &&
          other.done == this.done &&
          other.sortOrder == this.sortOrder &&
          other.updatedAt == this.updatedAt);
}

class TripItemsCompanion extends UpdateCompanion<TripItemRow> {
  final Value<String> id;
  final Value<String> tripId;
  final Value<String> day;
  final Value<String> time;
  final Value<String> body;
  final Value<String> place;
  final Value<String?> placeId;
  final Value<double?> placeLat;
  final Value<double?> placeLng;
  final Value<String?> placeCountry;
  final Value<String?> placeAddress;
  final Value<String> memo;
  final Value<bool> done;
  final Value<int> sortOrder;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const TripItemsCompanion({
    this.id = const Value.absent(),
    this.tripId = const Value.absent(),
    this.day = const Value.absent(),
    this.time = const Value.absent(),
    this.body = const Value.absent(),
    this.place = const Value.absent(),
    this.placeId = const Value.absent(),
    this.placeLat = const Value.absent(),
    this.placeLng = const Value.absent(),
    this.placeCountry = const Value.absent(),
    this.placeAddress = const Value.absent(),
    this.memo = const Value.absent(),
    this.done = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TripItemsCompanion.insert({
    required String id,
    required String tripId,
    required String day,
    this.time = const Value.absent(),
    required String body,
    this.place = const Value.absent(),
    this.placeId = const Value.absent(),
    this.placeLat = const Value.absent(),
    this.placeLng = const Value.absent(),
    this.placeCountry = const Value.absent(),
    this.placeAddress = const Value.absent(),
    this.memo = const Value.absent(),
    this.done = const Value.absent(),
    this.sortOrder = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        tripId = Value(tripId),
        day = Value(day),
        body = Value(body),
        updatedAt = Value(updatedAt);
  static Insertable<TripItemRow> custom({
    Expression<String>? id,
    Expression<String>? tripId,
    Expression<String>? day,
    Expression<String>? time,
    Expression<String>? body,
    Expression<String>? place,
    Expression<String>? placeId,
    Expression<double>? placeLat,
    Expression<double>? placeLng,
    Expression<String>? placeCountry,
    Expression<String>? placeAddress,
    Expression<String>? memo,
    Expression<bool>? done,
    Expression<int>? sortOrder,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tripId != null) 'trip_id': tripId,
      if (day != null) 'day': day,
      if (time != null) 'time': time,
      if (body != null) 'text': body,
      if (place != null) 'place': place,
      if (placeId != null) 'place_id': placeId,
      if (placeLat != null) 'place_lat': placeLat,
      if (placeLng != null) 'place_lng': placeLng,
      if (placeCountry != null) 'place_country': placeCountry,
      if (placeAddress != null) 'place_address': placeAddress,
      if (memo != null) 'memo': memo,
      if (done != null) 'done': done,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TripItemsCompanion copyWith(
      {Value<String>? id,
      Value<String>? tripId,
      Value<String>? day,
      Value<String>? time,
      Value<String>? body,
      Value<String>? place,
      Value<String?>? placeId,
      Value<double?>? placeLat,
      Value<double?>? placeLng,
      Value<String?>? placeCountry,
      Value<String?>? placeAddress,
      Value<String>? memo,
      Value<bool>? done,
      Value<int>? sortOrder,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return TripItemsCompanion(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      day: day ?? this.day,
      time: time ?? this.time,
      body: body ?? this.body,
      place: place ?? this.place,
      placeId: placeId ?? this.placeId,
      placeLat: placeLat ?? this.placeLat,
      placeLng: placeLng ?? this.placeLng,
      placeCountry: placeCountry ?? this.placeCountry,
      placeAddress: placeAddress ?? this.placeAddress,
      memo: memo ?? this.memo,
      done: done ?? this.done,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (tripId.present) {
      map['trip_id'] = Variable<String>(tripId.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (time.present) {
      map['time'] = Variable<String>(time.value);
    }
    if (body.present) {
      map['text'] = Variable<String>(body.value);
    }
    if (place.present) {
      map['place'] = Variable<String>(place.value);
    }
    if (placeId.present) {
      map['place_id'] = Variable<String>(placeId.value);
    }
    if (placeLat.present) {
      map['place_lat'] = Variable<double>(placeLat.value);
    }
    if (placeLng.present) {
      map['place_lng'] = Variable<double>(placeLng.value);
    }
    if (placeCountry.present) {
      map['place_country'] = Variable<String>(placeCountry.value);
    }
    if (placeAddress.present) {
      map['place_address'] = Variable<String>(placeAddress.value);
    }
    if (memo.present) {
      map['memo'] = Variable<String>(memo.value);
    }
    if (done.present) {
      map['done'] = Variable<bool>(done.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TripItemsCompanion(')
          ..write('id: $id, ')
          ..write('tripId: $tripId, ')
          ..write('day: $day, ')
          ..write('time: $time, ')
          ..write('body: $body, ')
          ..write('place: $place, ')
          ..write('placeId: $placeId, ')
          ..write('placeLat: $placeLat, ')
          ..write('placeLng: $placeLng, ')
          ..write('placeCountry: $placeCountry, ')
          ..write('placeAddress: $placeAddress, ')
          ..write('memo: $memo, ')
          ..write('done: $done, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PostcardsTable extends Postcards
    with TableInfo<$PostcardsTable, PostcardRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PostcardsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
      'item_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES trip_items (id) ON DELETE CASCADE'));
  static const VerificationMeta _memoMeta = const VerificationMeta('memo');
  @override
  late final GeneratedColumn<String> memo = GeneratedColumn<String>(
      'memo', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _layersMeta = const VerificationMeta('layers');
  @override
  late final GeneratedColumn<String> layers = GeneratedColumn<String>(
      'layers', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [itemId, memo, layers, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'postcards';
  @override
  VerificationContext validateIntegrity(Insertable<PostcardRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta,
          itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('memo')) {
      context.handle(
          _memoMeta, memo.isAcceptableOrUnknown(data['memo']!, _memoMeta));
    }
    if (data.containsKey('layers')) {
      context.handle(_layersMeta,
          layers.isAcceptableOrUnknown(data['layers']!, _layersMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId};
  @override
  PostcardRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PostcardRow(
      itemId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}item_id'])!,
      memo: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}memo'])!,
      layers: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}layers']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $PostcardsTable createAlias(String alias) {
    return $PostcardsTable(attachedDatabase, alias);
  }
}

class PostcardRow extends DataClass implements Insertable<PostcardRow> {
  final String itemId;
  final String memo;

  /// 앞면 레이어 JSON(PostcardLayer 목록). null이면 편집기에서 열어 본 적 없는 엽서. (스키마 2)
  final String? layers;
  final DateTime updatedAt;
  const PostcardRow(
      {required this.itemId,
      required this.memo,
      this.layers,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    map['memo'] = Variable<String>(memo);
    if (!nullToAbsent || layers != null) {
      map['layers'] = Variable<String>(layers);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PostcardsCompanion toCompanion(bool nullToAbsent) {
    return PostcardsCompanion(
      itemId: Value(itemId),
      memo: Value(memo),
      layers:
          layers == null && nullToAbsent ? const Value.absent() : Value(layers),
      updatedAt: Value(updatedAt),
    );
  }

  factory PostcardRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PostcardRow(
      itemId: serializer.fromJson<String>(json['itemId']),
      memo: serializer.fromJson<String>(json['memo']),
      layers: serializer.fromJson<String?>(json['layers']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'itemId': serializer.toJson<String>(itemId),
      'memo': serializer.toJson<String>(memo),
      'layers': serializer.toJson<String?>(layers),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PostcardRow copyWith(
          {String? itemId,
          String? memo,
          Value<String?> layers = const Value.absent(),
          DateTime? updatedAt}) =>
      PostcardRow(
        itemId: itemId ?? this.itemId,
        memo: memo ?? this.memo,
        layers: layers.present ? layers.value : this.layers,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  PostcardRow copyWithCompanion(PostcardsCompanion data) {
    return PostcardRow(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      memo: data.memo.present ? data.memo.value : this.memo,
      layers: data.layers.present ? data.layers.value : this.layers,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PostcardRow(')
          ..write('itemId: $itemId, ')
          ..write('memo: $memo, ')
          ..write('layers: $layers, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(itemId, memo, layers, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PostcardRow &&
          other.itemId == this.itemId &&
          other.memo == this.memo &&
          other.layers == this.layers &&
          other.updatedAt == this.updatedAt);
}

class PostcardsCompanion extends UpdateCompanion<PostcardRow> {
  final Value<String> itemId;
  final Value<String> memo;
  final Value<String?> layers;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PostcardsCompanion({
    this.itemId = const Value.absent(),
    this.memo = const Value.absent(),
    this.layers = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PostcardsCompanion.insert({
    required String itemId,
    this.memo = const Value.absent(),
    this.layers = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : itemId = Value(itemId),
        updatedAt = Value(updatedAt);
  static Insertable<PostcardRow> custom({
    Expression<String>? itemId,
    Expression<String>? memo,
    Expression<String>? layers,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (memo != null) 'memo': memo,
      if (layers != null) 'layers': layers,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PostcardsCompanion copyWith(
      {Value<String>? itemId,
      Value<String>? memo,
      Value<String?>? layers,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return PostcardsCompanion(
      itemId: itemId ?? this.itemId,
      memo: memo ?? this.memo,
      layers: layers ?? this.layers,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (memo.present) {
      map['memo'] = Variable<String>(memo.value);
    }
    if (layers.present) {
      map['layers'] = Variable<String>(layers.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PostcardsCompanion(')
          ..write('itemId: $itemId, ')
          ..write('memo: $memo, ')
          ..write('layers: $layers, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MediaItemsTable extends MediaItems
    with TableInfo<$MediaItemsTable, MediaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
      'item_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES postcards (item_id) ON DELETE CASCADE'));
  static const VerificationMeta _positionMeta =
      const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
      'position', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
      'path', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<MediaKind, String> kind =
      GeneratedColumn<String>('kind', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<MediaKind>($MediaItemsTable.$converterkind);
  static const VerificationMeta _aspectMeta = const VerificationMeta('aspect');
  @override
  late final GeneratedColumn<double> aspect = GeneratedColumn<double>(
      'aspect', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _isAssetMeta =
      const VerificationMeta('isAsset');
  @override
  late final GeneratedColumn<bool> isAsset = GeneratedColumn<bool>(
      'is_asset', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_asset" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, itemId, position, path, kind, aspect, isAsset, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_items';
  @override
  VerificationContext validateIntegrity(Insertable<MediaRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta,
          itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta,
          position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
          _pathMeta, path.isAcceptableOrUnknown(data['path']!, _pathMeta));
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('aspect')) {
      context.handle(_aspectMeta,
          aspect.isAcceptableOrUnknown(data['aspect']!, _aspectMeta));
    } else if (isInserting) {
      context.missing(_aspectMeta);
    }
    if (data.containsKey('is_asset')) {
      context.handle(_isAssetMeta,
          isAsset.isAcceptableOrUnknown(data['is_asset']!, _isAssetMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MediaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      itemId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}item_id'])!,
      position: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}position'])!,
      path: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}path'])!,
      kind: $MediaItemsTable.$converterkind.fromSql(attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kind'])!),
      aspect: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}aspect'])!,
      isAsset: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_asset'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $MediaItemsTable createAlias(String alias) {
    return $MediaItemsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<MediaKind, String, String> $converterkind =
      const EnumNameConverter<MediaKind>(MediaKind.values);
}

class MediaRow extends DataClass implements Insertable<MediaRow> {
  final String id;
  final String itemId;
  final int position;
  final String path;
  final MediaKind kind;
  final double aspect;
  final bool isAsset;
  final DateTime updatedAt;
  const MediaRow(
      {required this.id,
      required this.itemId,
      required this.position,
      required this.path,
      required this.kind,
      required this.aspect,
      required this.isAsset,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['item_id'] = Variable<String>(itemId);
    map['position'] = Variable<int>(position);
    map['path'] = Variable<String>(path);
    {
      map['kind'] =
          Variable<String>($MediaItemsTable.$converterkind.toSql(kind));
    }
    map['aspect'] = Variable<double>(aspect);
    map['is_asset'] = Variable<bool>(isAsset);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MediaItemsCompanion toCompanion(bool nullToAbsent) {
    return MediaItemsCompanion(
      id: Value(id),
      itemId: Value(itemId),
      position: Value(position),
      path: Value(path),
      kind: Value(kind),
      aspect: Value(aspect),
      isAsset: Value(isAsset),
      updatedAt: Value(updatedAt),
    );
  }

  factory MediaRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaRow(
      id: serializer.fromJson<String>(json['id']),
      itemId: serializer.fromJson<String>(json['itemId']),
      position: serializer.fromJson<int>(json['position']),
      path: serializer.fromJson<String>(json['path']),
      kind: $MediaItemsTable.$converterkind
          .fromJson(serializer.fromJson<String>(json['kind'])),
      aspect: serializer.fromJson<double>(json['aspect']),
      isAsset: serializer.fromJson<bool>(json['isAsset']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'itemId': serializer.toJson<String>(itemId),
      'position': serializer.toJson<int>(position),
      'path': serializer.toJson<String>(path),
      'kind': serializer
          .toJson<String>($MediaItemsTable.$converterkind.toJson(kind)),
      'aspect': serializer.toJson<double>(aspect),
      'isAsset': serializer.toJson<bool>(isAsset),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MediaRow copyWith(
          {String? id,
          String? itemId,
          int? position,
          String? path,
          MediaKind? kind,
          double? aspect,
          bool? isAsset,
          DateTime? updatedAt}) =>
      MediaRow(
        id: id ?? this.id,
        itemId: itemId ?? this.itemId,
        position: position ?? this.position,
        path: path ?? this.path,
        kind: kind ?? this.kind,
        aspect: aspect ?? this.aspect,
        isAsset: isAsset ?? this.isAsset,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  MediaRow copyWithCompanion(MediaItemsCompanion data) {
    return MediaRow(
      id: data.id.present ? data.id.value : this.id,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      position: data.position.present ? data.position.value : this.position,
      path: data.path.present ? data.path.value : this.path,
      kind: data.kind.present ? data.kind.value : this.kind,
      aspect: data.aspect.present ? data.aspect.value : this.aspect,
      isAsset: data.isAsset.present ? data.isAsset.value : this.isAsset,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaRow(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('position: $position, ')
          ..write('path: $path, ')
          ..write('kind: $kind, ')
          ..write('aspect: $aspect, ')
          ..write('isAsset: $isAsset, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, itemId, position, path, kind, aspect, isAsset, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaRow &&
          other.id == this.id &&
          other.itemId == this.itemId &&
          other.position == this.position &&
          other.path == this.path &&
          other.kind == this.kind &&
          other.aspect == this.aspect &&
          other.isAsset == this.isAsset &&
          other.updatedAt == this.updatedAt);
}

class MediaItemsCompanion extends UpdateCompanion<MediaRow> {
  final Value<String> id;
  final Value<String> itemId;
  final Value<int> position;
  final Value<String> path;
  final Value<MediaKind> kind;
  final Value<double> aspect;
  final Value<bool> isAsset;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const MediaItemsCompanion({
    this.id = const Value.absent(),
    this.itemId = const Value.absent(),
    this.position = const Value.absent(),
    this.path = const Value.absent(),
    this.kind = const Value.absent(),
    this.aspect = const Value.absent(),
    this.isAsset = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MediaItemsCompanion.insert({
    required String id,
    required String itemId,
    required int position,
    required String path,
    required MediaKind kind,
    required double aspect,
    this.isAsset = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        itemId = Value(itemId),
        position = Value(position),
        path = Value(path),
        kind = Value(kind),
        aspect = Value(aspect),
        updatedAt = Value(updatedAt);
  static Insertable<MediaRow> custom({
    Expression<String>? id,
    Expression<String>? itemId,
    Expression<int>? position,
    Expression<String>? path,
    Expression<String>? kind,
    Expression<double>? aspect,
    Expression<bool>? isAsset,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (itemId != null) 'item_id': itemId,
      if (position != null) 'position': position,
      if (path != null) 'path': path,
      if (kind != null) 'kind': kind,
      if (aspect != null) 'aspect': aspect,
      if (isAsset != null) 'is_asset': isAsset,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MediaItemsCompanion copyWith(
      {Value<String>? id,
      Value<String>? itemId,
      Value<int>? position,
      Value<String>? path,
      Value<MediaKind>? kind,
      Value<double>? aspect,
      Value<bool>? isAsset,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return MediaItemsCompanion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      position: position ?? this.position,
      path: path ?? this.path,
      kind: kind ?? this.kind,
      aspect: aspect ?? this.aspect,
      isAsset: isAsset ?? this.isAsset,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (kind.present) {
      map['kind'] =
          Variable<String>($MediaItemsTable.$converterkind.toSql(kind.value));
    }
    if (aspect.present) {
      map['aspect'] = Variable<double>(aspect.value);
    }
    if (isAsset.present) {
      map['is_asset'] = Variable<bool>(isAsset.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaItemsCompanion(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('position: $position, ')
          ..write('path: $path, ')
          ..write('kind: $kind, ')
          ..write('aspect: $aspect, ')
          ..write('isAsset: $isAsset, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TabThemesTable extends TabThemes
    with TableInfo<$TabThemesTable, TabThemeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TabThemesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _tripIdMeta = const VerificationMeta('tripId');
  @override
  late final GeneratedColumn<String> tripId = GeneratedColumn<String>(
      'trip_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES trips (id) ON DELETE CASCADE'));
  static const VerificationMeta _tabMeta = const VerificationMeta('tab');
  @override
  late final GeneratedColumn<String> tab = GeneratedColumn<String>(
      'tab', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _accentMeta = const VerificationMeta('accent');
  @override
  late final GeneratedColumn<int> accent = GeneratedColumn<int>(
      'accent', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<BgMode, String> mode =
      GeneratedColumn<String>('mode', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<BgMode>($TabThemesTable.$convertermode);
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<int> color = GeneratedColumn<int>(
      'color', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _imagePathMeta =
      const VerificationMeta('imagePath');
  @override
  late final GeneratedColumn<String> imagePath = GeneratedColumn<String>(
      'image_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _blurMeta = const VerificationMeta('blur');
  @override
  late final GeneratedColumn<double> blur = GeneratedColumn<double>(
      'blur', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _imageDarkMeta =
      const VerificationMeta('imageDark');
  @override
  late final GeneratedColumn<bool> imageDark = GeneratedColumn<bool>(
      'image_dark', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("image_dark" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _extraMeta = const VerificationMeta('extra');
  @override
  late final GeneratedColumn<String> extra = GeneratedColumn<String>(
      'extra', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        tripId,
        tab,
        accent,
        mode,
        color,
        imagePath,
        blur,
        imageDark,
        extra,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tab_themes';
  @override
  VerificationContext validateIntegrity(Insertable<TabThemeRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('trip_id')) {
      context.handle(_tripIdMeta,
          tripId.isAcceptableOrUnknown(data['trip_id']!, _tripIdMeta));
    } else if (isInserting) {
      context.missing(_tripIdMeta);
    }
    if (data.containsKey('tab')) {
      context.handle(
          _tabMeta, tab.isAcceptableOrUnknown(data['tab']!, _tabMeta));
    } else if (isInserting) {
      context.missing(_tabMeta);
    }
    if (data.containsKey('accent')) {
      context.handle(_accentMeta,
          accent.isAcceptableOrUnknown(data['accent']!, _accentMeta));
    }
    if (data.containsKey('color')) {
      context.handle(
          _colorMeta, color.isAcceptableOrUnknown(data['color']!, _colorMeta));
    } else if (isInserting) {
      context.missing(_colorMeta);
    }
    if (data.containsKey('image_path')) {
      context.handle(_imagePathMeta,
          imagePath.isAcceptableOrUnknown(data['image_path']!, _imagePathMeta));
    }
    if (data.containsKey('blur')) {
      context.handle(
          _blurMeta, blur.isAcceptableOrUnknown(data['blur']!, _blurMeta));
    }
    if (data.containsKey('image_dark')) {
      context.handle(_imageDarkMeta,
          imageDark.isAcceptableOrUnknown(data['image_dark']!, _imageDarkMeta));
    }
    if (data.containsKey('extra')) {
      context.handle(
          _extraMeta, extra.isAcceptableOrUnknown(data['extra']!, _extraMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {tripId, tab};
  @override
  TabThemeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TabThemeRow(
      tripId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}trip_id'])!,
      tab: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tab'])!,
      accent: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}accent']),
      mode: $TabThemesTable.$convertermode.fromSql(attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}mode'])!),
      color: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}color'])!,
      imagePath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}image_path']),
      blur: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}blur'])!,
      imageDark: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}image_dark'])!,
      extra: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}extra']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $TabThemesTable createAlias(String alias) {
    return $TabThemesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<BgMode, String, String> $convertermode =
      const EnumNameConverter<BgMode>(BgMode.values);
}

class TabThemeRow extends DataClass implements Insertable<TabThemeRow> {
  final String tripId;
  final String tab;
  final int? accent;
  final BgMode mode;
  final int color;
  final String? imagePath;
  final double blur;
  final bool imageDark;

  /// 스키마 4: 그라데이션·프리셋 JSON
  final String? extra;
  final DateTime updatedAt;
  const TabThemeRow(
      {required this.tripId,
      required this.tab,
      this.accent,
      required this.mode,
      required this.color,
      this.imagePath,
      required this.blur,
      required this.imageDark,
      this.extra,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['trip_id'] = Variable<String>(tripId);
    map['tab'] = Variable<String>(tab);
    if (!nullToAbsent || accent != null) {
      map['accent'] = Variable<int>(accent);
    }
    {
      map['mode'] =
          Variable<String>($TabThemesTable.$convertermode.toSql(mode));
    }
    map['color'] = Variable<int>(color);
    if (!nullToAbsent || imagePath != null) {
      map['image_path'] = Variable<String>(imagePath);
    }
    map['blur'] = Variable<double>(blur);
    map['image_dark'] = Variable<bool>(imageDark);
    if (!nullToAbsent || extra != null) {
      map['extra'] = Variable<String>(extra);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  TabThemesCompanion toCompanion(bool nullToAbsent) {
    return TabThemesCompanion(
      tripId: Value(tripId),
      tab: Value(tab),
      accent:
          accent == null && nullToAbsent ? const Value.absent() : Value(accent),
      mode: Value(mode),
      color: Value(color),
      imagePath: imagePath == null && nullToAbsent
          ? const Value.absent()
          : Value(imagePath),
      blur: Value(blur),
      imageDark: Value(imageDark),
      extra:
          extra == null && nullToAbsent ? const Value.absent() : Value(extra),
      updatedAt: Value(updatedAt),
    );
  }

  factory TabThemeRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TabThemeRow(
      tripId: serializer.fromJson<String>(json['tripId']),
      tab: serializer.fromJson<String>(json['tab']),
      accent: serializer.fromJson<int?>(json['accent']),
      mode: $TabThemesTable.$convertermode
          .fromJson(serializer.fromJson<String>(json['mode'])),
      color: serializer.fromJson<int>(json['color']),
      imagePath: serializer.fromJson<String?>(json['imagePath']),
      blur: serializer.fromJson<double>(json['blur']),
      imageDark: serializer.fromJson<bool>(json['imageDark']),
      extra: serializer.fromJson<String?>(json['extra']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'tripId': serializer.toJson<String>(tripId),
      'tab': serializer.toJson<String>(tab),
      'accent': serializer.toJson<int?>(accent),
      'mode': serializer
          .toJson<String>($TabThemesTable.$convertermode.toJson(mode)),
      'color': serializer.toJson<int>(color),
      'imagePath': serializer.toJson<String?>(imagePath),
      'blur': serializer.toJson<double>(blur),
      'imageDark': serializer.toJson<bool>(imageDark),
      'extra': serializer.toJson<String?>(extra),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  TabThemeRow copyWith(
          {String? tripId,
          String? tab,
          Value<int?> accent = const Value.absent(),
          BgMode? mode,
          int? color,
          Value<String?> imagePath = const Value.absent(),
          double? blur,
          bool? imageDark,
          Value<String?> extra = const Value.absent(),
          DateTime? updatedAt}) =>
      TabThemeRow(
        tripId: tripId ?? this.tripId,
        tab: tab ?? this.tab,
        accent: accent.present ? accent.value : this.accent,
        mode: mode ?? this.mode,
        color: color ?? this.color,
        imagePath: imagePath.present ? imagePath.value : this.imagePath,
        blur: blur ?? this.blur,
        imageDark: imageDark ?? this.imageDark,
        extra: extra.present ? extra.value : this.extra,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  TabThemeRow copyWithCompanion(TabThemesCompanion data) {
    return TabThemeRow(
      tripId: data.tripId.present ? data.tripId.value : this.tripId,
      tab: data.tab.present ? data.tab.value : this.tab,
      accent: data.accent.present ? data.accent.value : this.accent,
      mode: data.mode.present ? data.mode.value : this.mode,
      color: data.color.present ? data.color.value : this.color,
      imagePath: data.imagePath.present ? data.imagePath.value : this.imagePath,
      blur: data.blur.present ? data.blur.value : this.blur,
      imageDark: data.imageDark.present ? data.imageDark.value : this.imageDark,
      extra: data.extra.present ? data.extra.value : this.extra,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TabThemeRow(')
          ..write('tripId: $tripId, ')
          ..write('tab: $tab, ')
          ..write('accent: $accent, ')
          ..write('mode: $mode, ')
          ..write('color: $color, ')
          ..write('imagePath: $imagePath, ')
          ..write('blur: $blur, ')
          ..write('imageDark: $imageDark, ')
          ..write('extra: $extra, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(tripId, tab, accent, mode, color, imagePath,
      blur, imageDark, extra, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TabThemeRow &&
          other.tripId == this.tripId &&
          other.tab == this.tab &&
          other.accent == this.accent &&
          other.mode == this.mode &&
          other.color == this.color &&
          other.imagePath == this.imagePath &&
          other.blur == this.blur &&
          other.imageDark == this.imageDark &&
          other.extra == this.extra &&
          other.updatedAt == this.updatedAt);
}

class TabThemesCompanion extends UpdateCompanion<TabThemeRow> {
  final Value<String> tripId;
  final Value<String> tab;
  final Value<int?> accent;
  final Value<BgMode> mode;
  final Value<int> color;
  final Value<String?> imagePath;
  final Value<double> blur;
  final Value<bool> imageDark;
  final Value<String?> extra;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const TabThemesCompanion({
    this.tripId = const Value.absent(),
    this.tab = const Value.absent(),
    this.accent = const Value.absent(),
    this.mode = const Value.absent(),
    this.color = const Value.absent(),
    this.imagePath = const Value.absent(),
    this.blur = const Value.absent(),
    this.imageDark = const Value.absent(),
    this.extra = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TabThemesCompanion.insert({
    required String tripId,
    required String tab,
    this.accent = const Value.absent(),
    required BgMode mode,
    required int color,
    this.imagePath = const Value.absent(),
    this.blur = const Value.absent(),
    this.imageDark = const Value.absent(),
    this.extra = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : tripId = Value(tripId),
        tab = Value(tab),
        mode = Value(mode),
        color = Value(color),
        updatedAt = Value(updatedAt);
  static Insertable<TabThemeRow> custom({
    Expression<String>? tripId,
    Expression<String>? tab,
    Expression<int>? accent,
    Expression<String>? mode,
    Expression<int>? color,
    Expression<String>? imagePath,
    Expression<double>? blur,
    Expression<bool>? imageDark,
    Expression<String>? extra,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (tripId != null) 'trip_id': tripId,
      if (tab != null) 'tab': tab,
      if (accent != null) 'accent': accent,
      if (mode != null) 'mode': mode,
      if (color != null) 'color': color,
      if (imagePath != null) 'image_path': imagePath,
      if (blur != null) 'blur': blur,
      if (imageDark != null) 'image_dark': imageDark,
      if (extra != null) 'extra': extra,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TabThemesCompanion copyWith(
      {Value<String>? tripId,
      Value<String>? tab,
      Value<int?>? accent,
      Value<BgMode>? mode,
      Value<int>? color,
      Value<String?>? imagePath,
      Value<double>? blur,
      Value<bool>? imageDark,
      Value<String?>? extra,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return TabThemesCompanion(
      tripId: tripId ?? this.tripId,
      tab: tab ?? this.tab,
      accent: accent ?? this.accent,
      mode: mode ?? this.mode,
      color: color ?? this.color,
      imagePath: imagePath ?? this.imagePath,
      blur: blur ?? this.blur,
      imageDark: imageDark ?? this.imageDark,
      extra: extra ?? this.extra,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (tripId.present) {
      map['trip_id'] = Variable<String>(tripId.value);
    }
    if (tab.present) {
      map['tab'] = Variable<String>(tab.value);
    }
    if (accent.present) {
      map['accent'] = Variable<int>(accent.value);
    }
    if (mode.present) {
      map['mode'] =
          Variable<String>($TabThemesTable.$convertermode.toSql(mode.value));
    }
    if (color.present) {
      map['color'] = Variable<int>(color.value);
    }
    if (imagePath.present) {
      map['image_path'] = Variable<String>(imagePath.value);
    }
    if (blur.present) {
      map['blur'] = Variable<double>(blur.value);
    }
    if (imageDark.present) {
      map['image_dark'] = Variable<bool>(imageDark.value);
    }
    if (extra.present) {
      map['extra'] = Variable<String>(extra.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TabThemesCompanion(')
          ..write('tripId: $tripId, ')
          ..write('tab: $tab, ')
          ..write('accent: $accent, ')
          ..write('mode: $mode, ')
          ..write('color: $color, ')
          ..write('imagePath: $imagePath, ')
          ..write('blur: $blur, ')
          ..write('imageDark: $imageDark, ')
          ..write('extra: $extra, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncOutboxTable extends SyncOutbox
    with TableInfo<$SyncOutboxTable, OutboxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncOutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entityMeta = const VerificationMeta('entity');
  @override
  late final GeneratedColumn<String> entity = GeneratedColumn<String>(
      'entity', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _tripIdMeta = const VerificationMeta('tripId');
  @override
  late final GeneratedColumn<String> tripId = GeneratedColumn<String>(
      'trip_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _deletedMeta =
      const VerificationMeta('deleted');
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
      'deleted', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("deleted" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _changedAtMeta =
      const VerificationMeta('changedAt');
  @override
  late final GeneratedColumn<DateTime> changedAt = GeneratedColumn<DateTime>(
      'changed_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [entity, key, tripId, deleted, changedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_outbox';
  @override
  VerificationContext validateIntegrity(Insertable<OutboxRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entity')) {
      context.handle(_entityMeta,
          entity.isAcceptableOrUnknown(data['entity']!, _entityMeta));
    } else if (isInserting) {
      context.missing(_entityMeta);
    }
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('trip_id')) {
      context.handle(_tripIdMeta,
          tripId.isAcceptableOrUnknown(data['trip_id']!, _tripIdMeta));
    } else if (isInserting) {
      context.missing(_tripIdMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(_deletedMeta,
          deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta));
    }
    if (data.containsKey('changed_at')) {
      context.handle(_changedAtMeta,
          changedAt.isAcceptableOrUnknown(data['changed_at']!, _changedAtMeta));
    } else if (isInserting) {
      context.missing(_changedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entity, key};
  @override
  OutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxRow(
      entity: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity'])!,
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      tripId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}trip_id'])!,
      deleted: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}deleted'])!,
      changedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}changed_at'])!,
    );
  }

  @override
  $SyncOutboxTable createAlias(String alias) {
    return $SyncOutboxTable(attachedDatabase, alias);
  }
}

class OutboxRow extends DataClass implements Insertable<OutboxRow> {
  final String entity;
  final String key;
  final String tripId;
  final bool deleted;
  final DateTime changedAt;
  const OutboxRow(
      {required this.entity,
      required this.key,
      required this.tripId,
      required this.deleted,
      required this.changedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entity'] = Variable<String>(entity);
    map['key'] = Variable<String>(key);
    map['trip_id'] = Variable<String>(tripId);
    map['deleted'] = Variable<bool>(deleted);
    map['changed_at'] = Variable<DateTime>(changedAt);
    return map;
  }

  SyncOutboxCompanion toCompanion(bool nullToAbsent) {
    return SyncOutboxCompanion(
      entity: Value(entity),
      key: Value(key),
      tripId: Value(tripId),
      deleted: Value(deleted),
      changedAt: Value(changedAt),
    );
  }

  factory OutboxRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxRow(
      entity: serializer.fromJson<String>(json['entity']),
      key: serializer.fromJson<String>(json['key']),
      tripId: serializer.fromJson<String>(json['tripId']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      changedAt: serializer.fromJson<DateTime>(json['changedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entity': serializer.toJson<String>(entity),
      'key': serializer.toJson<String>(key),
      'tripId': serializer.toJson<String>(tripId),
      'deleted': serializer.toJson<bool>(deleted),
      'changedAt': serializer.toJson<DateTime>(changedAt),
    };
  }

  OutboxRow copyWith(
          {String? entity,
          String? key,
          String? tripId,
          bool? deleted,
          DateTime? changedAt}) =>
      OutboxRow(
        entity: entity ?? this.entity,
        key: key ?? this.key,
        tripId: tripId ?? this.tripId,
        deleted: deleted ?? this.deleted,
        changedAt: changedAt ?? this.changedAt,
      );
  OutboxRow copyWithCompanion(SyncOutboxCompanion data) {
    return OutboxRow(
      entity: data.entity.present ? data.entity.value : this.entity,
      key: data.key.present ? data.key.value : this.key,
      tripId: data.tripId.present ? data.tripId.value : this.tripId,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      changedAt: data.changedAt.present ? data.changedAt.value : this.changedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxRow(')
          ..write('entity: $entity, ')
          ..write('key: $key, ')
          ..write('tripId: $tripId, ')
          ..write('deleted: $deleted, ')
          ..write('changedAt: $changedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(entity, key, tripId, deleted, changedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxRow &&
          other.entity == this.entity &&
          other.key == this.key &&
          other.tripId == this.tripId &&
          other.deleted == this.deleted &&
          other.changedAt == this.changedAt);
}

class SyncOutboxCompanion extends UpdateCompanion<OutboxRow> {
  final Value<String> entity;
  final Value<String> key;
  final Value<String> tripId;
  final Value<bool> deleted;
  final Value<DateTime> changedAt;
  final Value<int> rowid;
  const SyncOutboxCompanion({
    this.entity = const Value.absent(),
    this.key = const Value.absent(),
    this.tripId = const Value.absent(),
    this.deleted = const Value.absent(),
    this.changedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncOutboxCompanion.insert({
    required String entity,
    required String key,
    required String tripId,
    this.deleted = const Value.absent(),
    required DateTime changedAt,
    this.rowid = const Value.absent(),
  })  : entity = Value(entity),
        key = Value(key),
        tripId = Value(tripId),
        changedAt = Value(changedAt);
  static Insertable<OutboxRow> custom({
    Expression<String>? entity,
    Expression<String>? key,
    Expression<String>? tripId,
    Expression<bool>? deleted,
    Expression<DateTime>? changedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entity != null) 'entity': entity,
      if (key != null) 'key': key,
      if (tripId != null) 'trip_id': tripId,
      if (deleted != null) 'deleted': deleted,
      if (changedAt != null) 'changed_at': changedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncOutboxCompanion copyWith(
      {Value<String>? entity,
      Value<String>? key,
      Value<String>? tripId,
      Value<bool>? deleted,
      Value<DateTime>? changedAt,
      Value<int>? rowid}) {
    return SyncOutboxCompanion(
      entity: entity ?? this.entity,
      key: key ?? this.key,
      tripId: tripId ?? this.tripId,
      deleted: deleted ?? this.deleted,
      changedAt: changedAt ?? this.changedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entity.present) {
      map['entity'] = Variable<String>(entity.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (tripId.present) {
      map['trip_id'] = Variable<String>(tripId.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (changedAt.present) {
      map['changed_at'] = Variable<DateTime>(changedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxCompanion(')
          ..write('entity: $entity, ')
          ..write('key: $key, ')
          ..write('tripId: $tripId, ')
          ..write('deleted: $deleted, ')
          ..write('changedAt: $changedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncMetaTable extends SyncMeta
    with TableInfo<$SyncMetaTable, SyncMetaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncMetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_meta';
  @override
  VerificationContext validateIntegrity(Insertable<SyncMetaRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SyncMetaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncMetaRow(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $SyncMetaTable createAlias(String alias) {
    return $SyncMetaTable(attachedDatabase, alias);
  }
}

class SyncMetaRow extends DataClass implements Insertable<SyncMetaRow> {
  final String key;
  final String value;
  const SyncMetaRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SyncMetaCompanion toCompanion(bool nullToAbsent) {
    return SyncMetaCompanion(
      key: Value(key),
      value: Value(value),
    );
  }

  factory SyncMetaRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncMetaRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SyncMetaRow copyWith({String? key, String? value}) => SyncMetaRow(
        key: key ?? this.key,
        value: value ?? this.value,
      );
  SyncMetaRow copyWithCompanion(SyncMetaCompanion data) {
    return SyncMetaRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetaRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncMetaRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SyncMetaCompanion extends UpdateCompanion<SyncMetaRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SyncMetaCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncMetaCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  })  : key = Value(key),
        value = Value(value);
  static Insertable<SyncMetaRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncMetaCompanion copyWith(
      {Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return SyncMetaCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetaCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncedFilesTable extends SyncedFiles
    with TableInfo<$SyncedFilesTable, SyncedFileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncedFilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
      'path', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [path];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'synced_files';
  @override
  VerificationContext validateIntegrity(Insertable<SyncedFileRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('path')) {
      context.handle(
          _pathMeta, path.isAcceptableOrUnknown(data['path']!, _pathMeta));
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {path};
  @override
  SyncedFileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncedFileRow(
      path: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}path'])!,
    );
  }

  @override
  $SyncedFilesTable createAlias(String alias) {
    return $SyncedFilesTable(attachedDatabase, alias);
  }
}

class SyncedFileRow extends DataClass implements Insertable<SyncedFileRow> {
  final String path;
  const SyncedFileRow({required this.path});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['path'] = Variable<String>(path);
    return map;
  }

  SyncedFilesCompanion toCompanion(bool nullToAbsent) {
    return SyncedFilesCompanion(
      path: Value(path),
    );
  }

  factory SyncedFileRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncedFileRow(
      path: serializer.fromJson<String>(json['path']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'path': serializer.toJson<String>(path),
    };
  }

  SyncedFileRow copyWith({String? path}) => SyncedFileRow(
        path: path ?? this.path,
      );
  SyncedFileRow copyWithCompanion(SyncedFilesCompanion data) {
    return SyncedFileRow(
      path: data.path.present ? data.path.value : this.path,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncedFileRow(')
          ..write('path: $path')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => path.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncedFileRow && other.path == this.path);
}

class SyncedFilesCompanion extends UpdateCompanion<SyncedFileRow> {
  final Value<String> path;
  final Value<int> rowid;
  const SyncedFilesCompanion({
    this.path = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncedFilesCompanion.insert({
    required String path,
    this.rowid = const Value.absent(),
  }) : path = Value(path);
  static Insertable<SyncedFileRow> custom({
    Expression<String>? path,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (path != null) 'path': path,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncedFilesCompanion copyWith({Value<String>? path, Value<int>? rowid}) {
    return SyncedFilesCompanion(
      path: path ?? this.path,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncedFilesCompanion(')
          ..write('path: $path, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $TripsTable trips = $TripsTable(this);
  late final $TripItemsTable tripItems = $TripItemsTable(this);
  late final $PostcardsTable postcards = $PostcardsTable(this);
  late final $MediaItemsTable mediaItems = $MediaItemsTable(this);
  late final $TabThemesTable tabThemes = $TabThemesTable(this);
  late final $SyncOutboxTable syncOutbox = $SyncOutboxTable(this);
  late final $SyncMetaTable syncMeta = $SyncMetaTable(this);
  late final $SyncedFilesTable syncedFiles = $SyncedFilesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        trips,
        tripItems,
        postcards,
        mediaItems,
        tabThemes,
        syncOutbox,
        syncMeta,
        syncedFiles
      ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules(
        [
          WritePropagation(
            on: TableUpdateQuery.onTableName('trips',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('trip_items', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('trip_items',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('postcards', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('postcards',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('media_items', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('trips',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('tab_themes', kind: UpdateKind.delete),
            ],
          ),
        ],
      );
}

typedef $$TripsTableCreateCompanionBuilder = TripsCompanion Function({
  required String id,
  required String title,
  Value<String?> startDay,
  Value<String?> endDay,
  Value<int> sortOrder,
  Value<String?> country,
  Value<String?> stampPath,
  Value<String?> deco,
  Value<String?> ownerId,
  Value<String?> city,
  Value<String?> destinations,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$TripsTableUpdateCompanionBuilder = TripsCompanion Function({
  Value<String> id,
  Value<String> title,
  Value<String?> startDay,
  Value<String?> endDay,
  Value<int> sortOrder,
  Value<String?> country,
  Value<String?> stampPath,
  Value<String?> deco,
  Value<String?> ownerId,
  Value<String?> city,
  Value<String?> destinations,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$TripsTableReferences
    extends BaseReferences<_$AppDatabase, $TripsTable, TripRow> {
  $$TripsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TripItemsTable, List<TripItemRow>>
      _tripItemsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.tripItems,
              aliasName: 'trips__id__trip_items__trip_id');

  $$TripItemsTableProcessedTableManager get tripItemsRefs {
    final manager = $$TripItemsTableTableManager($_db, $_db.tripItems)
        .filter((f) => f.tripId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_tripItemsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$TabThemesTable, List<TabThemeRow>>
      _tabThemesRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.tabThemes,
              aliasName: 'trips__id__tab_themes__trip_id');

  $$TabThemesTableProcessedTableManager get tabThemesRefs {
    final manager = $$TabThemesTableTableManager($_db, $_db.tabThemes)
        .filter((f) => f.tripId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_tabThemesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$TripsTableFilterComposer extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get startDay => $composableBuilder(
      column: $table.startDay, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get endDay => $composableBuilder(
      column: $table.endDay, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get country => $composableBuilder(
      column: $table.country, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get stampPath => $composableBuilder(
      column: $table.stampPath, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deco => $composableBuilder(
      column: $table.deco, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ownerId => $composableBuilder(
      column: $table.ownerId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get city => $composableBuilder(
      column: $table.city, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get destinations => $composableBuilder(
      column: $table.destinations, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> tripItemsRefs(
      Expression<bool> Function($$TripItemsTableFilterComposer f) f) {
    final $$TripItemsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.tripItems,
        getReferencedColumn: (t) => t.tripId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TripItemsTableFilterComposer(
              $db: $db,
              $table: $db.tripItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> tabThemesRefs(
      Expression<bool> Function($$TabThemesTableFilterComposer f) f) {
    final $$TabThemesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.tabThemes,
        getReferencedColumn: (t) => t.tripId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TabThemesTableFilterComposer(
              $db: $db,
              $table: $db.tabThemes,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$TripsTableOrderingComposer
    extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get startDay => $composableBuilder(
      column: $table.startDay, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get endDay => $composableBuilder(
      column: $table.endDay, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get country => $composableBuilder(
      column: $table.country, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stampPath => $composableBuilder(
      column: $table.stampPath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deco => $composableBuilder(
      column: $table.deco, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ownerId => $composableBuilder(
      column: $table.ownerId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get city => $composableBuilder(
      column: $table.city, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get destinations => $composableBuilder(
      column: $table.destinations,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$TripsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get startDay =>
      $composableBuilder(column: $table.startDay, builder: (column) => column);

  GeneratedColumn<String> get endDay =>
      $composableBuilder(column: $table.endDay, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get country =>
      $composableBuilder(column: $table.country, builder: (column) => column);

  GeneratedColumn<String> get stampPath =>
      $composableBuilder(column: $table.stampPath, builder: (column) => column);

  GeneratedColumn<String> get deco =>
      $composableBuilder(column: $table.deco, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get city =>
      $composableBuilder(column: $table.city, builder: (column) => column);

  GeneratedColumn<String> get destinations => $composableBuilder(
      column: $table.destinations, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> tripItemsRefs<T extends Object>(
      Expression<T> Function($$TripItemsTableAnnotationComposer a) f) {
    final $$TripItemsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.tripItems,
        getReferencedColumn: (t) => t.tripId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TripItemsTableAnnotationComposer(
              $db: $db,
              $table: $db.tripItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> tabThemesRefs<T extends Object>(
      Expression<T> Function($$TabThemesTableAnnotationComposer a) f) {
    final $$TabThemesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.tabThemes,
        getReferencedColumn: (t) => t.tripId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TabThemesTableAnnotationComposer(
              $db: $db,
              $table: $db.tabThemes,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$TripsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $TripsTable,
    TripRow,
    $$TripsTableFilterComposer,
    $$TripsTableOrderingComposer,
    $$TripsTableAnnotationComposer,
    $$TripsTableCreateCompanionBuilder,
    $$TripsTableUpdateCompanionBuilder,
    (TripRow, $$TripsTableReferences),
    TripRow,
    PrefetchHooks Function({bool tripItemsRefs, bool tabThemesRefs})> {
  $$TripsTableTableManager(_$AppDatabase db, $TripsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TripsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TripsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TripsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String?> startDay = const Value.absent(),
            Value<String?> endDay = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<String?> country = const Value.absent(),
            Value<String?> stampPath = const Value.absent(),
            Value<String?> deco = const Value.absent(),
            Value<String?> ownerId = const Value.absent(),
            Value<String?> city = const Value.absent(),
            Value<String?> destinations = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TripsCompanion(
            id: id,
            title: title,
            startDay: startDay,
            endDay: endDay,
            sortOrder: sortOrder,
            country: country,
            stampPath: stampPath,
            deco: deco,
            ownerId: ownerId,
            city: city,
            destinations: destinations,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String title,
            Value<String?> startDay = const Value.absent(),
            Value<String?> endDay = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<String?> country = const Value.absent(),
            Value<String?> stampPath = const Value.absent(),
            Value<String?> deco = const Value.absent(),
            Value<String?> ownerId = const Value.absent(),
            Value<String?> city = const Value.absent(),
            Value<String?> destinations = const Value.absent(),
            required DateTime createdAt,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              TripsCompanion.insert(
            id: id,
            title: title,
            startDay: startDay,
            endDay: endDay,
            sortOrder: sortOrder,
            country: country,
            stampPath: stampPath,
            deco: deco,
            ownerId: ownerId,
            city: city,
            destinations: destinations,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$TripsTable, TripRow>(table),
                    $$TripsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {tripItemsRefs = false, tabThemesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (tripItemsRefs) db.tripItems,
                if (tabThemesRefs) db.tabThemes
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (tripItemsRefs)
                    await $_getPrefetchedDataByColumns<TripRow, $TripsTable,
                            TripItemRow, $TripItemsTable>(
                        currentTable: table,
                        referencedTable:
                            $$TripsTableReferences._tripItemsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$TripsTableReferences(db, table, p0).tripItemsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'trip_id',
                        typedResults: items),
                  if (tabThemesRefs)
                    await $_getPrefetchedDataByColumns<TripRow, $TripsTable,
                            TabThemeRow, $TabThemesTable>(
                        currentTable: table,
                        referencedTable:
                            $$TripsTableReferences._tabThemesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$TripsTableReferences(db, table, p0).tabThemesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'trip_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$TripsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $TripsTable,
    TripRow,
    $$TripsTableFilterComposer,
    $$TripsTableOrderingComposer,
    $$TripsTableAnnotationComposer,
    $$TripsTableCreateCompanionBuilder,
    $$TripsTableUpdateCompanionBuilder,
    (TripRow, $$TripsTableReferences),
    TripRow,
    PrefetchHooks Function({bool tripItemsRefs, bool tabThemesRefs})>;
typedef $$TripItemsTableCreateCompanionBuilder = TripItemsCompanion Function({
  required String id,
  required String tripId,
  required String day,
  Value<String> time,
  required String body,
  Value<String> place,
  Value<String?> placeId,
  Value<double?> placeLat,
  Value<double?> placeLng,
  Value<String?> placeCountry,
  Value<String?> placeAddress,
  Value<String> memo,
  Value<bool> done,
  Value<int> sortOrder,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$TripItemsTableUpdateCompanionBuilder = TripItemsCompanion Function({
  Value<String> id,
  Value<String> tripId,
  Value<String> day,
  Value<String> time,
  Value<String> body,
  Value<String> place,
  Value<String?> placeId,
  Value<double?> placeLat,
  Value<double?> placeLng,
  Value<String?> placeCountry,
  Value<String?> placeAddress,
  Value<String> memo,
  Value<bool> done,
  Value<int> sortOrder,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$TripItemsTableReferences
    extends BaseReferences<_$AppDatabase, $TripItemsTable, TripItemRow> {
  $$TripItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TripsTable _tripIdTable(_$AppDatabase db) =>
      db.trips.createAlias('trip_items__trip_id__trips__id');

  $$TripsTableProcessedTableManager get tripId {
    final $_column = $_itemColumn<String>('trip_id')!;

    final manager = $$TripsTableTableManager($_db, $_db.trips)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_tripIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$PostcardsTable, List<PostcardRow>>
      _postcardsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.postcards,
              aliasName: 'trip_items__id__postcards__item_id');

  $$PostcardsTableProcessedTableManager get postcardsRefs {
    final manager = $$PostcardsTableTableManager($_db, $_db.postcards)
        .filter((f) => f.itemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_postcardsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$TripItemsTableFilterComposer
    extends Composer<_$AppDatabase, $TripItemsTable> {
  $$TripItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get day => $composableBuilder(
      column: $table.day, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get time => $composableBuilder(
      column: $table.time, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get place => $composableBuilder(
      column: $table.place, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get placeId => $composableBuilder(
      column: $table.placeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get placeLat => $composableBuilder(
      column: $table.placeLat, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get placeLng => $composableBuilder(
      column: $table.placeLng, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get placeCountry => $composableBuilder(
      column: $table.placeCountry, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get placeAddress => $composableBuilder(
      column: $table.placeAddress, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get memo => $composableBuilder(
      column: $table.memo, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get done => $composableBuilder(
      column: $table.done, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  $$TripsTableFilterComposer get tripId {
    final $$TripsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.tripId,
        referencedTable: $db.trips,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TripsTableFilterComposer(
              $db: $db,
              $table: $db.trips,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<bool> postcardsRefs(
      Expression<bool> Function($$PostcardsTableFilterComposer f) f) {
    final $$PostcardsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.postcards,
        getReferencedColumn: (t) => t.itemId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PostcardsTableFilterComposer(
              $db: $db,
              $table: $db.postcards,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$TripItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $TripItemsTable> {
  $$TripItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get day => $composableBuilder(
      column: $table.day, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get time => $composableBuilder(
      column: $table.time, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get place => $composableBuilder(
      column: $table.place, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get placeId => $composableBuilder(
      column: $table.placeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get placeLat => $composableBuilder(
      column: $table.placeLat, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get placeLng => $composableBuilder(
      column: $table.placeLng, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get placeCountry => $composableBuilder(
      column: $table.placeCountry,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get placeAddress => $composableBuilder(
      column: $table.placeAddress,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get memo => $composableBuilder(
      column: $table.memo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get done => $composableBuilder(
      column: $table.done, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  $$TripsTableOrderingComposer get tripId {
    final $$TripsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.tripId,
        referencedTable: $db.trips,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TripsTableOrderingComposer(
              $db: $db,
              $table: $db.trips,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$TripItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TripItemsTable> {
  $$TripItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<String> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get place =>
      $composableBuilder(column: $table.place, builder: (column) => column);

  GeneratedColumn<String> get placeId =>
      $composableBuilder(column: $table.placeId, builder: (column) => column);

  GeneratedColumn<double> get placeLat =>
      $composableBuilder(column: $table.placeLat, builder: (column) => column);

  GeneratedColumn<double> get placeLng =>
      $composableBuilder(column: $table.placeLng, builder: (column) => column);

  GeneratedColumn<String> get placeCountry => $composableBuilder(
      column: $table.placeCountry, builder: (column) => column);

  GeneratedColumn<String> get placeAddress => $composableBuilder(
      column: $table.placeAddress, builder: (column) => column);

  GeneratedColumn<String> get memo =>
      $composableBuilder(column: $table.memo, builder: (column) => column);

  GeneratedColumn<bool> get done =>
      $composableBuilder(column: $table.done, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$TripsTableAnnotationComposer get tripId {
    final $$TripsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.tripId,
        referencedTable: $db.trips,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TripsTableAnnotationComposer(
              $db: $db,
              $table: $db.trips,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<T> postcardsRefs<T extends Object>(
      Expression<T> Function($$PostcardsTableAnnotationComposer a) f) {
    final $$PostcardsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.postcards,
        getReferencedColumn: (t) => t.itemId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$PostcardsTableAnnotationComposer(
              $db: $db,
              $table: $db.postcards,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$TripItemsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $TripItemsTable,
    TripItemRow,
    $$TripItemsTableFilterComposer,
    $$TripItemsTableOrderingComposer,
    $$TripItemsTableAnnotationComposer,
    $$TripItemsTableCreateCompanionBuilder,
    $$TripItemsTableUpdateCompanionBuilder,
    (TripItemRow, $$TripItemsTableReferences),
    TripItemRow,
    PrefetchHooks Function({bool tripId, bool postcardsRefs})> {
  $$TripItemsTableTableManager(_$AppDatabase db, $TripItemsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TripItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TripItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TripItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> tripId = const Value.absent(),
            Value<String> day = const Value.absent(),
            Value<String> time = const Value.absent(),
            Value<String> body = const Value.absent(),
            Value<String> place = const Value.absent(),
            Value<String?> placeId = const Value.absent(),
            Value<double?> placeLat = const Value.absent(),
            Value<double?> placeLng = const Value.absent(),
            Value<String?> placeCountry = const Value.absent(),
            Value<String?> placeAddress = const Value.absent(),
            Value<String> memo = const Value.absent(),
            Value<bool> done = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TripItemsCompanion(
            id: id,
            tripId: tripId,
            day: day,
            time: time,
            body: body,
            place: place,
            placeId: placeId,
            placeLat: placeLat,
            placeLng: placeLng,
            placeCountry: placeCountry,
            placeAddress: placeAddress,
            memo: memo,
            done: done,
            sortOrder: sortOrder,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String tripId,
            required String day,
            Value<String> time = const Value.absent(),
            required String body,
            Value<String> place = const Value.absent(),
            Value<String?> placeId = const Value.absent(),
            Value<double?> placeLat = const Value.absent(),
            Value<double?> placeLng = const Value.absent(),
            Value<String?> placeCountry = const Value.absent(),
            Value<String?> placeAddress = const Value.absent(),
            Value<String> memo = const Value.absent(),
            Value<bool> done = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              TripItemsCompanion.insert(
            id: id,
            tripId: tripId,
            day: day,
            time: time,
            body: body,
            place: place,
            placeId: placeId,
            placeLat: placeLat,
            placeLng: placeLng,
            placeCountry: placeCountry,
            placeAddress: placeAddress,
            memo: memo,
            done: done,
            sortOrder: sortOrder,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$TripItemsTable, TripItemRow>(table),
                    $$TripItemsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({tripId = false, postcardsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (postcardsRefs) db.postcards],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (tripId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.tripId,
                    referencedTable:
                        $$TripItemsTableReferences._tripIdTable(db),
                    referencedColumn:
                        $$TripItemsTableReferences._tripIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (postcardsRefs)
                    await $_getPrefetchedDataByColumns<TripItemRow,
                            $TripItemsTable, PostcardRow, $PostcardsTable>(
                        currentTable: table,
                        referencedTable:
                            $$TripItemsTableReferences._postcardsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$TripItemsTableReferences(db, table, p0)
                                .postcardsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'item_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$TripItemsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $TripItemsTable,
    TripItemRow,
    $$TripItemsTableFilterComposer,
    $$TripItemsTableOrderingComposer,
    $$TripItemsTableAnnotationComposer,
    $$TripItemsTableCreateCompanionBuilder,
    $$TripItemsTableUpdateCompanionBuilder,
    (TripItemRow, $$TripItemsTableReferences),
    TripItemRow,
    PrefetchHooks Function({bool tripId, bool postcardsRefs})>;
typedef $$PostcardsTableCreateCompanionBuilder = PostcardsCompanion Function({
  required String itemId,
  Value<String> memo,
  Value<String?> layers,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$PostcardsTableUpdateCompanionBuilder = PostcardsCompanion Function({
  Value<String> itemId,
  Value<String> memo,
  Value<String?> layers,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$PostcardsTableReferences
    extends BaseReferences<_$AppDatabase, $PostcardsTable, PostcardRow> {
  $$PostcardsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TripItemsTable _itemIdTable(_$AppDatabase db) =>
      db.tripItems.createAlias('postcards__item_id__trip_items__id');

  $$TripItemsTableProcessedTableManager get itemId {
    final $_column = $_itemColumn<String>('item_id')!;

    final manager = $$TripItemsTableTableManager($_db, $_db.tripItems)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PostcardsTableFilterComposer
    extends Composer<_$AppDatabase, $PostcardsTable> {
  $$PostcardsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get memo => $composableBuilder(
      column: $table.memo, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get layers => $composableBuilder(
      column: $table.layers, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  $$TripItemsTableFilterComposer get itemId {
    final $$TripItemsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.itemId,
        referencedTable: $db.tripItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TripItemsTableFilterComposer(
              $db: $db,
              $table: $db.tripItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PostcardsTableOrderingComposer
    extends Composer<_$AppDatabase, $PostcardsTable> {
  $$PostcardsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get memo => $composableBuilder(
      column: $table.memo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get layers => $composableBuilder(
      column: $table.layers, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  $$TripItemsTableOrderingComposer get itemId {
    final $$TripItemsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.itemId,
        referencedTable: $db.tripItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TripItemsTableOrderingComposer(
              $db: $db,
              $table: $db.tripItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PostcardsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PostcardsTable> {
  $$PostcardsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get memo =>
      $composableBuilder(column: $table.memo, builder: (column) => column);

  GeneratedColumn<String> get layers =>
      $composableBuilder(column: $table.layers, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$TripItemsTableAnnotationComposer get itemId {
    final $$TripItemsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.itemId,
        referencedTable: $db.tripItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TripItemsTableAnnotationComposer(
              $db: $db,
              $table: $db.tripItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PostcardsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PostcardsTable,
    PostcardRow,
    $$PostcardsTableFilterComposer,
    $$PostcardsTableOrderingComposer,
    $$PostcardsTableAnnotationComposer,
    $$PostcardsTableCreateCompanionBuilder,
    $$PostcardsTableUpdateCompanionBuilder,
    (PostcardRow, $$PostcardsTableReferences),
    PostcardRow,
    PrefetchHooks Function({bool itemId})> {
  $$PostcardsTableTableManager(_$AppDatabase db, $PostcardsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PostcardsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PostcardsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PostcardsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> itemId = const Value.absent(),
            Value<String> memo = const Value.absent(),
            Value<String?> layers = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PostcardsCompanion(
            itemId: itemId,
            memo: memo,
            layers: layers,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String itemId,
            Value<String> memo = const Value.absent(),
            Value<String?> layers = const Value.absent(),
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              PostcardsCompanion.insert(
            itemId: itemId,
            memo: memo,
            layers: layers,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$PostcardsTable, PostcardRow>(table),
                    $$PostcardsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({itemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (itemId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.itemId,
                    referencedTable:
                        $$PostcardsTableReferences._itemIdTable(db),
                    referencedColumn:
                        $$PostcardsTableReferences._itemIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$PostcardsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PostcardsTable,
    PostcardRow,
    $$PostcardsTableFilterComposer,
    $$PostcardsTableOrderingComposer,
    $$PostcardsTableAnnotationComposer,
    $$PostcardsTableCreateCompanionBuilder,
    $$PostcardsTableUpdateCompanionBuilder,
    (PostcardRow, $$PostcardsTableReferences),
    PostcardRow,
    PrefetchHooks Function({bool itemId})>;
typedef $$MediaItemsTableCreateCompanionBuilder = MediaItemsCompanion Function({
  required String id,
  required String itemId,
  required int position,
  required String path,
  required MediaKind kind,
  required double aspect,
  Value<bool> isAsset,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$MediaItemsTableUpdateCompanionBuilder = MediaItemsCompanion Function({
  Value<String> id,
  Value<String> itemId,
  Value<int> position,
  Value<String> path,
  Value<MediaKind> kind,
  Value<double> aspect,
  Value<bool> isAsset,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$MediaItemsTableFilterComposer
    extends Composer<_$AppDatabase, $MediaItemsTable> {
  $$MediaItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get position => $composableBuilder(
      column: $table.position, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get path => $composableBuilder(
      column: $table.path, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<MediaKind, MediaKind, String> get kind =>
      $composableBuilder(
          column: $table.kind,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<double> get aspect => $composableBuilder(
      column: $table.aspect, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isAsset => $composableBuilder(
      column: $table.isAsset, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$MediaItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $MediaItemsTable> {
  $$MediaItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get position => $composableBuilder(
      column: $table.position, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get path => $composableBuilder(
      column: $table.path, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get aspect => $composableBuilder(
      column: $table.aspect, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isAsset => $composableBuilder(
      column: $table.isAsset, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$MediaItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MediaItemsTable> {
  $$MediaItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MediaKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<double> get aspect =>
      $composableBuilder(column: $table.aspect, builder: (column) => column);

  GeneratedColumn<bool> get isAsset =>
      $composableBuilder(column: $table.isAsset, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MediaItemsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $MediaItemsTable,
    MediaRow,
    $$MediaItemsTableFilterComposer,
    $$MediaItemsTableOrderingComposer,
    $$MediaItemsTableAnnotationComposer,
    $$MediaItemsTableCreateCompanionBuilder,
    $$MediaItemsTableUpdateCompanionBuilder,
    (MediaRow, BaseReferences<_$AppDatabase, $MediaItemsTable, MediaRow>),
    MediaRow,
    PrefetchHooks Function()> {
  $$MediaItemsTableTableManager(_$AppDatabase db, $MediaItemsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MediaItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MediaItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MediaItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> itemId = const Value.absent(),
            Value<int> position = const Value.absent(),
            Value<String> path = const Value.absent(),
            Value<MediaKind> kind = const Value.absent(),
            Value<double> aspect = const Value.absent(),
            Value<bool> isAsset = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              MediaItemsCompanion(
            id: id,
            itemId: itemId,
            position: position,
            path: path,
            kind: kind,
            aspect: aspect,
            isAsset: isAsset,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String itemId,
            required int position,
            required String path,
            required MediaKind kind,
            required double aspect,
            Value<bool> isAsset = const Value.absent(),
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              MediaItemsCompanion.insert(
            id: id,
            itemId: itemId,
            position: position,
            path: path,
            kind: kind,
            aspect: aspect,
            isAsset: isAsset,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$MediaItemsTable, MediaRow>(table),
                    BaseReferences<_$AppDatabase, $MediaItemsTable, MediaRow>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$MediaItemsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $MediaItemsTable,
    MediaRow,
    $$MediaItemsTableFilterComposer,
    $$MediaItemsTableOrderingComposer,
    $$MediaItemsTableAnnotationComposer,
    $$MediaItemsTableCreateCompanionBuilder,
    $$MediaItemsTableUpdateCompanionBuilder,
    (MediaRow, BaseReferences<_$AppDatabase, $MediaItemsTable, MediaRow>),
    MediaRow,
    PrefetchHooks Function()>;
typedef $$TabThemesTableCreateCompanionBuilder = TabThemesCompanion Function({
  required String tripId,
  required String tab,
  Value<int?> accent,
  required BgMode mode,
  required int color,
  Value<String?> imagePath,
  Value<double> blur,
  Value<bool> imageDark,
  Value<String?> extra,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$TabThemesTableUpdateCompanionBuilder = TabThemesCompanion Function({
  Value<String> tripId,
  Value<String> tab,
  Value<int?> accent,
  Value<BgMode> mode,
  Value<int> color,
  Value<String?> imagePath,
  Value<double> blur,
  Value<bool> imageDark,
  Value<String?> extra,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$TabThemesTableReferences
    extends BaseReferences<_$AppDatabase, $TabThemesTable, TabThemeRow> {
  $$TabThemesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TripsTable _tripIdTable(_$AppDatabase db) =>
      db.trips.createAlias('tab_themes__trip_id__trips__id');

  $$TripsTableProcessedTableManager get tripId {
    final $_column = $_itemColumn<String>('trip_id')!;

    final manager = $$TripsTableTableManager($_db, $_db.trips)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_tripIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$TabThemesTableFilterComposer
    extends Composer<_$AppDatabase, $TabThemesTable> {
  $$TabThemesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get tab => $composableBuilder(
      column: $table.tab, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get accent => $composableBuilder(
      column: $table.accent, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<BgMode, BgMode, String> get mode =>
      $composableBuilder(
          column: $table.mode,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get color => $composableBuilder(
      column: $table.color, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get imagePath => $composableBuilder(
      column: $table.imagePath, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get blur => $composableBuilder(
      column: $table.blur, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get imageDark => $composableBuilder(
      column: $table.imageDark, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get extra => $composableBuilder(
      column: $table.extra, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  $$TripsTableFilterComposer get tripId {
    final $$TripsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.tripId,
        referencedTable: $db.trips,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TripsTableFilterComposer(
              $db: $db,
              $table: $db.trips,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$TabThemesTableOrderingComposer
    extends Composer<_$AppDatabase, $TabThemesTable> {
  $$TabThemesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get tab => $composableBuilder(
      column: $table.tab, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get accent => $composableBuilder(
      column: $table.accent, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mode => $composableBuilder(
      column: $table.mode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get color => $composableBuilder(
      column: $table.color, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get imagePath => $composableBuilder(
      column: $table.imagePath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get blur => $composableBuilder(
      column: $table.blur, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get imageDark => $composableBuilder(
      column: $table.imageDark, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get extra => $composableBuilder(
      column: $table.extra, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  $$TripsTableOrderingComposer get tripId {
    final $$TripsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.tripId,
        referencedTable: $db.trips,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TripsTableOrderingComposer(
              $db: $db,
              $table: $db.trips,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$TabThemesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TabThemesTable> {
  $$TabThemesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get tab =>
      $composableBuilder(column: $table.tab, builder: (column) => column);

  GeneratedColumn<int> get accent =>
      $composableBuilder(column: $table.accent, builder: (column) => column);

  GeneratedColumnWithTypeConverter<BgMode, String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<int> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<String> get imagePath =>
      $composableBuilder(column: $table.imagePath, builder: (column) => column);

  GeneratedColumn<double> get blur =>
      $composableBuilder(column: $table.blur, builder: (column) => column);

  GeneratedColumn<bool> get imageDark =>
      $composableBuilder(column: $table.imageDark, builder: (column) => column);

  GeneratedColumn<String> get extra =>
      $composableBuilder(column: $table.extra, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$TripsTableAnnotationComposer get tripId {
    final $$TripsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.tripId,
        referencedTable: $db.trips,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$TripsTableAnnotationComposer(
              $db: $db,
              $table: $db.trips,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$TabThemesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $TabThemesTable,
    TabThemeRow,
    $$TabThemesTableFilterComposer,
    $$TabThemesTableOrderingComposer,
    $$TabThemesTableAnnotationComposer,
    $$TabThemesTableCreateCompanionBuilder,
    $$TabThemesTableUpdateCompanionBuilder,
    (TabThemeRow, $$TabThemesTableReferences),
    TabThemeRow,
    PrefetchHooks Function({bool tripId})> {
  $$TabThemesTableTableManager(_$AppDatabase db, $TabThemesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TabThemesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TabThemesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TabThemesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> tripId = const Value.absent(),
            Value<String> tab = const Value.absent(),
            Value<int?> accent = const Value.absent(),
            Value<BgMode> mode = const Value.absent(),
            Value<int> color = const Value.absent(),
            Value<String?> imagePath = const Value.absent(),
            Value<double> blur = const Value.absent(),
            Value<bool> imageDark = const Value.absent(),
            Value<String?> extra = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TabThemesCompanion(
            tripId: tripId,
            tab: tab,
            accent: accent,
            mode: mode,
            color: color,
            imagePath: imagePath,
            blur: blur,
            imageDark: imageDark,
            extra: extra,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String tripId,
            required String tab,
            Value<int?> accent = const Value.absent(),
            required BgMode mode,
            required int color,
            Value<String?> imagePath = const Value.absent(),
            Value<double> blur = const Value.absent(),
            Value<bool> imageDark = const Value.absent(),
            Value<String?> extra = const Value.absent(),
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              TabThemesCompanion.insert(
            tripId: tripId,
            tab: tab,
            accent: accent,
            mode: mode,
            color: color,
            imagePath: imagePath,
            blur: blur,
            imageDark: imageDark,
            extra: extra,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$TabThemesTable, TabThemeRow>(table),
                    $$TabThemesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({tripId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (tripId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.tripId,
                    referencedTable:
                        $$TabThemesTableReferences._tripIdTable(db),
                    referencedColumn:
                        $$TabThemesTableReferences._tripIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$TabThemesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $TabThemesTable,
    TabThemeRow,
    $$TabThemesTableFilterComposer,
    $$TabThemesTableOrderingComposer,
    $$TabThemesTableAnnotationComposer,
    $$TabThemesTableCreateCompanionBuilder,
    $$TabThemesTableUpdateCompanionBuilder,
    (TabThemeRow, $$TabThemesTableReferences),
    TabThemeRow,
    PrefetchHooks Function({bool tripId})>;
typedef $$SyncOutboxTableCreateCompanionBuilder = SyncOutboxCompanion Function({
  required String entity,
  required String key,
  required String tripId,
  Value<bool> deleted,
  required DateTime changedAt,
  Value<int> rowid,
});
typedef $$SyncOutboxTableUpdateCompanionBuilder = SyncOutboxCompanion Function({
  Value<String> entity,
  Value<String> key,
  Value<String> tripId,
  Value<bool> deleted,
  Value<DateTime> changedAt,
  Value<int> rowid,
});

class $$SyncOutboxTableFilterComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get entity => $composableBuilder(
      column: $table.entity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tripId => $composableBuilder(
      column: $table.tripId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get deleted => $composableBuilder(
      column: $table.deleted, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get changedAt => $composableBuilder(
      column: $table.changedAt, builder: (column) => ColumnFilters(column));
}

class $$SyncOutboxTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get entity => $composableBuilder(
      column: $table.entity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tripId => $composableBuilder(
      column: $table.tripId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get deleted => $composableBuilder(
      column: $table.deleted, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get changedAt => $composableBuilder(
      column: $table.changedAt, builder: (column) => ColumnOrderings(column));
}

class $$SyncOutboxTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get entity =>
      $composableBuilder(column: $table.entity, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get tripId =>
      $composableBuilder(column: $table.tripId, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<DateTime> get changedAt =>
      $composableBuilder(column: $table.changedAt, builder: (column) => column);
}

class $$SyncOutboxTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SyncOutboxTable,
    OutboxRow,
    $$SyncOutboxTableFilterComposer,
    $$SyncOutboxTableOrderingComposer,
    $$SyncOutboxTableAnnotationComposer,
    $$SyncOutboxTableCreateCompanionBuilder,
    $$SyncOutboxTableUpdateCompanionBuilder,
    (OutboxRow, BaseReferences<_$AppDatabase, $SyncOutboxTable, OutboxRow>),
    OutboxRow,
    PrefetchHooks Function()> {
  $$SyncOutboxTableTableManager(_$AppDatabase db, $SyncOutboxTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncOutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncOutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncOutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> entity = const Value.absent(),
            Value<String> key = const Value.absent(),
            Value<String> tripId = const Value.absent(),
            Value<bool> deleted = const Value.absent(),
            Value<DateTime> changedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncOutboxCompanion(
            entity: entity,
            key: key,
            tripId: tripId,
            deleted: deleted,
            changedAt: changedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String entity,
            required String key,
            required String tripId,
            Value<bool> deleted = const Value.absent(),
            required DateTime changedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncOutboxCompanion.insert(
            entity: entity,
            key: key,
            tripId: tripId,
            deleted: deleted,
            changedAt: changedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$SyncOutboxTable, OutboxRow>(table),
                    BaseReferences<_$AppDatabase, $SyncOutboxTable, OutboxRow>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SyncOutboxTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SyncOutboxTable,
    OutboxRow,
    $$SyncOutboxTableFilterComposer,
    $$SyncOutboxTableOrderingComposer,
    $$SyncOutboxTableAnnotationComposer,
    $$SyncOutboxTableCreateCompanionBuilder,
    $$SyncOutboxTableUpdateCompanionBuilder,
    (OutboxRow, BaseReferences<_$AppDatabase, $SyncOutboxTable, OutboxRow>),
    OutboxRow,
    PrefetchHooks Function()>;
typedef $$SyncMetaTableCreateCompanionBuilder = SyncMetaCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SyncMetaTableUpdateCompanionBuilder = SyncMetaCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SyncMetaTableFilterComposer
    extends Composer<_$AppDatabase, $SyncMetaTable> {
  $$SyncMetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$SyncMetaTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncMetaTable> {
  $$SyncMetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$SyncMetaTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncMetaTable> {
  $$SyncMetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SyncMetaTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SyncMetaTable,
    SyncMetaRow,
    $$SyncMetaTableFilterComposer,
    $$SyncMetaTableOrderingComposer,
    $$SyncMetaTableAnnotationComposer,
    $$SyncMetaTableCreateCompanionBuilder,
    $$SyncMetaTableUpdateCompanionBuilder,
    (SyncMetaRow, BaseReferences<_$AppDatabase, $SyncMetaTable, SyncMetaRow>),
    SyncMetaRow,
    PrefetchHooks Function()> {
  $$SyncMetaTableTableManager(_$AppDatabase db, $SyncMetaTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncMetaCompanion(
            key: key,
            value: value,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncMetaCompanion.insert(
            key: key,
            value: value,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$SyncMetaTable, SyncMetaRow>(table),
                    BaseReferences<_$AppDatabase, $SyncMetaTable, SyncMetaRow>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SyncMetaTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SyncMetaTable,
    SyncMetaRow,
    $$SyncMetaTableFilterComposer,
    $$SyncMetaTableOrderingComposer,
    $$SyncMetaTableAnnotationComposer,
    $$SyncMetaTableCreateCompanionBuilder,
    $$SyncMetaTableUpdateCompanionBuilder,
    (SyncMetaRow, BaseReferences<_$AppDatabase, $SyncMetaTable, SyncMetaRow>),
    SyncMetaRow,
    PrefetchHooks Function()>;
typedef $$SyncedFilesTableCreateCompanionBuilder = SyncedFilesCompanion
    Function({
  required String path,
  Value<int> rowid,
});
typedef $$SyncedFilesTableUpdateCompanionBuilder = SyncedFilesCompanion
    Function({
  Value<String> path,
  Value<int> rowid,
});

class $$SyncedFilesTableFilterComposer
    extends Composer<_$AppDatabase, $SyncedFilesTable> {
  $$SyncedFilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get path => $composableBuilder(
      column: $table.path, builder: (column) => ColumnFilters(column));
}

class $$SyncedFilesTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncedFilesTable> {
  $$SyncedFilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get path => $composableBuilder(
      column: $table.path, builder: (column) => ColumnOrderings(column));
}

class $$SyncedFilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncedFilesTable> {
  $$SyncedFilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);
}

class $$SyncedFilesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SyncedFilesTable,
    SyncedFileRow,
    $$SyncedFilesTableFilterComposer,
    $$SyncedFilesTableOrderingComposer,
    $$SyncedFilesTableAnnotationComposer,
    $$SyncedFilesTableCreateCompanionBuilder,
    $$SyncedFilesTableUpdateCompanionBuilder,
    (
      SyncedFileRow,
      BaseReferences<_$AppDatabase, $SyncedFilesTable, SyncedFileRow>
    ),
    SyncedFileRow,
    PrefetchHooks Function()> {
  $$SyncedFilesTableTableManager(_$AppDatabase db, $SyncedFilesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncedFilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncedFilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncedFilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> path = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncedFilesCompanion(
            path: path,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String path,
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncedFilesCompanion.insert(
            path: path,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$SyncedFilesTable, SyncedFileRow>(table),
                    BaseReferences<_$AppDatabase, $SyncedFilesTable,
                        SyncedFileRow>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SyncedFilesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SyncedFilesTable,
    SyncedFileRow,
    $$SyncedFilesTableFilterComposer,
    $$SyncedFilesTableOrderingComposer,
    $$SyncedFilesTableAnnotationComposer,
    $$SyncedFilesTableCreateCompanionBuilder,
    $$SyncedFilesTableUpdateCompanionBuilder,
    (
      SyncedFileRow,
      BaseReferences<_$AppDatabase, $SyncedFilesTable, SyncedFileRow>
    ),
    SyncedFileRow,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$TripsTableTableManager get trips =>
      $$TripsTableTableManager(_db, _db.trips);
  $$TripItemsTableTableManager get tripItems =>
      $$TripItemsTableTableManager(_db, _db.tripItems);
  $$PostcardsTableTableManager get postcards =>
      $$PostcardsTableTableManager(_db, _db.postcards);
  $$MediaItemsTableTableManager get mediaItems =>
      $$MediaItemsTableTableManager(_db, _db.mediaItems);
  $$TabThemesTableTableManager get tabThemes =>
      $$TabThemesTableTableManager(_db, _db.tabThemes);
  $$SyncOutboxTableTableManager get syncOutbox =>
      $$SyncOutboxTableTableManager(_db, _db.syncOutbox);
  $$SyncMetaTableTableManager get syncMeta =>
      $$SyncMetaTableTableManager(_db, _db.syncMeta);
  $$SyncedFilesTableTableManager get syncedFiles =>
      $$SyncedFilesTableTableManager(_db, _db.syncedFiles);
}
