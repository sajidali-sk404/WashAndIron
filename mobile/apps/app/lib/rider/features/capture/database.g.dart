// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $CapturedItemsTable extends CapturedItems
    with TableInfo<$CapturedItemsTable, CapturedItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CapturedItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orderIdMeta = const VerificationMeta(
    'orderId',
  );
  @override
  late final GeneratedColumn<String> orderId = GeneratedColumn<String>(
    'order_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemTypeIdMeta = const VerificationMeta(
    'itemTypeId',
  );
  @override
  late final GeneratedColumn<String> itemTypeId = GeneratedColumn<String>(
    'item_type_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conditionsMeta = const VerificationMeta(
    'conditions',
  );
  @override
  late final GeneratedColumn<String> conditions = GeneratedColumn<String>(
    'conditions',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _countOnlyMeta = const VerificationMeta(
    'countOnly',
  );
  @override
  late final GeneratedColumn<bool> countOnly = GeneratedColumn<bool>(
    'count_only',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("count_only" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _syncedVersionMeta = const VerificationMeta(
    'syncedVersion',
  );
  @override
  late final GeneratedColumn<int> syncedVersion = GeneratedColumn<int>(
    'synced_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _triedMeta = const VerificationMeta('tried');
  @override
  late final GeneratedColumn<bool> tried = GeneratedColumn<bool>(
    'tried',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("tried" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _removedMeta = const VerificationMeta(
    'removed',
  );
  @override
  late final GeneratedColumn<bool> removed = GeneratedColumn<bool>(
    'removed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("removed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextAttemptAtMeta = const VerificationMeta(
    'nextAttemptAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextAttemptAt =
      GeneratedColumn<DateTime>(
        'next_attempt_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orderId,
    userId,
    itemTypeId,
    conditions,
    note,
    countOnly,
    version,
    syncedVersion,
    tried,
    removed,
    attempts,
    nextAttemptAt,
    lastError,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'captured_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<CapturedItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('order_id')) {
      context.handle(
        _orderIdMeta,
        orderId.isAcceptableOrUnknown(data['order_id']!, _orderIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orderIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('item_type_id')) {
      context.handle(
        _itemTypeIdMeta,
        itemTypeId.isAcceptableOrUnknown(
          data['item_type_id']!,
          _itemTypeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_itemTypeIdMeta);
    }
    if (data.containsKey('conditions')) {
      context.handle(
        _conditionsMeta,
        conditions.isAcceptableOrUnknown(data['conditions']!, _conditionsMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('count_only')) {
      context.handle(
        _countOnlyMeta,
        countOnly.isAcceptableOrUnknown(data['count_only']!, _countOnlyMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('synced_version')) {
      context.handle(
        _syncedVersionMeta,
        syncedVersion.isAcceptableOrUnknown(
          data['synced_version']!,
          _syncedVersionMeta,
        ),
      );
    }
    if (data.containsKey('tried')) {
      context.handle(
        _triedMeta,
        tried.isAcceptableOrUnknown(data['tried']!, _triedMeta),
      );
    }
    if (data.containsKey('removed')) {
      context.handle(
        _removedMeta,
        removed.isAcceptableOrUnknown(data['removed']!, _removedMeta),
      );
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('next_attempt_at')) {
      context.handle(
        _nextAttemptAtMeta,
        nextAttemptAt.isAcceptableOrUnknown(
          data['next_attempt_at']!,
          _nextAttemptAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nextAttemptAtMeta);
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CapturedItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CapturedItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      orderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}order_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      itemTypeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_type_id'],
      )!,
      conditions: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conditions'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      countOnly: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}count_only'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      syncedVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}synced_version'],
      )!,
      tried: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}tried'],
      )!,
      removed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}removed'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      nextAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_attempt_at'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CapturedItemsTable createAlias(String alias) {
    return $CapturedItemsTable(attachedDatabase, alias);
  }
}

class CapturedItem extends DataClass implements Insertable<CapturedItem> {
  final String id;
  final String orderId;

  /// Only the rider who captured an item may send it.
  final String userId;
  final String itemTypeId;
  final String conditions;
  final String? note;
  final bool countOnly;

  /// Goes up with every edit. Synced when [syncedVersion] catches up.
  final int version;
  final int syncedVersion;

  /// The item was sent at least once, so the backend may know it.
  final bool tried;
  final bool removed;
  final int attempts;
  final DateTime nextAttemptAt;
  final String? lastError;
  final DateTime createdAt;
  const CapturedItem({
    required this.id,
    required this.orderId,
    required this.userId,
    required this.itemTypeId,
    required this.conditions,
    this.note,
    required this.countOnly,
    required this.version,
    required this.syncedVersion,
    required this.tried,
    required this.removed,
    required this.attempts,
    required this.nextAttemptAt,
    this.lastError,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['order_id'] = Variable<String>(orderId);
    map['user_id'] = Variable<String>(userId);
    map['item_type_id'] = Variable<String>(itemTypeId);
    map['conditions'] = Variable<String>(conditions);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['count_only'] = Variable<bool>(countOnly);
    map['version'] = Variable<int>(version);
    map['synced_version'] = Variable<int>(syncedVersion);
    map['tried'] = Variable<bool>(tried);
    map['removed'] = Variable<bool>(removed);
    map['attempts'] = Variable<int>(attempts);
    map['next_attempt_at'] = Variable<DateTime>(nextAttemptAt);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CapturedItemsCompanion toCompanion(bool nullToAbsent) {
    return CapturedItemsCompanion(
      id: Value(id),
      orderId: Value(orderId),
      userId: Value(userId),
      itemTypeId: Value(itemTypeId),
      conditions: Value(conditions),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      countOnly: Value(countOnly),
      version: Value(version),
      syncedVersion: Value(syncedVersion),
      tried: Value(tried),
      removed: Value(removed),
      attempts: Value(attempts),
      nextAttemptAt: Value(nextAttemptAt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      createdAt: Value(createdAt),
    );
  }

  factory CapturedItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CapturedItem(
      id: serializer.fromJson<String>(json['id']),
      orderId: serializer.fromJson<String>(json['orderId']),
      userId: serializer.fromJson<String>(json['userId']),
      itemTypeId: serializer.fromJson<String>(json['itemTypeId']),
      conditions: serializer.fromJson<String>(json['conditions']),
      note: serializer.fromJson<String?>(json['note']),
      countOnly: serializer.fromJson<bool>(json['countOnly']),
      version: serializer.fromJson<int>(json['version']),
      syncedVersion: serializer.fromJson<int>(json['syncedVersion']),
      tried: serializer.fromJson<bool>(json['tried']),
      removed: serializer.fromJson<bool>(json['removed']),
      attempts: serializer.fromJson<int>(json['attempts']),
      nextAttemptAt: serializer.fromJson<DateTime>(json['nextAttemptAt']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orderId': serializer.toJson<String>(orderId),
      'userId': serializer.toJson<String>(userId),
      'itemTypeId': serializer.toJson<String>(itemTypeId),
      'conditions': serializer.toJson<String>(conditions),
      'note': serializer.toJson<String?>(note),
      'countOnly': serializer.toJson<bool>(countOnly),
      'version': serializer.toJson<int>(version),
      'syncedVersion': serializer.toJson<int>(syncedVersion),
      'tried': serializer.toJson<bool>(tried),
      'removed': serializer.toJson<bool>(removed),
      'attempts': serializer.toJson<int>(attempts),
      'nextAttemptAt': serializer.toJson<DateTime>(nextAttemptAt),
      'lastError': serializer.toJson<String?>(lastError),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  CapturedItem copyWith({
    String? id,
    String? orderId,
    String? userId,
    String? itemTypeId,
    String? conditions,
    Value<String?> note = const Value.absent(),
    bool? countOnly,
    int? version,
    int? syncedVersion,
    bool? tried,
    bool? removed,
    int? attempts,
    DateTime? nextAttemptAt,
    Value<String?> lastError = const Value.absent(),
    DateTime? createdAt,
  }) => CapturedItem(
    id: id ?? this.id,
    orderId: orderId ?? this.orderId,
    userId: userId ?? this.userId,
    itemTypeId: itemTypeId ?? this.itemTypeId,
    conditions: conditions ?? this.conditions,
    note: note.present ? note.value : this.note,
    countOnly: countOnly ?? this.countOnly,
    version: version ?? this.version,
    syncedVersion: syncedVersion ?? this.syncedVersion,
    tried: tried ?? this.tried,
    removed: removed ?? this.removed,
    attempts: attempts ?? this.attempts,
    nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
    lastError: lastError.present ? lastError.value : this.lastError,
    createdAt: createdAt ?? this.createdAt,
  );
  CapturedItem copyWithCompanion(CapturedItemsCompanion data) {
    return CapturedItem(
      id: data.id.present ? data.id.value : this.id,
      orderId: data.orderId.present ? data.orderId.value : this.orderId,
      userId: data.userId.present ? data.userId.value : this.userId,
      itemTypeId: data.itemTypeId.present
          ? data.itemTypeId.value
          : this.itemTypeId,
      conditions: data.conditions.present
          ? data.conditions.value
          : this.conditions,
      note: data.note.present ? data.note.value : this.note,
      countOnly: data.countOnly.present ? data.countOnly.value : this.countOnly,
      version: data.version.present ? data.version.value : this.version,
      syncedVersion: data.syncedVersion.present
          ? data.syncedVersion.value
          : this.syncedVersion,
      tried: data.tried.present ? data.tried.value : this.tried,
      removed: data.removed.present ? data.removed.value : this.removed,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      nextAttemptAt: data.nextAttemptAt.present
          ? data.nextAttemptAt.value
          : this.nextAttemptAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CapturedItem(')
          ..write('id: $id, ')
          ..write('orderId: $orderId, ')
          ..write('userId: $userId, ')
          ..write('itemTypeId: $itemTypeId, ')
          ..write('conditions: $conditions, ')
          ..write('note: $note, ')
          ..write('countOnly: $countOnly, ')
          ..write('version: $version, ')
          ..write('syncedVersion: $syncedVersion, ')
          ..write('tried: $tried, ')
          ..write('removed: $removed, ')
          ..write('attempts: $attempts, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orderId,
    userId,
    itemTypeId,
    conditions,
    note,
    countOnly,
    version,
    syncedVersion,
    tried,
    removed,
    attempts,
    nextAttemptAt,
    lastError,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CapturedItem &&
          other.id == this.id &&
          other.orderId == this.orderId &&
          other.userId == this.userId &&
          other.itemTypeId == this.itemTypeId &&
          other.conditions == this.conditions &&
          other.note == this.note &&
          other.countOnly == this.countOnly &&
          other.version == this.version &&
          other.syncedVersion == this.syncedVersion &&
          other.tried == this.tried &&
          other.removed == this.removed &&
          other.attempts == this.attempts &&
          other.nextAttemptAt == this.nextAttemptAt &&
          other.lastError == this.lastError &&
          other.createdAt == this.createdAt);
}

class CapturedItemsCompanion extends UpdateCompanion<CapturedItem> {
  final Value<String> id;
  final Value<String> orderId;
  final Value<String> userId;
  final Value<String> itemTypeId;
  final Value<String> conditions;
  final Value<String?> note;
  final Value<bool> countOnly;
  final Value<int> version;
  final Value<int> syncedVersion;
  final Value<bool> tried;
  final Value<bool> removed;
  final Value<int> attempts;
  final Value<DateTime> nextAttemptAt;
  final Value<String?> lastError;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const CapturedItemsCompanion({
    this.id = const Value.absent(),
    this.orderId = const Value.absent(),
    this.userId = const Value.absent(),
    this.itemTypeId = const Value.absent(),
    this.conditions = const Value.absent(),
    this.note = const Value.absent(),
    this.countOnly = const Value.absent(),
    this.version = const Value.absent(),
    this.syncedVersion = const Value.absent(),
    this.tried = const Value.absent(),
    this.removed = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CapturedItemsCompanion.insert({
    required String id,
    required String orderId,
    required String userId,
    required String itemTypeId,
    this.conditions = const Value.absent(),
    this.note = const Value.absent(),
    this.countOnly = const Value.absent(),
    this.version = const Value.absent(),
    this.syncedVersion = const Value.absent(),
    this.tried = const Value.absent(),
    this.removed = const Value.absent(),
    this.attempts = const Value.absent(),
    required DateTime nextAttemptAt,
    this.lastError = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orderId = Value(orderId),
       userId = Value(userId),
       itemTypeId = Value(itemTypeId),
       nextAttemptAt = Value(nextAttemptAt),
       createdAt = Value(createdAt);
  static Insertable<CapturedItem> custom({
    Expression<String>? id,
    Expression<String>? orderId,
    Expression<String>? userId,
    Expression<String>? itemTypeId,
    Expression<String>? conditions,
    Expression<String>? note,
    Expression<bool>? countOnly,
    Expression<int>? version,
    Expression<int>? syncedVersion,
    Expression<bool>? tried,
    Expression<bool>? removed,
    Expression<int>? attempts,
    Expression<DateTime>? nextAttemptAt,
    Expression<String>? lastError,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orderId != null) 'order_id': orderId,
      if (userId != null) 'user_id': userId,
      if (itemTypeId != null) 'item_type_id': itemTypeId,
      if (conditions != null) 'conditions': conditions,
      if (note != null) 'note': note,
      if (countOnly != null) 'count_only': countOnly,
      if (version != null) 'version': version,
      if (syncedVersion != null) 'synced_version': syncedVersion,
      if (tried != null) 'tried': tried,
      if (removed != null) 'removed': removed,
      if (attempts != null) 'attempts': attempts,
      if (nextAttemptAt != null) 'next_attempt_at': nextAttemptAt,
      if (lastError != null) 'last_error': lastError,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CapturedItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? orderId,
    Value<String>? userId,
    Value<String>? itemTypeId,
    Value<String>? conditions,
    Value<String?>? note,
    Value<bool>? countOnly,
    Value<int>? version,
    Value<int>? syncedVersion,
    Value<bool>? tried,
    Value<bool>? removed,
    Value<int>? attempts,
    Value<DateTime>? nextAttemptAt,
    Value<String?>? lastError,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return CapturedItemsCompanion(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      userId: userId ?? this.userId,
      itemTypeId: itemTypeId ?? this.itemTypeId,
      conditions: conditions ?? this.conditions,
      note: note ?? this.note,
      countOnly: countOnly ?? this.countOnly,
      version: version ?? this.version,
      syncedVersion: syncedVersion ?? this.syncedVersion,
      tried: tried ?? this.tried,
      removed: removed ?? this.removed,
      attempts: attempts ?? this.attempts,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
      lastError: lastError ?? this.lastError,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orderId.present) {
      map['order_id'] = Variable<String>(orderId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (itemTypeId.present) {
      map['item_type_id'] = Variable<String>(itemTypeId.value);
    }
    if (conditions.present) {
      map['conditions'] = Variable<String>(conditions.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (countOnly.present) {
      map['count_only'] = Variable<bool>(countOnly.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (syncedVersion.present) {
      map['synced_version'] = Variable<int>(syncedVersion.value);
    }
    if (tried.present) {
      map['tried'] = Variable<bool>(tried.value);
    }
    if (removed.present) {
      map['removed'] = Variable<bool>(removed.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (nextAttemptAt.present) {
      map['next_attempt_at'] = Variable<DateTime>(nextAttemptAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CapturedItemsCompanion(')
          ..write('id: $id, ')
          ..write('orderId: $orderId, ')
          ..write('userId: $userId, ')
          ..write('itemTypeId: $itemTypeId, ')
          ..write('conditions: $conditions, ')
          ..write('note: $note, ')
          ..write('countOnly: $countOnly, ')
          ..write('version: $version, ')
          ..write('syncedVersion: $syncedVersion, ')
          ..write('tried: $tried, ')
          ..write('removed: $removed, ')
          ..write('attempts: $attempts, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CapturedPhotosTable extends CapturedPhotos
    with TableInfo<$CapturedPhotosTable, CapturedPhoto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CapturedPhotosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES captured_items (id)',
    ),
  );
  static const VerificationMeta _capturedAtMeta = const VerificationMeta(
    'capturedAt',
  );
  @override
  late final GeneratedColumn<DateTime> capturedAt = GeneratedColumn<DateTime>(
    'captured_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uploadedMeta = const VerificationMeta(
    'uploaded',
  );
  @override
  late final GeneratedColumn<bool> uploaded = GeneratedColumn<bool>(
    'uploaded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("uploaded" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, itemId, capturedAt, uploaded];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'captured_photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<CapturedPhoto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('captured_at')) {
      context.handle(
        _capturedAtMeta,
        capturedAt.isAcceptableOrUnknown(data['captured_at']!, _capturedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_capturedAtMeta);
    }
    if (data.containsKey('uploaded')) {
      context.handle(
        _uploadedMeta,
        uploaded.isAcceptableOrUnknown(data['uploaded']!, _uploadedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CapturedPhoto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CapturedPhoto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      capturedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}captured_at'],
      )!,
      uploaded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}uploaded'],
      )!,
    );
  }

  @override
  $CapturedPhotosTable createAlias(String alias) {
    return $CapturedPhotosTable(attachedDatabase, alias);
  }
}

class CapturedPhoto extends DataClass implements Insertable<CapturedPhoto> {
  final String id;
  final String itemId;
  final DateTime capturedAt;
  final bool uploaded;
  const CapturedPhoto({
    required this.id,
    required this.itemId,
    required this.capturedAt,
    required this.uploaded,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['item_id'] = Variable<String>(itemId);
    map['captured_at'] = Variable<DateTime>(capturedAt);
    map['uploaded'] = Variable<bool>(uploaded);
    return map;
  }

  CapturedPhotosCompanion toCompanion(bool nullToAbsent) {
    return CapturedPhotosCompanion(
      id: Value(id),
      itemId: Value(itemId),
      capturedAt: Value(capturedAt),
      uploaded: Value(uploaded),
    );
  }

  factory CapturedPhoto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CapturedPhoto(
      id: serializer.fromJson<String>(json['id']),
      itemId: serializer.fromJson<String>(json['itemId']),
      capturedAt: serializer.fromJson<DateTime>(json['capturedAt']),
      uploaded: serializer.fromJson<bool>(json['uploaded']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'itemId': serializer.toJson<String>(itemId),
      'capturedAt': serializer.toJson<DateTime>(capturedAt),
      'uploaded': serializer.toJson<bool>(uploaded),
    };
  }

  CapturedPhoto copyWith({
    String? id,
    String? itemId,
    DateTime? capturedAt,
    bool? uploaded,
  }) => CapturedPhoto(
    id: id ?? this.id,
    itemId: itemId ?? this.itemId,
    capturedAt: capturedAt ?? this.capturedAt,
    uploaded: uploaded ?? this.uploaded,
  );
  CapturedPhoto copyWithCompanion(CapturedPhotosCompanion data) {
    return CapturedPhoto(
      id: data.id.present ? data.id.value : this.id,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      capturedAt: data.capturedAt.present
          ? data.capturedAt.value
          : this.capturedAt,
      uploaded: data.uploaded.present ? data.uploaded.value : this.uploaded,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CapturedPhoto(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('uploaded: $uploaded')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, itemId, capturedAt, uploaded);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CapturedPhoto &&
          other.id == this.id &&
          other.itemId == this.itemId &&
          other.capturedAt == this.capturedAt &&
          other.uploaded == this.uploaded);
}

class CapturedPhotosCompanion extends UpdateCompanion<CapturedPhoto> {
  final Value<String> id;
  final Value<String> itemId;
  final Value<DateTime> capturedAt;
  final Value<bool> uploaded;
  final Value<int> rowid;
  const CapturedPhotosCompanion({
    this.id = const Value.absent(),
    this.itemId = const Value.absent(),
    this.capturedAt = const Value.absent(),
    this.uploaded = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CapturedPhotosCompanion.insert({
    required String id,
    required String itemId,
    required DateTime capturedAt,
    this.uploaded = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       itemId = Value(itemId),
       capturedAt = Value(capturedAt);
  static Insertable<CapturedPhoto> custom({
    Expression<String>? id,
    Expression<String>? itemId,
    Expression<DateTime>? capturedAt,
    Expression<bool>? uploaded,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (itemId != null) 'item_id': itemId,
      if (capturedAt != null) 'captured_at': capturedAt,
      if (uploaded != null) 'uploaded': uploaded,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CapturedPhotosCompanion copyWith({
    Value<String>? id,
    Value<String>? itemId,
    Value<DateTime>? capturedAt,
    Value<bool>? uploaded,
    Value<int>? rowid,
  }) {
    return CapturedPhotosCompanion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      capturedAt: capturedAt ?? this.capturedAt,
      uploaded: uploaded ?? this.uploaded,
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
    if (capturedAt.present) {
      map['captured_at'] = Variable<DateTime>(capturedAt.value);
    }
    if (uploaded.present) {
      map['uploaded'] = Variable<bool>(uploaded.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CapturedPhotosCompanion(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('uploaded: $uploaded, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$RiderDatabase extends GeneratedDatabase {
  _$RiderDatabase(QueryExecutor e) : super(e);
  $RiderDatabaseManager get managers => $RiderDatabaseManager(this);
  late final $CapturedItemsTable capturedItems = $CapturedItemsTable(this);
  late final $CapturedPhotosTable capturedPhotos = $CapturedPhotosTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    capturedItems,
    capturedPhotos,
  ];
}

typedef $$CapturedItemsTableCreateCompanionBuilder =
    CapturedItemsCompanion Function({
      required String id,
      required String orderId,
      required String userId,
      required String itemTypeId,
      Value<String> conditions,
      Value<String?> note,
      Value<bool> countOnly,
      Value<int> version,
      Value<int> syncedVersion,
      Value<bool> tried,
      Value<bool> removed,
      Value<int> attempts,
      required DateTime nextAttemptAt,
      Value<String?> lastError,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$CapturedItemsTableUpdateCompanionBuilder =
    CapturedItemsCompanion Function({
      Value<String> id,
      Value<String> orderId,
      Value<String> userId,
      Value<String> itemTypeId,
      Value<String> conditions,
      Value<String?> note,
      Value<bool> countOnly,
      Value<int> version,
      Value<int> syncedVersion,
      Value<bool> tried,
      Value<bool> removed,
      Value<int> attempts,
      Value<DateTime> nextAttemptAt,
      Value<String?> lastError,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$CapturedItemsTableReferences
    extends BaseReferences<_$RiderDatabase, $CapturedItemsTable, CapturedItem> {
  $$CapturedItemsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$CapturedPhotosTable, List<CapturedPhoto>>
  _capturedPhotosRefsTable(_$RiderDatabase db) => MultiTypedResultKey.fromTable(
    db.capturedPhotos,
    aliasName: 'captured_items__id__captured_photos__item_id',
  );

  $$CapturedPhotosTableProcessedTableManager get capturedPhotosRefs {
    final manager = $$CapturedPhotosTableTableManager(
      $_db,
      $_db.capturedPhotos,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_capturedPhotosRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CapturedItemsTableFilterComposer
    extends Composer<_$RiderDatabase, $CapturedItemsTable> {
  $$CapturedItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orderId => $composableBuilder(
    column: $table.orderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemTypeId => $composableBuilder(
    column: $table.itemTypeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get conditions => $composableBuilder(
    column: $table.conditions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get countOnly => $composableBuilder(
    column: $table.countOnly,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncedVersion => $composableBuilder(
    column: $table.syncedVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get tried => $composableBuilder(
    column: $table.tried,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get removed => $composableBuilder(
    column: $table.removed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> capturedPhotosRefs(
    Expression<bool> Function($$CapturedPhotosTableFilterComposer f) f,
  ) {
    final $$CapturedPhotosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.capturedPhotos,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CapturedPhotosTableFilterComposer(
            $db: $db,
            $table: $db.capturedPhotos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CapturedItemsTableOrderingComposer
    extends Composer<_$RiderDatabase, $CapturedItemsTable> {
  $$CapturedItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orderId => $composableBuilder(
    column: $table.orderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemTypeId => $composableBuilder(
    column: $table.itemTypeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get conditions => $composableBuilder(
    column: $table.conditions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get countOnly => $composableBuilder(
    column: $table.countOnly,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncedVersion => $composableBuilder(
    column: $table.syncedVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get tried => $composableBuilder(
    column: $table.tried,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get removed => $composableBuilder(
    column: $table.removed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CapturedItemsTableAnnotationComposer
    extends Composer<_$RiderDatabase, $CapturedItemsTable> {
  $$CapturedItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get orderId =>
      $composableBuilder(column: $table.orderId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get itemTypeId => $composableBuilder(
    column: $table.itemTypeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get conditions => $composableBuilder(
    column: $table.conditions,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<bool> get countOnly =>
      $composableBuilder(column: $table.countOnly, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get syncedVersion => $composableBuilder(
    column: $table.syncedVersion,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get tried =>
      $composableBuilder(column: $table.tried, builder: (column) => column);

  GeneratedColumn<bool> get removed =>
      $composableBuilder(column: $table.removed, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> capturedPhotosRefs<T extends Object>(
    Expression<T> Function($$CapturedPhotosTableAnnotationComposer a) f,
  ) {
    final $$CapturedPhotosTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.capturedPhotos,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CapturedPhotosTableAnnotationComposer(
            $db: $db,
            $table: $db.capturedPhotos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CapturedItemsTableTableManager
    extends
        RootTableManager<
          _$RiderDatabase,
          $CapturedItemsTable,
          CapturedItem,
          $$CapturedItemsTableFilterComposer,
          $$CapturedItemsTableOrderingComposer,
          $$CapturedItemsTableAnnotationComposer,
          $$CapturedItemsTableCreateCompanionBuilder,
          $$CapturedItemsTableUpdateCompanionBuilder,
          (CapturedItem, $$CapturedItemsTableReferences),
          CapturedItem,
          PrefetchHooks Function({bool capturedPhotosRefs})
        > {
  $$CapturedItemsTableTableManager(
    _$RiderDatabase db,
    $CapturedItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CapturedItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CapturedItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CapturedItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orderId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> itemTypeId = const Value.absent(),
                Value<String> conditions = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<bool> countOnly = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> syncedVersion = const Value.absent(),
                Value<bool> tried = const Value.absent(),
                Value<bool> removed = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<DateTime> nextAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CapturedItemsCompanion(
                id: id,
                orderId: orderId,
                userId: userId,
                itemTypeId: itemTypeId,
                conditions: conditions,
                note: note,
                countOnly: countOnly,
                version: version,
                syncedVersion: syncedVersion,
                tried: tried,
                removed: removed,
                attempts: attempts,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orderId,
                required String userId,
                required String itemTypeId,
                Value<String> conditions = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<bool> countOnly = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> syncedVersion = const Value.absent(),
                Value<bool> tried = const Value.absent(),
                Value<bool> removed = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                required DateTime nextAttemptAt,
                Value<String?> lastError = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => CapturedItemsCompanion.insert(
                id: id,
                orderId: orderId,
                userId: userId,
                itemTypeId: itemTypeId,
                conditions: conditions,
                note: note,
                countOnly: countOnly,
                version: version,
                syncedVersion: syncedVersion,
                tried: tried,
                removed: removed,
                attempts: attempts,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CapturedItemsTable, CapturedItem>(table),
                  $$CapturedItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({capturedPhotosRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (capturedPhotosRefs) db.capturedPhotos,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (capturedPhotosRefs)
                    await $_getPrefetchedDataByColumns<
                      CapturedItem,
                      $CapturedItemsTable,
                      CapturedPhoto,
                      $CapturedPhotosTable
                    >(
                      currentTable: table,
                      referencedTable: $$CapturedItemsTableReferences
                          ._capturedPhotosRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CapturedItemsTableReferences(
                            db,
                            table,
                            p0,
                          ).capturedPhotosRefs,
                      currentColumn: 'id',
                      referencedColumn: 'item_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CapturedItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$RiderDatabase,
      $CapturedItemsTable,
      CapturedItem,
      $$CapturedItemsTableFilterComposer,
      $$CapturedItemsTableOrderingComposer,
      $$CapturedItemsTableAnnotationComposer,
      $$CapturedItemsTableCreateCompanionBuilder,
      $$CapturedItemsTableUpdateCompanionBuilder,
      (CapturedItem, $$CapturedItemsTableReferences),
      CapturedItem,
      PrefetchHooks Function({bool capturedPhotosRefs})
    >;
typedef $$CapturedPhotosTableCreateCompanionBuilder =
    CapturedPhotosCompanion Function({
      required String id,
      required String itemId,
      required DateTime capturedAt,
      Value<bool> uploaded,
      Value<int> rowid,
    });
typedef $$CapturedPhotosTableUpdateCompanionBuilder =
    CapturedPhotosCompanion Function({
      Value<String> id,
      Value<String> itemId,
      Value<DateTime> capturedAt,
      Value<bool> uploaded,
      Value<int> rowid,
    });

final class $$CapturedPhotosTableReferences
    extends
        BaseReferences<_$RiderDatabase, $CapturedPhotosTable, CapturedPhoto> {
  $$CapturedPhotosTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CapturedItemsTable _itemIdTable(_$RiderDatabase db) => db
      .capturedItems
      .createAlias('captured_photos__item_id__captured_items__id');

  $$CapturedItemsTableProcessedTableManager get itemId {
    final $_column = $_itemColumn<String>('item_id')!;

    final manager = $$CapturedItemsTableTableManager(
      $_db,
      $_db.capturedItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CapturedPhotosTableFilterComposer
    extends Composer<_$RiderDatabase, $CapturedPhotosTable> {
  $$CapturedPhotosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get uploaded => $composableBuilder(
    column: $table.uploaded,
    builder: (column) => ColumnFilters(column),
  );

  $$CapturedItemsTableFilterComposer get itemId {
    final $$CapturedItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.capturedItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CapturedItemsTableFilterComposer(
            $db: $db,
            $table: $db.capturedItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CapturedPhotosTableOrderingComposer
    extends Composer<_$RiderDatabase, $CapturedPhotosTable> {
  $$CapturedPhotosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get uploaded => $composableBuilder(
    column: $table.uploaded,
    builder: (column) => ColumnOrderings(column),
  );

  $$CapturedItemsTableOrderingComposer get itemId {
    final $$CapturedItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.capturedItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CapturedItemsTableOrderingComposer(
            $db: $db,
            $table: $db.capturedItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CapturedPhotosTableAnnotationComposer
    extends Composer<_$RiderDatabase, $CapturedPhotosTable> {
  $$CapturedPhotosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get uploaded =>
      $composableBuilder(column: $table.uploaded, builder: (column) => column);

  $$CapturedItemsTableAnnotationComposer get itemId {
    final $$CapturedItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.capturedItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CapturedItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.capturedItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CapturedPhotosTableTableManager
    extends
        RootTableManager<
          _$RiderDatabase,
          $CapturedPhotosTable,
          CapturedPhoto,
          $$CapturedPhotosTableFilterComposer,
          $$CapturedPhotosTableOrderingComposer,
          $$CapturedPhotosTableAnnotationComposer,
          $$CapturedPhotosTableCreateCompanionBuilder,
          $$CapturedPhotosTableUpdateCompanionBuilder,
          (CapturedPhoto, $$CapturedPhotosTableReferences),
          CapturedPhoto,
          PrefetchHooks Function({bool itemId})
        > {
  $$CapturedPhotosTableTableManager(
    _$RiderDatabase db,
    $CapturedPhotosTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CapturedPhotosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CapturedPhotosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CapturedPhotosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<DateTime> capturedAt = const Value.absent(),
                Value<bool> uploaded = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CapturedPhotosCompanion(
                id: id,
                itemId: itemId,
                capturedAt: capturedAt,
                uploaded: uploaded,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String itemId,
                required DateTime capturedAt,
                Value<bool> uploaded = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CapturedPhotosCompanion.insert(
                id: id,
                itemId: itemId,
                capturedAt: capturedAt,
                uploaded: uploaded,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CapturedPhotosTable, CapturedPhoto>(table),
                  $$CapturedPhotosTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({itemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                      dynamic
                    >
                  >(state) {
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $$CapturedPhotosTableReferences
                            ._itemIdTable(db),
                        referencedColumn: $$CapturedPhotosTableReferences
                            ._itemIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CapturedPhotosTableProcessedTableManager =
    ProcessedTableManager<
      _$RiderDatabase,
      $CapturedPhotosTable,
      CapturedPhoto,
      $$CapturedPhotosTableFilterComposer,
      $$CapturedPhotosTableOrderingComposer,
      $$CapturedPhotosTableAnnotationComposer,
      $$CapturedPhotosTableCreateCompanionBuilder,
      $$CapturedPhotosTableUpdateCompanionBuilder,
      (CapturedPhoto, $$CapturedPhotosTableReferences),
      CapturedPhoto,
      PrefetchHooks Function({bool itemId})
    >;

class $RiderDatabaseManager {
  final _$RiderDatabase _db;
  $RiderDatabaseManager(this._db);
  $$CapturedItemsTableTableManager get capturedItems =>
      $$CapturedItemsTableTableManager(_db, _db.capturedItems);
  $$CapturedPhotosTableTableManager get capturedPhotos =>
      $$CapturedPhotosTableTableManager(_db, _db.capturedPhotos);
}
