// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sg_database.dart';

// ignore_for_file: type=lint
class $ChatsTable extends Chats with TableInfo<$ChatsTable, Chat> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChatsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pinnedAtMeta = const VerificationMeta(
    'pinnedAt',
  );
  @override
  late final GeneratedColumn<int> pinnedAt = GeneratedColumn<int>(
    'pinned_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pinOrderMeta = const VerificationMeta(
    'pinOrder',
  );
  @override
  late final GeneratedColumn<int> pinOrder = GeneratedColumn<int>(
    'pin_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _muteUntilMsMeta = const VerificationMeta(
    'muteUntilMs',
  );
  @override
  late final GeneratedColumn<int> muteUntilMs = GeneratedColumn<int>(
    'mute_until_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _muteUntilReadMeta = const VerificationMeta(
    'muteUntilRead',
  );
  @override
  late final GeneratedColumn<bool> muteUntilRead = GeneratedColumn<bool>(
    'mute_until_read',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("mute_until_read" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _markedUnreadMeta = const VerificationMeta(
    'markedUnread',
  );
  @override
  late final GeneratedColumn<bool> markedUnread = GeneratedColumn<bool>(
    'marked_unread',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("marked_unread" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _unreadCountMeta = const VerificationMeta(
    'unreadCount',
  );
  @override
  late final GeneratedColumn<int> unreadCount = GeneratedColumn<int>(
    'unread_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _labelColorMeta = const VerificationMeta(
    'labelColor',
  );
  @override
  late final GeneratedColumn<String> labelColor = GeneratedColumn<String>(
    'label_color',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _folderIdMeta = const VerificationMeta(
    'folderId',
  );
  @override
  late final GeneratedColumn<String> folderId = GeneratedColumn<String>(
    'folder_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _spaceIdMeta = const VerificationMeta(
    'spaceId',
  );
  @override
  late final GeneratedColumn<String> spaceId = GeneratedColumn<String>(
    'space_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('personal'),
  );
  static const VerificationMeta _burnerUsernameMeta = const VerificationMeta(
    'burnerUsername',
  );
  @override
  late final GeneratedColumn<String> burnerUsername = GeneratedColumn<String>(
    'burner_username',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastPreviewMeta = const VerificationMeta(
    'lastPreview',
  );
  @override
  late final GeneratedColumn<String> lastPreview = GeneratedColumn<String>(
    'last_preview',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _lastMessageAtMsMeta = const VerificationMeta(
    'lastMessageAtMs',
  );
  @override
  late final GeneratedColumn<int> lastMessageAtMs = GeneratedColumn<int>(
    'last_message_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _stateUpdatedAtMsMeta = const VerificationMeta(
    'stateUpdatedAtMs',
  );
  @override
  late final GeneratedColumn<int> stateUpdatedAtMs = GeneratedColumn<int>(
    'state_updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _showDeliveredMeta = const VerificationMeta(
    'showDelivered',
  );
  @override
  late final GeneratedColumn<bool> showDelivered = GeneratedColumn<bool>(
    'show_delivered',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("show_delivered" IN (0, 1))',
    ),
  );
  static const VerificationMeta _showReadMeta = const VerificationMeta(
    'showRead',
  );
  @override
  late final GeneratedColumn<bool> showRead = GeneratedColumn<bool>(
    'show_read',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("show_read" IN (0, 1))',
    ),
  );
  static const VerificationMeta _silentSendMeta = const VerificationMeta(
    'silentSend',
  );
  @override
  late final GeneratedColumn<bool> silentSend = GeneratedColumn<bool>(
    'silent_send',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("silent_send" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _forwardBlockedMeta = const VerificationMeta(
    'forwardBlocked',
  );
  @override
  late final GeneratedColumn<bool> forwardBlocked = GeneratedColumn<bool>(
    'forward_blocked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("forward_blocked" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _shareLocalTimeMeta = const VerificationMeta(
    'shareLocalTime',
  );
  @override
  late final GeneratedColumn<bool> shareLocalTime = GeneratedColumn<bool>(
    'share_local_time',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("share_local_time" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _theirUtcOffsetMinMeta = const VerificationMeta(
    'theirUtcOffsetMin',
  );
  @override
  late final GeneratedColumn<int> theirUtcOffsetMin = GeneratedColumn<int>(
    'their_utc_offset_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _theirQuietStartMinMeta =
      const VerificationMeta('theirQuietStartMin');
  @override
  late final GeneratedColumn<int> theirQuietStartMin = GeneratedColumn<int>(
    'their_quiet_start_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _theirQuietEndMinMeta = const VerificationMeta(
    'theirQuietEndMin',
  );
  @override
  late final GeneratedColumn<int> theirQuietEndMin = GeneratedColumn<int>(
    'their_quiet_end_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    createdAt,
    updatedAt,
    pinnedAt,
    pinOrder,
    muteUntilMs,
    muteUntilRead,
    archived,
    markedUnread,
    unreadCount,
    labelColor,
    folderId,
    spaceId,
    burnerUsername,
    lastPreview,
    lastMessageAtMs,
    stateUpdatedAtMs,
    showDelivered,
    showRead,
    silentSend,
    forwardBlocked,
    shareLocalTime,
    theirUtcOffsetMin,
    theirQuietStartMin,
    theirQuietEndMin,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'chats';
  @override
  VerificationContext validateIntegrity(
    Insertable<Chat> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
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
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('pinned_at')) {
      context.handle(
        _pinnedAtMeta,
        pinnedAt.isAcceptableOrUnknown(data['pinned_at']!, _pinnedAtMeta),
      );
    }
    if (data.containsKey('pin_order')) {
      context.handle(
        _pinOrderMeta,
        pinOrder.isAcceptableOrUnknown(data['pin_order']!, _pinOrderMeta),
      );
    }
    if (data.containsKey('mute_until_ms')) {
      context.handle(
        _muteUntilMsMeta,
        muteUntilMs.isAcceptableOrUnknown(
          data['mute_until_ms']!,
          _muteUntilMsMeta,
        ),
      );
    }
    if (data.containsKey('mute_until_read')) {
      context.handle(
        _muteUntilReadMeta,
        muteUntilRead.isAcceptableOrUnknown(
          data['mute_until_read']!,
          _muteUntilReadMeta,
        ),
      );
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    }
    if (data.containsKey('marked_unread')) {
      context.handle(
        _markedUnreadMeta,
        markedUnread.isAcceptableOrUnknown(
          data['marked_unread']!,
          _markedUnreadMeta,
        ),
      );
    }
    if (data.containsKey('unread_count')) {
      context.handle(
        _unreadCountMeta,
        unreadCount.isAcceptableOrUnknown(
          data['unread_count']!,
          _unreadCountMeta,
        ),
      );
    }
    if (data.containsKey('label_color')) {
      context.handle(
        _labelColorMeta,
        labelColor.isAcceptableOrUnknown(data['label_color']!, _labelColorMeta),
      );
    }
    if (data.containsKey('folder_id')) {
      context.handle(
        _folderIdMeta,
        folderId.isAcceptableOrUnknown(data['folder_id']!, _folderIdMeta),
      );
    }
    if (data.containsKey('space_id')) {
      context.handle(
        _spaceIdMeta,
        spaceId.isAcceptableOrUnknown(data['space_id']!, _spaceIdMeta),
      );
    }
    if (data.containsKey('burner_username')) {
      context.handle(
        _burnerUsernameMeta,
        burnerUsername.isAcceptableOrUnknown(
          data['burner_username']!,
          _burnerUsernameMeta,
        ),
      );
    }
    if (data.containsKey('last_preview')) {
      context.handle(
        _lastPreviewMeta,
        lastPreview.isAcceptableOrUnknown(
          data['last_preview']!,
          _lastPreviewMeta,
        ),
      );
    }
    if (data.containsKey('last_message_at_ms')) {
      context.handle(
        _lastMessageAtMsMeta,
        lastMessageAtMs.isAcceptableOrUnknown(
          data['last_message_at_ms']!,
          _lastMessageAtMsMeta,
        ),
      );
    }
    if (data.containsKey('state_updated_at_ms')) {
      context.handle(
        _stateUpdatedAtMsMeta,
        stateUpdatedAtMs.isAcceptableOrUnknown(
          data['state_updated_at_ms']!,
          _stateUpdatedAtMsMeta,
        ),
      );
    }
    if (data.containsKey('show_delivered')) {
      context.handle(
        _showDeliveredMeta,
        showDelivered.isAcceptableOrUnknown(
          data['show_delivered']!,
          _showDeliveredMeta,
        ),
      );
    }
    if (data.containsKey('show_read')) {
      context.handle(
        _showReadMeta,
        showRead.isAcceptableOrUnknown(data['show_read']!, _showReadMeta),
      );
    }
    if (data.containsKey('silent_send')) {
      context.handle(
        _silentSendMeta,
        silentSend.isAcceptableOrUnknown(data['silent_send']!, _silentSendMeta),
      );
    }
    if (data.containsKey('forward_blocked')) {
      context.handle(
        _forwardBlockedMeta,
        forwardBlocked.isAcceptableOrUnknown(
          data['forward_blocked']!,
          _forwardBlockedMeta,
        ),
      );
    }
    if (data.containsKey('share_local_time')) {
      context.handle(
        _shareLocalTimeMeta,
        shareLocalTime.isAcceptableOrUnknown(
          data['share_local_time']!,
          _shareLocalTimeMeta,
        ),
      );
    }
    if (data.containsKey('their_utc_offset_min')) {
      context.handle(
        _theirUtcOffsetMinMeta,
        theirUtcOffsetMin.isAcceptableOrUnknown(
          data['their_utc_offset_min']!,
          _theirUtcOffsetMinMeta,
        ),
      );
    }
    if (data.containsKey('their_quiet_start_min')) {
      context.handle(
        _theirQuietStartMinMeta,
        theirQuietStartMin.isAcceptableOrUnknown(
          data['their_quiet_start_min']!,
          _theirQuietStartMinMeta,
        ),
      );
    }
    if (data.containsKey('their_quiet_end_min')) {
      context.handle(
        _theirQuietEndMinMeta,
        theirQuietEndMin.isAcceptableOrUnknown(
          data['their_quiet_end_min']!,
          _theirQuietEndMinMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Chat map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Chat(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      pinnedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pinned_at'],
      ),
      pinOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pin_order'],
      )!,
      muteUntilMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mute_until_ms'],
      )!,
      muteUntilRead: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}mute_until_read'],
      )!,
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      markedUnread: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}marked_unread'],
      )!,
      unreadCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unread_count'],
      )!,
      labelColor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label_color'],
      ),
      folderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}folder_id'],
      ),
      spaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}space_id'],
      )!,
      burnerUsername: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}burner_username'],
      ),
      lastPreview: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_preview'],
      )!,
      lastMessageAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_message_at_ms'],
      )!,
      stateUpdatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}state_updated_at_ms'],
      )!,
      showDelivered: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}show_delivered'],
      ),
      showRead: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}show_read'],
      ),
      silentSend: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}silent_send'],
      )!,
      forwardBlocked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}forward_blocked'],
      )!,
      shareLocalTime: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}share_local_time'],
      )!,
      theirUtcOffsetMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}their_utc_offset_min'],
      ),
      theirQuietStartMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}their_quiet_start_min'],
      ),
      theirQuietEndMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}their_quiet_end_min'],
      ),
    );
  }

  @override
  $ChatsTable createAlias(String alias) {
    return $ChatsTable(attachedDatabase, alias);
  }
}

class Chat extends DataClass implements Insertable<Chat> {
  final String id;
  final String? title;
  final int createdAt;
  final int updatedAt;
  final int? pinnedAt;
  final int pinOrder;
  final int muteUntilMs;
  final bool muteUntilRead;
  final bool archived;
  final bool markedUnread;
  final int unreadCount;
  final String? labelColor;
  final String? folderId;
  final String spaceId;
  final String? burnerUsername;
  final String lastPreview;
  final int lastMessageAtMs;
  final int stateUpdatedAtMs;
  final bool? showDelivered;
  final bool? showRead;
  final bool silentSend;
  final bool forwardBlocked;
  final bool shareLocalTime;
  final int? theirUtcOffsetMin;
  final int? theirQuietStartMin;
  final int? theirQuietEndMin;
  const Chat({
    required this.id,
    this.title,
    required this.createdAt,
    required this.updatedAt,
    this.pinnedAt,
    required this.pinOrder,
    required this.muteUntilMs,
    required this.muteUntilRead,
    required this.archived,
    required this.markedUnread,
    required this.unreadCount,
    this.labelColor,
    this.folderId,
    required this.spaceId,
    this.burnerUsername,
    required this.lastPreview,
    required this.lastMessageAtMs,
    required this.stateUpdatedAtMs,
    this.showDelivered,
    this.showRead,
    required this.silentSend,
    required this.forwardBlocked,
    required this.shareLocalTime,
    this.theirUtcOffsetMin,
    this.theirQuietStartMin,
    this.theirQuietEndMin,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || pinnedAt != null) {
      map['pinned_at'] = Variable<int>(pinnedAt);
    }
    map['pin_order'] = Variable<int>(pinOrder);
    map['mute_until_ms'] = Variable<int>(muteUntilMs);
    map['mute_until_read'] = Variable<bool>(muteUntilRead);
    map['archived'] = Variable<bool>(archived);
    map['marked_unread'] = Variable<bool>(markedUnread);
    map['unread_count'] = Variable<int>(unreadCount);
    if (!nullToAbsent || labelColor != null) {
      map['label_color'] = Variable<String>(labelColor);
    }
    if (!nullToAbsent || folderId != null) {
      map['folder_id'] = Variable<String>(folderId);
    }
    map['space_id'] = Variable<String>(spaceId);
    if (!nullToAbsent || burnerUsername != null) {
      map['burner_username'] = Variable<String>(burnerUsername);
    }
    map['last_preview'] = Variable<String>(lastPreview);
    map['last_message_at_ms'] = Variable<int>(lastMessageAtMs);
    map['state_updated_at_ms'] = Variable<int>(stateUpdatedAtMs);
    if (!nullToAbsent || showDelivered != null) {
      map['show_delivered'] = Variable<bool>(showDelivered);
    }
    if (!nullToAbsent || showRead != null) {
      map['show_read'] = Variable<bool>(showRead);
    }
    map['silent_send'] = Variable<bool>(silentSend);
    map['forward_blocked'] = Variable<bool>(forwardBlocked);
    map['share_local_time'] = Variable<bool>(shareLocalTime);
    if (!nullToAbsent || theirUtcOffsetMin != null) {
      map['their_utc_offset_min'] = Variable<int>(theirUtcOffsetMin);
    }
    if (!nullToAbsent || theirQuietStartMin != null) {
      map['their_quiet_start_min'] = Variable<int>(theirQuietStartMin);
    }
    if (!nullToAbsent || theirQuietEndMin != null) {
      map['their_quiet_end_min'] = Variable<int>(theirQuietEndMin);
    }
    return map;
  }

  ChatsCompanion toCompanion(bool nullToAbsent) {
    return ChatsCompanion(
      id: Value(id),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      pinnedAt: pinnedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(pinnedAt),
      pinOrder: Value(pinOrder),
      muteUntilMs: Value(muteUntilMs),
      muteUntilRead: Value(muteUntilRead),
      archived: Value(archived),
      markedUnread: Value(markedUnread),
      unreadCount: Value(unreadCount),
      labelColor: labelColor == null && nullToAbsent
          ? const Value.absent()
          : Value(labelColor),
      folderId: folderId == null && nullToAbsent
          ? const Value.absent()
          : Value(folderId),
      spaceId: Value(spaceId),
      burnerUsername: burnerUsername == null && nullToAbsent
          ? const Value.absent()
          : Value(burnerUsername),
      lastPreview: Value(lastPreview),
      lastMessageAtMs: Value(lastMessageAtMs),
      stateUpdatedAtMs: Value(stateUpdatedAtMs),
      showDelivered: showDelivered == null && nullToAbsent
          ? const Value.absent()
          : Value(showDelivered),
      showRead: showRead == null && nullToAbsent
          ? const Value.absent()
          : Value(showRead),
      silentSend: Value(silentSend),
      forwardBlocked: Value(forwardBlocked),
      shareLocalTime: Value(shareLocalTime),
      theirUtcOffsetMin: theirUtcOffsetMin == null && nullToAbsent
          ? const Value.absent()
          : Value(theirUtcOffsetMin),
      theirQuietStartMin: theirQuietStartMin == null && nullToAbsent
          ? const Value.absent()
          : Value(theirQuietStartMin),
      theirQuietEndMin: theirQuietEndMin == null && nullToAbsent
          ? const Value.absent()
          : Value(theirQuietEndMin),
    );
  }

  factory Chat.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Chat(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String?>(json['title']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      pinnedAt: serializer.fromJson<int?>(json['pinnedAt']),
      pinOrder: serializer.fromJson<int>(json['pinOrder']),
      muteUntilMs: serializer.fromJson<int>(json['muteUntilMs']),
      muteUntilRead: serializer.fromJson<bool>(json['muteUntilRead']),
      archived: serializer.fromJson<bool>(json['archived']),
      markedUnread: serializer.fromJson<bool>(json['markedUnread']),
      unreadCount: serializer.fromJson<int>(json['unreadCount']),
      labelColor: serializer.fromJson<String?>(json['labelColor']),
      folderId: serializer.fromJson<String?>(json['folderId']),
      spaceId: serializer.fromJson<String>(json['spaceId']),
      burnerUsername: serializer.fromJson<String?>(json['burnerUsername']),
      lastPreview: serializer.fromJson<String>(json['lastPreview']),
      lastMessageAtMs: serializer.fromJson<int>(json['lastMessageAtMs']),
      stateUpdatedAtMs: serializer.fromJson<int>(json['stateUpdatedAtMs']),
      showDelivered: serializer.fromJson<bool?>(json['showDelivered']),
      showRead: serializer.fromJson<bool?>(json['showRead']),
      silentSend: serializer.fromJson<bool>(json['silentSend']),
      forwardBlocked: serializer.fromJson<bool>(json['forwardBlocked']),
      shareLocalTime: serializer.fromJson<bool>(json['shareLocalTime']),
      theirUtcOffsetMin: serializer.fromJson<int?>(json['theirUtcOffsetMin']),
      theirQuietStartMin: serializer.fromJson<int?>(json['theirQuietStartMin']),
      theirQuietEndMin: serializer.fromJson<int?>(json['theirQuietEndMin']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String?>(title),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'pinnedAt': serializer.toJson<int?>(pinnedAt),
      'pinOrder': serializer.toJson<int>(pinOrder),
      'muteUntilMs': serializer.toJson<int>(muteUntilMs),
      'muteUntilRead': serializer.toJson<bool>(muteUntilRead),
      'archived': serializer.toJson<bool>(archived),
      'markedUnread': serializer.toJson<bool>(markedUnread),
      'unreadCount': serializer.toJson<int>(unreadCount),
      'labelColor': serializer.toJson<String?>(labelColor),
      'folderId': serializer.toJson<String?>(folderId),
      'spaceId': serializer.toJson<String>(spaceId),
      'burnerUsername': serializer.toJson<String?>(burnerUsername),
      'lastPreview': serializer.toJson<String>(lastPreview),
      'lastMessageAtMs': serializer.toJson<int>(lastMessageAtMs),
      'stateUpdatedAtMs': serializer.toJson<int>(stateUpdatedAtMs),
      'showDelivered': serializer.toJson<bool?>(showDelivered),
      'showRead': serializer.toJson<bool?>(showRead),
      'silentSend': serializer.toJson<bool>(silentSend),
      'forwardBlocked': serializer.toJson<bool>(forwardBlocked),
      'shareLocalTime': serializer.toJson<bool>(shareLocalTime),
      'theirUtcOffsetMin': serializer.toJson<int?>(theirUtcOffsetMin),
      'theirQuietStartMin': serializer.toJson<int?>(theirQuietStartMin),
      'theirQuietEndMin': serializer.toJson<int?>(theirQuietEndMin),
    };
  }

  Chat copyWith({
    String? id,
    Value<String?> title = const Value.absent(),
    int? createdAt,
    int? updatedAt,
    Value<int?> pinnedAt = const Value.absent(),
    int? pinOrder,
    int? muteUntilMs,
    bool? muteUntilRead,
    bool? archived,
    bool? markedUnread,
    int? unreadCount,
    Value<String?> labelColor = const Value.absent(),
    Value<String?> folderId = const Value.absent(),
    String? spaceId,
    Value<String?> burnerUsername = const Value.absent(),
    String? lastPreview,
    int? lastMessageAtMs,
    int? stateUpdatedAtMs,
    Value<bool?> showDelivered = const Value.absent(),
    Value<bool?> showRead = const Value.absent(),
    bool? silentSend,
    bool? forwardBlocked,
    bool? shareLocalTime,
    Value<int?> theirUtcOffsetMin = const Value.absent(),
    Value<int?> theirQuietStartMin = const Value.absent(),
    Value<int?> theirQuietEndMin = const Value.absent(),
  }) => Chat(
    id: id ?? this.id,
    title: title.present ? title.value : this.title,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    pinnedAt: pinnedAt.present ? pinnedAt.value : this.pinnedAt,
    pinOrder: pinOrder ?? this.pinOrder,
    muteUntilMs: muteUntilMs ?? this.muteUntilMs,
    muteUntilRead: muteUntilRead ?? this.muteUntilRead,
    archived: archived ?? this.archived,
    markedUnread: markedUnread ?? this.markedUnread,
    unreadCount: unreadCount ?? this.unreadCount,
    labelColor: labelColor.present ? labelColor.value : this.labelColor,
    folderId: folderId.present ? folderId.value : this.folderId,
    spaceId: spaceId ?? this.spaceId,
    burnerUsername: burnerUsername.present
        ? burnerUsername.value
        : this.burnerUsername,
    lastPreview: lastPreview ?? this.lastPreview,
    lastMessageAtMs: lastMessageAtMs ?? this.lastMessageAtMs,
    stateUpdatedAtMs: stateUpdatedAtMs ?? this.stateUpdatedAtMs,
    showDelivered: showDelivered.present
        ? showDelivered.value
        : this.showDelivered,
    showRead: showRead.present ? showRead.value : this.showRead,
    silentSend: silentSend ?? this.silentSend,
    forwardBlocked: forwardBlocked ?? this.forwardBlocked,
    shareLocalTime: shareLocalTime ?? this.shareLocalTime,
    theirUtcOffsetMin: theirUtcOffsetMin.present
        ? theirUtcOffsetMin.value
        : this.theirUtcOffsetMin,
    theirQuietStartMin: theirQuietStartMin.present
        ? theirQuietStartMin.value
        : this.theirQuietStartMin,
    theirQuietEndMin: theirQuietEndMin.present
        ? theirQuietEndMin.value
        : this.theirQuietEndMin,
  );
  Chat copyWithCompanion(ChatsCompanion data) {
    return Chat(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      pinnedAt: data.pinnedAt.present ? data.pinnedAt.value : this.pinnedAt,
      pinOrder: data.pinOrder.present ? data.pinOrder.value : this.pinOrder,
      muteUntilMs: data.muteUntilMs.present
          ? data.muteUntilMs.value
          : this.muteUntilMs,
      muteUntilRead: data.muteUntilRead.present
          ? data.muteUntilRead.value
          : this.muteUntilRead,
      archived: data.archived.present ? data.archived.value : this.archived,
      markedUnread: data.markedUnread.present
          ? data.markedUnread.value
          : this.markedUnread,
      unreadCount: data.unreadCount.present
          ? data.unreadCount.value
          : this.unreadCount,
      labelColor: data.labelColor.present
          ? data.labelColor.value
          : this.labelColor,
      folderId: data.folderId.present ? data.folderId.value : this.folderId,
      spaceId: data.spaceId.present ? data.spaceId.value : this.spaceId,
      burnerUsername: data.burnerUsername.present
          ? data.burnerUsername.value
          : this.burnerUsername,
      lastPreview: data.lastPreview.present
          ? data.lastPreview.value
          : this.lastPreview,
      lastMessageAtMs: data.lastMessageAtMs.present
          ? data.lastMessageAtMs.value
          : this.lastMessageAtMs,
      stateUpdatedAtMs: data.stateUpdatedAtMs.present
          ? data.stateUpdatedAtMs.value
          : this.stateUpdatedAtMs,
      showDelivered: data.showDelivered.present
          ? data.showDelivered.value
          : this.showDelivered,
      showRead: data.showRead.present ? data.showRead.value : this.showRead,
      silentSend: data.silentSend.present
          ? data.silentSend.value
          : this.silentSend,
      forwardBlocked: data.forwardBlocked.present
          ? data.forwardBlocked.value
          : this.forwardBlocked,
      shareLocalTime: data.shareLocalTime.present
          ? data.shareLocalTime.value
          : this.shareLocalTime,
      theirUtcOffsetMin: data.theirUtcOffsetMin.present
          ? data.theirUtcOffsetMin.value
          : this.theirUtcOffsetMin,
      theirQuietStartMin: data.theirQuietStartMin.present
          ? data.theirQuietStartMin.value
          : this.theirQuietStartMin,
      theirQuietEndMin: data.theirQuietEndMin.present
          ? data.theirQuietEndMin.value
          : this.theirQuietEndMin,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Chat(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('pinnedAt: $pinnedAt, ')
          ..write('pinOrder: $pinOrder, ')
          ..write('muteUntilMs: $muteUntilMs, ')
          ..write('muteUntilRead: $muteUntilRead, ')
          ..write('archived: $archived, ')
          ..write('markedUnread: $markedUnread, ')
          ..write('unreadCount: $unreadCount, ')
          ..write('labelColor: $labelColor, ')
          ..write('folderId: $folderId, ')
          ..write('spaceId: $spaceId, ')
          ..write('burnerUsername: $burnerUsername, ')
          ..write('lastPreview: $lastPreview, ')
          ..write('lastMessageAtMs: $lastMessageAtMs, ')
          ..write('stateUpdatedAtMs: $stateUpdatedAtMs, ')
          ..write('showDelivered: $showDelivered, ')
          ..write('showRead: $showRead, ')
          ..write('silentSend: $silentSend, ')
          ..write('forwardBlocked: $forwardBlocked, ')
          ..write('shareLocalTime: $shareLocalTime, ')
          ..write('theirUtcOffsetMin: $theirUtcOffsetMin, ')
          ..write('theirQuietStartMin: $theirQuietStartMin, ')
          ..write('theirQuietEndMin: $theirQuietEndMin')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    title,
    createdAt,
    updatedAt,
    pinnedAt,
    pinOrder,
    muteUntilMs,
    muteUntilRead,
    archived,
    markedUnread,
    unreadCount,
    labelColor,
    folderId,
    spaceId,
    burnerUsername,
    lastPreview,
    lastMessageAtMs,
    stateUpdatedAtMs,
    showDelivered,
    showRead,
    silentSend,
    forwardBlocked,
    shareLocalTime,
    theirUtcOffsetMin,
    theirQuietStartMin,
    theirQuietEndMin,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Chat &&
          other.id == this.id &&
          other.title == this.title &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.pinnedAt == this.pinnedAt &&
          other.pinOrder == this.pinOrder &&
          other.muteUntilMs == this.muteUntilMs &&
          other.muteUntilRead == this.muteUntilRead &&
          other.archived == this.archived &&
          other.markedUnread == this.markedUnread &&
          other.unreadCount == this.unreadCount &&
          other.labelColor == this.labelColor &&
          other.folderId == this.folderId &&
          other.spaceId == this.spaceId &&
          other.burnerUsername == this.burnerUsername &&
          other.lastPreview == this.lastPreview &&
          other.lastMessageAtMs == this.lastMessageAtMs &&
          other.stateUpdatedAtMs == this.stateUpdatedAtMs &&
          other.showDelivered == this.showDelivered &&
          other.showRead == this.showRead &&
          other.silentSend == this.silentSend &&
          other.forwardBlocked == this.forwardBlocked &&
          other.shareLocalTime == this.shareLocalTime &&
          other.theirUtcOffsetMin == this.theirUtcOffsetMin &&
          other.theirQuietStartMin == this.theirQuietStartMin &&
          other.theirQuietEndMin == this.theirQuietEndMin);
}

class ChatsCompanion extends UpdateCompanion<Chat> {
  final Value<String> id;
  final Value<String?> title;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> pinnedAt;
  final Value<int> pinOrder;
  final Value<int> muteUntilMs;
  final Value<bool> muteUntilRead;
  final Value<bool> archived;
  final Value<bool> markedUnread;
  final Value<int> unreadCount;
  final Value<String?> labelColor;
  final Value<String?> folderId;
  final Value<String> spaceId;
  final Value<String?> burnerUsername;
  final Value<String> lastPreview;
  final Value<int> lastMessageAtMs;
  final Value<int> stateUpdatedAtMs;
  final Value<bool?> showDelivered;
  final Value<bool?> showRead;
  final Value<bool> silentSend;
  final Value<bool> forwardBlocked;
  final Value<bool> shareLocalTime;
  final Value<int?> theirUtcOffsetMin;
  final Value<int?> theirQuietStartMin;
  final Value<int?> theirQuietEndMin;
  final Value<int> rowid;
  const ChatsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.pinnedAt = const Value.absent(),
    this.pinOrder = const Value.absent(),
    this.muteUntilMs = const Value.absent(),
    this.muteUntilRead = const Value.absent(),
    this.archived = const Value.absent(),
    this.markedUnread = const Value.absent(),
    this.unreadCount = const Value.absent(),
    this.labelColor = const Value.absent(),
    this.folderId = const Value.absent(),
    this.spaceId = const Value.absent(),
    this.burnerUsername = const Value.absent(),
    this.lastPreview = const Value.absent(),
    this.lastMessageAtMs = const Value.absent(),
    this.stateUpdatedAtMs = const Value.absent(),
    this.showDelivered = const Value.absent(),
    this.showRead = const Value.absent(),
    this.silentSend = const Value.absent(),
    this.forwardBlocked = const Value.absent(),
    this.shareLocalTime = const Value.absent(),
    this.theirUtcOffsetMin = const Value.absent(),
    this.theirQuietStartMin = const Value.absent(),
    this.theirQuietEndMin = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChatsCompanion.insert({
    required String id,
    this.title = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.pinnedAt = const Value.absent(),
    this.pinOrder = const Value.absent(),
    this.muteUntilMs = const Value.absent(),
    this.muteUntilRead = const Value.absent(),
    this.archived = const Value.absent(),
    this.markedUnread = const Value.absent(),
    this.unreadCount = const Value.absent(),
    this.labelColor = const Value.absent(),
    this.folderId = const Value.absent(),
    this.spaceId = const Value.absent(),
    this.burnerUsername = const Value.absent(),
    this.lastPreview = const Value.absent(),
    this.lastMessageAtMs = const Value.absent(),
    this.stateUpdatedAtMs = const Value.absent(),
    this.showDelivered = const Value.absent(),
    this.showRead = const Value.absent(),
    this.silentSend = const Value.absent(),
    this.forwardBlocked = const Value.absent(),
    this.shareLocalTime = const Value.absent(),
    this.theirUtcOffsetMin = const Value.absent(),
    this.theirQuietStartMin = const Value.absent(),
    this.theirQuietEndMin = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Chat> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? pinnedAt,
    Expression<int>? pinOrder,
    Expression<int>? muteUntilMs,
    Expression<bool>? muteUntilRead,
    Expression<bool>? archived,
    Expression<bool>? markedUnread,
    Expression<int>? unreadCount,
    Expression<String>? labelColor,
    Expression<String>? folderId,
    Expression<String>? spaceId,
    Expression<String>? burnerUsername,
    Expression<String>? lastPreview,
    Expression<int>? lastMessageAtMs,
    Expression<int>? stateUpdatedAtMs,
    Expression<bool>? showDelivered,
    Expression<bool>? showRead,
    Expression<bool>? silentSend,
    Expression<bool>? forwardBlocked,
    Expression<bool>? shareLocalTime,
    Expression<int>? theirUtcOffsetMin,
    Expression<int>? theirQuietStartMin,
    Expression<int>? theirQuietEndMin,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (pinnedAt != null) 'pinned_at': pinnedAt,
      if (pinOrder != null) 'pin_order': pinOrder,
      if (muteUntilMs != null) 'mute_until_ms': muteUntilMs,
      if (muteUntilRead != null) 'mute_until_read': muteUntilRead,
      if (archived != null) 'archived': archived,
      if (markedUnread != null) 'marked_unread': markedUnread,
      if (unreadCount != null) 'unread_count': unreadCount,
      if (labelColor != null) 'label_color': labelColor,
      if (folderId != null) 'folder_id': folderId,
      if (spaceId != null) 'space_id': spaceId,
      if (burnerUsername != null) 'burner_username': burnerUsername,
      if (lastPreview != null) 'last_preview': lastPreview,
      if (lastMessageAtMs != null) 'last_message_at_ms': lastMessageAtMs,
      if (stateUpdatedAtMs != null) 'state_updated_at_ms': stateUpdatedAtMs,
      if (showDelivered != null) 'show_delivered': showDelivered,
      if (showRead != null) 'show_read': showRead,
      if (silentSend != null) 'silent_send': silentSend,
      if (forwardBlocked != null) 'forward_blocked': forwardBlocked,
      if (shareLocalTime != null) 'share_local_time': shareLocalTime,
      if (theirUtcOffsetMin != null) 'their_utc_offset_min': theirUtcOffsetMin,
      if (theirQuietStartMin != null)
        'their_quiet_start_min': theirQuietStartMin,
      if (theirQuietEndMin != null) 'their_quiet_end_min': theirQuietEndMin,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChatsCompanion copyWith({
    Value<String>? id,
    Value<String?>? title,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? pinnedAt,
    Value<int>? pinOrder,
    Value<int>? muteUntilMs,
    Value<bool>? muteUntilRead,
    Value<bool>? archived,
    Value<bool>? markedUnread,
    Value<int>? unreadCount,
    Value<String?>? labelColor,
    Value<String?>? folderId,
    Value<String>? spaceId,
    Value<String?>? burnerUsername,
    Value<String>? lastPreview,
    Value<int>? lastMessageAtMs,
    Value<int>? stateUpdatedAtMs,
    Value<bool?>? showDelivered,
    Value<bool?>? showRead,
    Value<bool>? silentSend,
    Value<bool>? forwardBlocked,
    Value<bool>? shareLocalTime,
    Value<int?>? theirUtcOffsetMin,
    Value<int?>? theirQuietStartMin,
    Value<int?>? theirQuietEndMin,
    Value<int>? rowid,
  }) {
    return ChatsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      pinnedAt: pinnedAt ?? this.pinnedAt,
      pinOrder: pinOrder ?? this.pinOrder,
      muteUntilMs: muteUntilMs ?? this.muteUntilMs,
      muteUntilRead: muteUntilRead ?? this.muteUntilRead,
      archived: archived ?? this.archived,
      markedUnread: markedUnread ?? this.markedUnread,
      unreadCount: unreadCount ?? this.unreadCount,
      labelColor: labelColor ?? this.labelColor,
      folderId: folderId ?? this.folderId,
      spaceId: spaceId ?? this.spaceId,
      burnerUsername: burnerUsername ?? this.burnerUsername,
      lastPreview: lastPreview ?? this.lastPreview,
      lastMessageAtMs: lastMessageAtMs ?? this.lastMessageAtMs,
      stateUpdatedAtMs: stateUpdatedAtMs ?? this.stateUpdatedAtMs,
      showDelivered: showDelivered ?? this.showDelivered,
      showRead: showRead ?? this.showRead,
      silentSend: silentSend ?? this.silentSend,
      forwardBlocked: forwardBlocked ?? this.forwardBlocked,
      shareLocalTime: shareLocalTime ?? this.shareLocalTime,
      theirUtcOffsetMin: theirUtcOffsetMin ?? this.theirUtcOffsetMin,
      theirQuietStartMin: theirQuietStartMin ?? this.theirQuietStartMin,
      theirQuietEndMin: theirQuietEndMin ?? this.theirQuietEndMin,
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
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (pinnedAt.present) {
      map['pinned_at'] = Variable<int>(pinnedAt.value);
    }
    if (pinOrder.present) {
      map['pin_order'] = Variable<int>(pinOrder.value);
    }
    if (muteUntilMs.present) {
      map['mute_until_ms'] = Variable<int>(muteUntilMs.value);
    }
    if (muteUntilRead.present) {
      map['mute_until_read'] = Variable<bool>(muteUntilRead.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (markedUnread.present) {
      map['marked_unread'] = Variable<bool>(markedUnread.value);
    }
    if (unreadCount.present) {
      map['unread_count'] = Variable<int>(unreadCount.value);
    }
    if (labelColor.present) {
      map['label_color'] = Variable<String>(labelColor.value);
    }
    if (folderId.present) {
      map['folder_id'] = Variable<String>(folderId.value);
    }
    if (spaceId.present) {
      map['space_id'] = Variable<String>(spaceId.value);
    }
    if (burnerUsername.present) {
      map['burner_username'] = Variable<String>(burnerUsername.value);
    }
    if (lastPreview.present) {
      map['last_preview'] = Variable<String>(lastPreview.value);
    }
    if (lastMessageAtMs.present) {
      map['last_message_at_ms'] = Variable<int>(lastMessageAtMs.value);
    }
    if (stateUpdatedAtMs.present) {
      map['state_updated_at_ms'] = Variable<int>(stateUpdatedAtMs.value);
    }
    if (showDelivered.present) {
      map['show_delivered'] = Variable<bool>(showDelivered.value);
    }
    if (showRead.present) {
      map['show_read'] = Variable<bool>(showRead.value);
    }
    if (silentSend.present) {
      map['silent_send'] = Variable<bool>(silentSend.value);
    }
    if (forwardBlocked.present) {
      map['forward_blocked'] = Variable<bool>(forwardBlocked.value);
    }
    if (shareLocalTime.present) {
      map['share_local_time'] = Variable<bool>(shareLocalTime.value);
    }
    if (theirUtcOffsetMin.present) {
      map['their_utc_offset_min'] = Variable<int>(theirUtcOffsetMin.value);
    }
    if (theirQuietStartMin.present) {
      map['their_quiet_start_min'] = Variable<int>(theirQuietStartMin.value);
    }
    if (theirQuietEndMin.present) {
      map['their_quiet_end_min'] = Variable<int>(theirQuietEndMin.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChatsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('pinnedAt: $pinnedAt, ')
          ..write('pinOrder: $pinOrder, ')
          ..write('muteUntilMs: $muteUntilMs, ')
          ..write('muteUntilRead: $muteUntilRead, ')
          ..write('archived: $archived, ')
          ..write('markedUnread: $markedUnread, ')
          ..write('unreadCount: $unreadCount, ')
          ..write('labelColor: $labelColor, ')
          ..write('folderId: $folderId, ')
          ..write('spaceId: $spaceId, ')
          ..write('burnerUsername: $burnerUsername, ')
          ..write('lastPreview: $lastPreview, ')
          ..write('lastMessageAtMs: $lastMessageAtMs, ')
          ..write('stateUpdatedAtMs: $stateUpdatedAtMs, ')
          ..write('showDelivered: $showDelivered, ')
          ..write('showRead: $showRead, ')
          ..write('silentSend: $silentSend, ')
          ..write('forwardBlocked: $forwardBlocked, ')
          ..write('shareLocalTime: $shareLocalTime, ')
          ..write('theirUtcOffsetMin: $theirUtcOffsetMin, ')
          ..write('theirQuietStartMin: $theirQuietStartMin, ')
          ..write('theirQuietEndMin: $theirQuietEndMin, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MessagesTable extends Messages with TableInfo<$MessagesTable, Message> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chatIdMeta = const VerificationMeta('chatId');
  @override
  late final GeneratedColumn<String> chatId = GeneratedColumn<String>(
    'chat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES chats (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<Uint8List> payload = GeneratedColumn<Uint8List>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _directionMeta = const VerificationMeta(
    'direction',
  );
  @override
  late final GeneratedColumn<String> direction = GeneratedColumn<String>(
    'direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('outgoing'),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('text'),
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _editedAtMeta = const VerificationMeta(
    'editedAt',
  );
  @override
  late final GeneratedColumn<int> editedAt = GeneratedColumn<int>(
    'edited_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _replyToIdMeta = const VerificationMeta(
    'replyToId',
  );
  @override
  late final GeneratedColumn<String> replyToId = GeneratedColumn<String>(
    'reply_to_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _actorMeta = const VerificationMeta('actor');
  @override
  late final GeneratedColumn<String> actor = GeneratedColumn<String>(
    'actor',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('self'),
  );
  static const VerificationMeta _hiddenMeta = const VerificationMeta('hidden');
  @override
  late final GeneratedColumn<bool> hidden = GeneratedColumn<bool>(
    'hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _deliveredAtMeta = const VerificationMeta(
    'deliveredAt',
  );
  @override
  late final GeneratedColumn<int> deliveredAt = GeneratedColumn<int>(
    'delivered_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readAtMeta = const VerificationMeta('readAt');
  @override
  late final GeneratedColumn<int> readAt = GeneratedColumn<int>(
    'read_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quoteTextMeta = const VerificationMeta(
    'quoteText',
  );
  @override
  late final GeneratedColumn<String> quoteText = GeneratedColumn<String>(
    'quote_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quoteIdMeta = const VerificationMeta(
    'quoteId',
  );
  @override
  late final GeneratedColumn<String> quoteId = GeneratedColumn<String>(
    'quote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quoteChatIdMeta = const VerificationMeta(
    'quoteChatId',
  );
  @override
  late final GeneratedColumn<String> quoteChatId = GeneratedColumn<String>(
    'quote_chat_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _silentMeta = const VerificationMeta('silent');
  @override
  late final GeneratedColumn<bool> silent = GeneratedColumn<bool>(
    'silent',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("silent" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _opensAtMsMeta = const VerificationMeta(
    'opensAtMs',
  );
  @override
  late final GeneratedColumn<int> opensAtMs = GeneratedColumn<int>(
    'opens_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _forwardCountMeta = const VerificationMeta(
    'forwardCount',
  );
  @override
  late final GeneratedColumn<int> forwardCount = GeneratedColumn<int>(
    'forward_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _originHiddenMeta = const VerificationMeta(
    'originHidden',
  );
  @override
  late final GeneratedColumn<bool> originHidden = GeneratedColumn<bool>(
    'origin_hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("origin_hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    chatId,
    payload,
    state,
    createdAt,
    direction,
    kind,
    body,
    editedAt,
    replyToId,
    targetId,
    actor,
    hidden,
    deliveredAt,
    readAt,
    quoteText,
    quoteId,
    quoteChatId,
    silent,
    opensAtMs,
    forwardCount,
    originHidden,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'messages';
  @override
  VerificationContext validateIntegrity(
    Insertable<Message> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('chat_id')) {
      context.handle(
        _chatIdMeta,
        chatId.isAcceptableOrUnknown(data['chat_id']!, _chatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chatIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('direction')) {
      context.handle(
        _directionMeta,
        direction.isAcceptableOrUnknown(data['direction']!, _directionMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    }
    if (data.containsKey('edited_at')) {
      context.handle(
        _editedAtMeta,
        editedAt.isAcceptableOrUnknown(data['edited_at']!, _editedAtMeta),
      );
    }
    if (data.containsKey('reply_to_id')) {
      context.handle(
        _replyToIdMeta,
        replyToId.isAcceptableOrUnknown(data['reply_to_id']!, _replyToIdMeta),
      );
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    }
    if (data.containsKey('actor')) {
      context.handle(
        _actorMeta,
        actor.isAcceptableOrUnknown(data['actor']!, _actorMeta),
      );
    }
    if (data.containsKey('hidden')) {
      context.handle(
        _hiddenMeta,
        hidden.isAcceptableOrUnknown(data['hidden']!, _hiddenMeta),
      );
    }
    if (data.containsKey('delivered_at')) {
      context.handle(
        _deliveredAtMeta,
        deliveredAt.isAcceptableOrUnknown(
          data['delivered_at']!,
          _deliveredAtMeta,
        ),
      );
    }
    if (data.containsKey('read_at')) {
      context.handle(
        _readAtMeta,
        readAt.isAcceptableOrUnknown(data['read_at']!, _readAtMeta),
      );
    }
    if (data.containsKey('quote_text')) {
      context.handle(
        _quoteTextMeta,
        quoteText.isAcceptableOrUnknown(data['quote_text']!, _quoteTextMeta),
      );
    }
    if (data.containsKey('quote_id')) {
      context.handle(
        _quoteIdMeta,
        quoteId.isAcceptableOrUnknown(data['quote_id']!, _quoteIdMeta),
      );
    }
    if (data.containsKey('quote_chat_id')) {
      context.handle(
        _quoteChatIdMeta,
        quoteChatId.isAcceptableOrUnknown(
          data['quote_chat_id']!,
          _quoteChatIdMeta,
        ),
      );
    }
    if (data.containsKey('silent')) {
      context.handle(
        _silentMeta,
        silent.isAcceptableOrUnknown(data['silent']!, _silentMeta),
      );
    }
    if (data.containsKey('opens_at_ms')) {
      context.handle(
        _opensAtMsMeta,
        opensAtMs.isAcceptableOrUnknown(data['opens_at_ms']!, _opensAtMsMeta),
      );
    }
    if (data.containsKey('forward_count')) {
      context.handle(
        _forwardCountMeta,
        forwardCount.isAcceptableOrUnknown(
          data['forward_count']!,
          _forwardCountMeta,
        ),
      );
    }
    if (data.containsKey('origin_hidden')) {
      context.handle(
        _originHiddenMeta,
        originHidden.isAcceptableOrUnknown(
          data['origin_hidden']!,
          _originHiddenMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Message map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Message(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      chatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chat_id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}payload'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      direction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}direction'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      editedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}edited_at'],
      ),
      replyToId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reply_to_id'],
      ),
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      ),
      actor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}actor'],
      )!,
      hidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hidden'],
      )!,
      deliveredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}delivered_at'],
      ),
      readAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}read_at'],
      ),
      quoteText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quote_text'],
      ),
      quoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quote_id'],
      ),
      quoteChatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quote_chat_id'],
      ),
      silent: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}silent'],
      )!,
      opensAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opens_at_ms'],
      ),
      forwardCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}forward_count'],
      )!,
      originHidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}origin_hidden'],
      )!,
    );
  }

  @override
  $MessagesTable createAlias(String alias) {
    return $MessagesTable(attachedDatabase, alias);
  }
}

class Message extends DataClass implements Insertable<Message> {
  final String id;
  final String chatId;
  final Uint8List payload;
  final String state;
  final int createdAt;
  final String direction;
  final String kind;
  final String body;
  final int? editedAt;
  final String? replyToId;
  final String? targetId;
  final String actor;
  final bool hidden;
  final int? deliveredAt;
  final int? readAt;
  final String? quoteText;
  final String? quoteId;
  final String? quoteChatId;
  final bool silent;
  final int? opensAtMs;
  final int forwardCount;
  final bool originHidden;
  const Message({
    required this.id,
    required this.chatId,
    required this.payload,
    required this.state,
    required this.createdAt,
    required this.direction,
    required this.kind,
    required this.body,
    this.editedAt,
    this.replyToId,
    this.targetId,
    required this.actor,
    required this.hidden,
    this.deliveredAt,
    this.readAt,
    this.quoteText,
    this.quoteId,
    this.quoteChatId,
    required this.silent,
    this.opensAtMs,
    required this.forwardCount,
    required this.originHidden,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['chat_id'] = Variable<String>(chatId);
    map['payload'] = Variable<Uint8List>(payload);
    map['state'] = Variable<String>(state);
    map['created_at'] = Variable<int>(createdAt);
    map['direction'] = Variable<String>(direction);
    map['kind'] = Variable<String>(kind);
    map['body'] = Variable<String>(body);
    if (!nullToAbsent || editedAt != null) {
      map['edited_at'] = Variable<int>(editedAt);
    }
    if (!nullToAbsent || replyToId != null) {
      map['reply_to_id'] = Variable<String>(replyToId);
    }
    if (!nullToAbsent || targetId != null) {
      map['target_id'] = Variable<String>(targetId);
    }
    map['actor'] = Variable<String>(actor);
    map['hidden'] = Variable<bool>(hidden);
    if (!nullToAbsent || deliveredAt != null) {
      map['delivered_at'] = Variable<int>(deliveredAt);
    }
    if (!nullToAbsent || readAt != null) {
      map['read_at'] = Variable<int>(readAt);
    }
    if (!nullToAbsent || quoteText != null) {
      map['quote_text'] = Variable<String>(quoteText);
    }
    if (!nullToAbsent || quoteId != null) {
      map['quote_id'] = Variable<String>(quoteId);
    }
    if (!nullToAbsent || quoteChatId != null) {
      map['quote_chat_id'] = Variable<String>(quoteChatId);
    }
    map['silent'] = Variable<bool>(silent);
    if (!nullToAbsent || opensAtMs != null) {
      map['opens_at_ms'] = Variable<int>(opensAtMs);
    }
    map['forward_count'] = Variable<int>(forwardCount);
    map['origin_hidden'] = Variable<bool>(originHidden);
    return map;
  }

  MessagesCompanion toCompanion(bool nullToAbsent) {
    return MessagesCompanion(
      id: Value(id),
      chatId: Value(chatId),
      payload: Value(payload),
      state: Value(state),
      createdAt: Value(createdAt),
      direction: Value(direction),
      kind: Value(kind),
      body: Value(body),
      editedAt: editedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(editedAt),
      replyToId: replyToId == null && nullToAbsent
          ? const Value.absent()
          : Value(replyToId),
      targetId: targetId == null && nullToAbsent
          ? const Value.absent()
          : Value(targetId),
      actor: Value(actor),
      hidden: Value(hidden),
      deliveredAt: deliveredAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deliveredAt),
      readAt: readAt == null && nullToAbsent
          ? const Value.absent()
          : Value(readAt),
      quoteText: quoteText == null && nullToAbsent
          ? const Value.absent()
          : Value(quoteText),
      quoteId: quoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(quoteId),
      quoteChatId: quoteChatId == null && nullToAbsent
          ? const Value.absent()
          : Value(quoteChatId),
      silent: Value(silent),
      opensAtMs: opensAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(opensAtMs),
      forwardCount: Value(forwardCount),
      originHidden: Value(originHidden),
    );
  }

  factory Message.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Message(
      id: serializer.fromJson<String>(json['id']),
      chatId: serializer.fromJson<String>(json['chatId']),
      payload: serializer.fromJson<Uint8List>(json['payload']),
      state: serializer.fromJson<String>(json['state']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      direction: serializer.fromJson<String>(json['direction']),
      kind: serializer.fromJson<String>(json['kind']),
      body: serializer.fromJson<String>(json['body']),
      editedAt: serializer.fromJson<int?>(json['editedAt']),
      replyToId: serializer.fromJson<String?>(json['replyToId']),
      targetId: serializer.fromJson<String?>(json['targetId']),
      actor: serializer.fromJson<String>(json['actor']),
      hidden: serializer.fromJson<bool>(json['hidden']),
      deliveredAt: serializer.fromJson<int?>(json['deliveredAt']),
      readAt: serializer.fromJson<int?>(json['readAt']),
      quoteText: serializer.fromJson<String?>(json['quoteText']),
      quoteId: serializer.fromJson<String?>(json['quoteId']),
      quoteChatId: serializer.fromJson<String?>(json['quoteChatId']),
      silent: serializer.fromJson<bool>(json['silent']),
      opensAtMs: serializer.fromJson<int?>(json['opensAtMs']),
      forwardCount: serializer.fromJson<int>(json['forwardCount']),
      originHidden: serializer.fromJson<bool>(json['originHidden']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'chatId': serializer.toJson<String>(chatId),
      'payload': serializer.toJson<Uint8List>(payload),
      'state': serializer.toJson<String>(state),
      'createdAt': serializer.toJson<int>(createdAt),
      'direction': serializer.toJson<String>(direction),
      'kind': serializer.toJson<String>(kind),
      'body': serializer.toJson<String>(body),
      'editedAt': serializer.toJson<int?>(editedAt),
      'replyToId': serializer.toJson<String?>(replyToId),
      'targetId': serializer.toJson<String?>(targetId),
      'actor': serializer.toJson<String>(actor),
      'hidden': serializer.toJson<bool>(hidden),
      'deliveredAt': serializer.toJson<int?>(deliveredAt),
      'readAt': serializer.toJson<int?>(readAt),
      'quoteText': serializer.toJson<String?>(quoteText),
      'quoteId': serializer.toJson<String?>(quoteId),
      'quoteChatId': serializer.toJson<String?>(quoteChatId),
      'silent': serializer.toJson<bool>(silent),
      'opensAtMs': serializer.toJson<int?>(opensAtMs),
      'forwardCount': serializer.toJson<int>(forwardCount),
      'originHidden': serializer.toJson<bool>(originHidden),
    };
  }

  Message copyWith({
    String? id,
    String? chatId,
    Uint8List? payload,
    String? state,
    int? createdAt,
    String? direction,
    String? kind,
    String? body,
    Value<int?> editedAt = const Value.absent(),
    Value<String?> replyToId = const Value.absent(),
    Value<String?> targetId = const Value.absent(),
    String? actor,
    bool? hidden,
    Value<int?> deliveredAt = const Value.absent(),
    Value<int?> readAt = const Value.absent(),
    Value<String?> quoteText = const Value.absent(),
    Value<String?> quoteId = const Value.absent(),
    Value<String?> quoteChatId = const Value.absent(),
    bool? silent,
    Value<int?> opensAtMs = const Value.absent(),
    int? forwardCount,
    bool? originHidden,
  }) => Message(
    id: id ?? this.id,
    chatId: chatId ?? this.chatId,
    payload: payload ?? this.payload,
    state: state ?? this.state,
    createdAt: createdAt ?? this.createdAt,
    direction: direction ?? this.direction,
    kind: kind ?? this.kind,
    body: body ?? this.body,
    editedAt: editedAt.present ? editedAt.value : this.editedAt,
    replyToId: replyToId.present ? replyToId.value : this.replyToId,
    targetId: targetId.present ? targetId.value : this.targetId,
    actor: actor ?? this.actor,
    hidden: hidden ?? this.hidden,
    deliveredAt: deliveredAt.present ? deliveredAt.value : this.deliveredAt,
    readAt: readAt.present ? readAt.value : this.readAt,
    quoteText: quoteText.present ? quoteText.value : this.quoteText,
    quoteId: quoteId.present ? quoteId.value : this.quoteId,
    quoteChatId: quoteChatId.present ? quoteChatId.value : this.quoteChatId,
    silent: silent ?? this.silent,
    opensAtMs: opensAtMs.present ? opensAtMs.value : this.opensAtMs,
    forwardCount: forwardCount ?? this.forwardCount,
    originHidden: originHidden ?? this.originHidden,
  );
  Message copyWithCompanion(MessagesCompanion data) {
    return Message(
      id: data.id.present ? data.id.value : this.id,
      chatId: data.chatId.present ? data.chatId.value : this.chatId,
      payload: data.payload.present ? data.payload.value : this.payload,
      state: data.state.present ? data.state.value : this.state,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      direction: data.direction.present ? data.direction.value : this.direction,
      kind: data.kind.present ? data.kind.value : this.kind,
      body: data.body.present ? data.body.value : this.body,
      editedAt: data.editedAt.present ? data.editedAt.value : this.editedAt,
      replyToId: data.replyToId.present ? data.replyToId.value : this.replyToId,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      actor: data.actor.present ? data.actor.value : this.actor,
      hidden: data.hidden.present ? data.hidden.value : this.hidden,
      deliveredAt: data.deliveredAt.present
          ? data.deliveredAt.value
          : this.deliveredAt,
      readAt: data.readAt.present ? data.readAt.value : this.readAt,
      quoteText: data.quoteText.present ? data.quoteText.value : this.quoteText,
      quoteId: data.quoteId.present ? data.quoteId.value : this.quoteId,
      quoteChatId: data.quoteChatId.present
          ? data.quoteChatId.value
          : this.quoteChatId,
      silent: data.silent.present ? data.silent.value : this.silent,
      opensAtMs: data.opensAtMs.present ? data.opensAtMs.value : this.opensAtMs,
      forwardCount: data.forwardCount.present
          ? data.forwardCount.value
          : this.forwardCount,
      originHidden: data.originHidden.present
          ? data.originHidden.value
          : this.originHidden,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Message(')
          ..write('id: $id, ')
          ..write('chatId: $chatId, ')
          ..write('payload: $payload, ')
          ..write('state: $state, ')
          ..write('createdAt: $createdAt, ')
          ..write('direction: $direction, ')
          ..write('kind: $kind, ')
          ..write('body: $body, ')
          ..write('editedAt: $editedAt, ')
          ..write('replyToId: $replyToId, ')
          ..write('targetId: $targetId, ')
          ..write('actor: $actor, ')
          ..write('hidden: $hidden, ')
          ..write('deliveredAt: $deliveredAt, ')
          ..write('readAt: $readAt, ')
          ..write('quoteText: $quoteText, ')
          ..write('quoteId: $quoteId, ')
          ..write('quoteChatId: $quoteChatId, ')
          ..write('silent: $silent, ')
          ..write('opensAtMs: $opensAtMs, ')
          ..write('forwardCount: $forwardCount, ')
          ..write('originHidden: $originHidden')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    chatId,
    $driftBlobEquality.hash(payload),
    state,
    createdAt,
    direction,
    kind,
    body,
    editedAt,
    replyToId,
    targetId,
    actor,
    hidden,
    deliveredAt,
    readAt,
    quoteText,
    quoteId,
    quoteChatId,
    silent,
    opensAtMs,
    forwardCount,
    originHidden,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Message &&
          other.id == this.id &&
          other.chatId == this.chatId &&
          $driftBlobEquality.equals(other.payload, this.payload) &&
          other.state == this.state &&
          other.createdAt == this.createdAt &&
          other.direction == this.direction &&
          other.kind == this.kind &&
          other.body == this.body &&
          other.editedAt == this.editedAt &&
          other.replyToId == this.replyToId &&
          other.targetId == this.targetId &&
          other.actor == this.actor &&
          other.hidden == this.hidden &&
          other.deliveredAt == this.deliveredAt &&
          other.readAt == this.readAt &&
          other.quoteText == this.quoteText &&
          other.quoteId == this.quoteId &&
          other.quoteChatId == this.quoteChatId &&
          other.silent == this.silent &&
          other.opensAtMs == this.opensAtMs &&
          other.forwardCount == this.forwardCount &&
          other.originHidden == this.originHidden);
}

class MessagesCompanion extends UpdateCompanion<Message> {
  final Value<String> id;
  final Value<String> chatId;
  final Value<Uint8List> payload;
  final Value<String> state;
  final Value<int> createdAt;
  final Value<String> direction;
  final Value<String> kind;
  final Value<String> body;
  final Value<int?> editedAt;
  final Value<String?> replyToId;
  final Value<String?> targetId;
  final Value<String> actor;
  final Value<bool> hidden;
  final Value<int?> deliveredAt;
  final Value<int?> readAt;
  final Value<String?> quoteText;
  final Value<String?> quoteId;
  final Value<String?> quoteChatId;
  final Value<bool> silent;
  final Value<int?> opensAtMs;
  final Value<int> forwardCount;
  final Value<bool> originHidden;
  final Value<int> rowid;
  const MessagesCompanion({
    this.id = const Value.absent(),
    this.chatId = const Value.absent(),
    this.payload = const Value.absent(),
    this.state = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.direction = const Value.absent(),
    this.kind = const Value.absent(),
    this.body = const Value.absent(),
    this.editedAt = const Value.absent(),
    this.replyToId = const Value.absent(),
    this.targetId = const Value.absent(),
    this.actor = const Value.absent(),
    this.hidden = const Value.absent(),
    this.deliveredAt = const Value.absent(),
    this.readAt = const Value.absent(),
    this.quoteText = const Value.absent(),
    this.quoteId = const Value.absent(),
    this.quoteChatId = const Value.absent(),
    this.silent = const Value.absent(),
    this.opensAtMs = const Value.absent(),
    this.forwardCount = const Value.absent(),
    this.originHidden = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MessagesCompanion.insert({
    required String id,
    required String chatId,
    required Uint8List payload,
    required String state,
    required int createdAt,
    this.direction = const Value.absent(),
    this.kind = const Value.absent(),
    this.body = const Value.absent(),
    this.editedAt = const Value.absent(),
    this.replyToId = const Value.absent(),
    this.targetId = const Value.absent(),
    this.actor = const Value.absent(),
    this.hidden = const Value.absent(),
    this.deliveredAt = const Value.absent(),
    this.readAt = const Value.absent(),
    this.quoteText = const Value.absent(),
    this.quoteId = const Value.absent(),
    this.quoteChatId = const Value.absent(),
    this.silent = const Value.absent(),
    this.opensAtMs = const Value.absent(),
    this.forwardCount = const Value.absent(),
    this.originHidden = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       chatId = Value(chatId),
       payload = Value(payload),
       state = Value(state),
       createdAt = Value(createdAt);
  static Insertable<Message> custom({
    Expression<String>? id,
    Expression<String>? chatId,
    Expression<Uint8List>? payload,
    Expression<String>? state,
    Expression<int>? createdAt,
    Expression<String>? direction,
    Expression<String>? kind,
    Expression<String>? body,
    Expression<int>? editedAt,
    Expression<String>? replyToId,
    Expression<String>? targetId,
    Expression<String>? actor,
    Expression<bool>? hidden,
    Expression<int>? deliveredAt,
    Expression<int>? readAt,
    Expression<String>? quoteText,
    Expression<String>? quoteId,
    Expression<String>? quoteChatId,
    Expression<bool>? silent,
    Expression<int>? opensAtMs,
    Expression<int>? forwardCount,
    Expression<bool>? originHidden,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (chatId != null) 'chat_id': chatId,
      if (payload != null) 'payload': payload,
      if (state != null) 'state': state,
      if (createdAt != null) 'created_at': createdAt,
      if (direction != null) 'direction': direction,
      if (kind != null) 'kind': kind,
      if (body != null) 'body': body,
      if (editedAt != null) 'edited_at': editedAt,
      if (replyToId != null) 'reply_to_id': replyToId,
      if (targetId != null) 'target_id': targetId,
      if (actor != null) 'actor': actor,
      if (hidden != null) 'hidden': hidden,
      if (deliveredAt != null) 'delivered_at': deliveredAt,
      if (readAt != null) 'read_at': readAt,
      if (quoteText != null) 'quote_text': quoteText,
      if (quoteId != null) 'quote_id': quoteId,
      if (quoteChatId != null) 'quote_chat_id': quoteChatId,
      if (silent != null) 'silent': silent,
      if (opensAtMs != null) 'opens_at_ms': opensAtMs,
      if (forwardCount != null) 'forward_count': forwardCount,
      if (originHidden != null) 'origin_hidden': originHidden,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MessagesCompanion copyWith({
    Value<String>? id,
    Value<String>? chatId,
    Value<Uint8List>? payload,
    Value<String>? state,
    Value<int>? createdAt,
    Value<String>? direction,
    Value<String>? kind,
    Value<String>? body,
    Value<int?>? editedAt,
    Value<String?>? replyToId,
    Value<String?>? targetId,
    Value<String>? actor,
    Value<bool>? hidden,
    Value<int?>? deliveredAt,
    Value<int?>? readAt,
    Value<String?>? quoteText,
    Value<String?>? quoteId,
    Value<String?>? quoteChatId,
    Value<bool>? silent,
    Value<int?>? opensAtMs,
    Value<int>? forwardCount,
    Value<bool>? originHidden,
    Value<int>? rowid,
  }) {
    return MessagesCompanion(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      payload: payload ?? this.payload,
      state: state ?? this.state,
      createdAt: createdAt ?? this.createdAt,
      direction: direction ?? this.direction,
      kind: kind ?? this.kind,
      body: body ?? this.body,
      editedAt: editedAt ?? this.editedAt,
      replyToId: replyToId ?? this.replyToId,
      targetId: targetId ?? this.targetId,
      actor: actor ?? this.actor,
      hidden: hidden ?? this.hidden,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      readAt: readAt ?? this.readAt,
      quoteText: quoteText ?? this.quoteText,
      quoteId: quoteId ?? this.quoteId,
      quoteChatId: quoteChatId ?? this.quoteChatId,
      silent: silent ?? this.silent,
      opensAtMs: opensAtMs ?? this.opensAtMs,
      forwardCount: forwardCount ?? this.forwardCount,
      originHidden: originHidden ?? this.originHidden,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (chatId.present) {
      map['chat_id'] = Variable<String>(chatId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<Uint8List>(payload.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(direction.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (editedAt.present) {
      map['edited_at'] = Variable<int>(editedAt.value);
    }
    if (replyToId.present) {
      map['reply_to_id'] = Variable<String>(replyToId.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (actor.present) {
      map['actor'] = Variable<String>(actor.value);
    }
    if (hidden.present) {
      map['hidden'] = Variable<bool>(hidden.value);
    }
    if (deliveredAt.present) {
      map['delivered_at'] = Variable<int>(deliveredAt.value);
    }
    if (readAt.present) {
      map['read_at'] = Variable<int>(readAt.value);
    }
    if (quoteText.present) {
      map['quote_text'] = Variable<String>(quoteText.value);
    }
    if (quoteId.present) {
      map['quote_id'] = Variable<String>(quoteId.value);
    }
    if (quoteChatId.present) {
      map['quote_chat_id'] = Variable<String>(quoteChatId.value);
    }
    if (silent.present) {
      map['silent'] = Variable<bool>(silent.value);
    }
    if (opensAtMs.present) {
      map['opens_at_ms'] = Variable<int>(opensAtMs.value);
    }
    if (forwardCount.present) {
      map['forward_count'] = Variable<int>(forwardCount.value);
    }
    if (originHidden.present) {
      map['origin_hidden'] = Variable<bool>(originHidden.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessagesCompanion(')
          ..write('id: $id, ')
          ..write('chatId: $chatId, ')
          ..write('payload: $payload, ')
          ..write('state: $state, ')
          ..write('createdAt: $createdAt, ')
          ..write('direction: $direction, ')
          ..write('kind: $kind, ')
          ..write('body: $body, ')
          ..write('editedAt: $editedAt, ')
          ..write('replyToId: $replyToId, ')
          ..write('targetId: $targetId, ')
          ..write('actor: $actor, ')
          ..write('hidden: $hidden, ')
          ..write('deliveredAt: $deliveredAt, ')
          ..write('readAt: $readAt, ')
          ..write('quoteText: $quoteText, ')
          ..write('quoteId: $quoteId, ')
          ..write('quoteChatId: $quoteChatId, ')
          ..write('silent: $silent, ')
          ..write('opensAtMs: $opensAtMs, ')
          ..write('forwardCount: $forwardCount, ')
          ..write('originHidden: $originHidden, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxEntriesTable extends OutboxEntries
    with TableInfo<$OutboxEntriesTable, OutboxEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES messages (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _chatIdMeta = const VerificationMeta('chatId');
  @override
  late final GeneratedColumn<String> chatId = GeneratedColumn<String>(
    'chat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<Uint8List> payload = GeneratedColumn<Uint8List>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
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
  late final GeneratedColumn<int> nextAttemptAt = GeneratedColumn<int>(
    'next_attempt_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _wifiOnlyMeta = const VerificationMeta(
    'wifiOnly',
  );
  @override
  late final GeneratedColumn<bool> wifiOnly = GeneratedColumn<bool>(
    'wifi_only',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("wifi_only" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isLargeMeta = const VerificationMeta(
    'isLarge',
  );
  @override
  late final GeneratedColumn<bool> isLarge = GeneratedColumn<bool>(
    'is_large',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_large" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    messageId,
    chatId,
    payload,
    attempts,
    nextAttemptAt,
    createdAt,
    sortOrder,
    wifiOnly,
    isLarge,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_messageIdMeta);
    }
    if (data.containsKey('chat_id')) {
      context.handle(
        _chatIdMeta,
        chatId.isAcceptableOrUnknown(data['chat_id']!, _chatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chatIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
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
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('wifi_only')) {
      context.handle(
        _wifiOnlyMeta,
        wifiOnly.isAcceptableOrUnknown(data['wifi_only']!, _wifiOnlyMeta),
      );
    }
    if (data.containsKey('is_large')) {
      context.handle(
        _isLargeMeta,
        isLarge.isAcceptableOrUnknown(data['is_large']!, _isLargeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {messageId};
  @override
  OutboxEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxEntry(
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      )!,
      chatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chat_id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}payload'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      nextAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_attempt_at'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      wifiOnly: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}wifi_only'],
      )!,
      isLarge: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_large'],
      )!,
    );
  }

  @override
  $OutboxEntriesTable createAlias(String alias) {
    return $OutboxEntriesTable(attachedDatabase, alias);
  }
}

class OutboxEntry extends DataClass implements Insertable<OutboxEntry> {
  final String messageId;
  final String chatId;
  final Uint8List payload;
  final int attempts;
  final int nextAttemptAt;
  final int createdAt;
  final int sortOrder;
  final bool wifiOnly;
  final bool isLarge;
  const OutboxEntry({
    required this.messageId,
    required this.chatId,
    required this.payload,
    required this.attempts,
    required this.nextAttemptAt,
    required this.createdAt,
    required this.sortOrder,
    required this.wifiOnly,
    required this.isLarge,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['message_id'] = Variable<String>(messageId);
    map['chat_id'] = Variable<String>(chatId);
    map['payload'] = Variable<Uint8List>(payload);
    map['attempts'] = Variable<int>(attempts);
    map['next_attempt_at'] = Variable<int>(nextAttemptAt);
    map['created_at'] = Variable<int>(createdAt);
    map['sort_order'] = Variable<int>(sortOrder);
    map['wifi_only'] = Variable<bool>(wifiOnly);
    map['is_large'] = Variable<bool>(isLarge);
    return map;
  }

  OutboxEntriesCompanion toCompanion(bool nullToAbsent) {
    return OutboxEntriesCompanion(
      messageId: Value(messageId),
      chatId: Value(chatId),
      payload: Value(payload),
      attempts: Value(attempts),
      nextAttemptAt: Value(nextAttemptAt),
      createdAt: Value(createdAt),
      sortOrder: Value(sortOrder),
      wifiOnly: Value(wifiOnly),
      isLarge: Value(isLarge),
    );
  }

  factory OutboxEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxEntry(
      messageId: serializer.fromJson<String>(json['messageId']),
      chatId: serializer.fromJson<String>(json['chatId']),
      payload: serializer.fromJson<Uint8List>(json['payload']),
      attempts: serializer.fromJson<int>(json['attempts']),
      nextAttemptAt: serializer.fromJson<int>(json['nextAttemptAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      wifiOnly: serializer.fromJson<bool>(json['wifiOnly']),
      isLarge: serializer.fromJson<bool>(json['isLarge']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'messageId': serializer.toJson<String>(messageId),
      'chatId': serializer.toJson<String>(chatId),
      'payload': serializer.toJson<Uint8List>(payload),
      'attempts': serializer.toJson<int>(attempts),
      'nextAttemptAt': serializer.toJson<int>(nextAttemptAt),
      'createdAt': serializer.toJson<int>(createdAt),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'wifiOnly': serializer.toJson<bool>(wifiOnly),
      'isLarge': serializer.toJson<bool>(isLarge),
    };
  }

  OutboxEntry copyWith({
    String? messageId,
    String? chatId,
    Uint8List? payload,
    int? attempts,
    int? nextAttemptAt,
    int? createdAt,
    int? sortOrder,
    bool? wifiOnly,
    bool? isLarge,
  }) => OutboxEntry(
    messageId: messageId ?? this.messageId,
    chatId: chatId ?? this.chatId,
    payload: payload ?? this.payload,
    attempts: attempts ?? this.attempts,
    nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
    createdAt: createdAt ?? this.createdAt,
    sortOrder: sortOrder ?? this.sortOrder,
    wifiOnly: wifiOnly ?? this.wifiOnly,
    isLarge: isLarge ?? this.isLarge,
  );
  OutboxEntry copyWithCompanion(OutboxEntriesCompanion data) {
    return OutboxEntry(
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      chatId: data.chatId.present ? data.chatId.value : this.chatId,
      payload: data.payload.present ? data.payload.value : this.payload,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      nextAttemptAt: data.nextAttemptAt.present
          ? data.nextAttemptAt.value
          : this.nextAttemptAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      wifiOnly: data.wifiOnly.present ? data.wifiOnly.value : this.wifiOnly,
      isLarge: data.isLarge.present ? data.isLarge.value : this.isLarge,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxEntry(')
          ..write('messageId: $messageId, ')
          ..write('chatId: $chatId, ')
          ..write('payload: $payload, ')
          ..write('attempts: $attempts, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('wifiOnly: $wifiOnly, ')
          ..write('isLarge: $isLarge')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    messageId,
    chatId,
    $driftBlobEquality.hash(payload),
    attempts,
    nextAttemptAt,
    createdAt,
    sortOrder,
    wifiOnly,
    isLarge,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxEntry &&
          other.messageId == this.messageId &&
          other.chatId == this.chatId &&
          $driftBlobEquality.equals(other.payload, this.payload) &&
          other.attempts == this.attempts &&
          other.nextAttemptAt == this.nextAttemptAt &&
          other.createdAt == this.createdAt &&
          other.sortOrder == this.sortOrder &&
          other.wifiOnly == this.wifiOnly &&
          other.isLarge == this.isLarge);
}

class OutboxEntriesCompanion extends UpdateCompanion<OutboxEntry> {
  final Value<String> messageId;
  final Value<String> chatId;
  final Value<Uint8List> payload;
  final Value<int> attempts;
  final Value<int> nextAttemptAt;
  final Value<int> createdAt;
  final Value<int> sortOrder;
  final Value<bool> wifiOnly;
  final Value<bool> isLarge;
  final Value<int> rowid;
  const OutboxEntriesCompanion({
    this.messageId = const Value.absent(),
    this.chatId = const Value.absent(),
    this.payload = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.wifiOnly = const Value.absent(),
    this.isLarge = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutboxEntriesCompanion.insert({
    required String messageId,
    required String chatId,
    required Uint8List payload,
    this.attempts = const Value.absent(),
    required int nextAttemptAt,
    required int createdAt,
    this.sortOrder = const Value.absent(),
    this.wifiOnly = const Value.absent(),
    this.isLarge = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : messageId = Value(messageId),
       chatId = Value(chatId),
       payload = Value(payload),
       nextAttemptAt = Value(nextAttemptAt),
       createdAt = Value(createdAt);
  static Insertable<OutboxEntry> custom({
    Expression<String>? messageId,
    Expression<String>? chatId,
    Expression<Uint8List>? payload,
    Expression<int>? attempts,
    Expression<int>? nextAttemptAt,
    Expression<int>? createdAt,
    Expression<int>? sortOrder,
    Expression<bool>? wifiOnly,
    Expression<bool>? isLarge,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (messageId != null) 'message_id': messageId,
      if (chatId != null) 'chat_id': chatId,
      if (payload != null) 'payload': payload,
      if (attempts != null) 'attempts': attempts,
      if (nextAttemptAt != null) 'next_attempt_at': nextAttemptAt,
      if (createdAt != null) 'created_at': createdAt,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (wifiOnly != null) 'wifi_only': wifiOnly,
      if (isLarge != null) 'is_large': isLarge,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutboxEntriesCompanion copyWith({
    Value<String>? messageId,
    Value<String>? chatId,
    Value<Uint8List>? payload,
    Value<int>? attempts,
    Value<int>? nextAttemptAt,
    Value<int>? createdAt,
    Value<int>? sortOrder,
    Value<bool>? wifiOnly,
    Value<bool>? isLarge,
    Value<int>? rowid,
  }) {
    return OutboxEntriesCompanion(
      messageId: messageId ?? this.messageId,
      chatId: chatId ?? this.chatId,
      payload: payload ?? this.payload,
      attempts: attempts ?? this.attempts,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
      createdAt: createdAt ?? this.createdAt,
      sortOrder: sortOrder ?? this.sortOrder,
      wifiOnly: wifiOnly ?? this.wifiOnly,
      isLarge: isLarge ?? this.isLarge,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (chatId.present) {
      map['chat_id'] = Variable<String>(chatId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<Uint8List>(payload.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (nextAttemptAt.present) {
      map['next_attempt_at'] = Variable<int>(nextAttemptAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (wifiOnly.present) {
      map['wifi_only'] = Variable<bool>(wifiOnly.value);
    }
    if (isLarge.present) {
      map['is_large'] = Variable<bool>(isLarge.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxEntriesCompanion(')
          ..write('messageId: $messageId, ')
          ..write('chatId: $chatId, ')
          ..write('payload: $payload, ')
          ..write('attempts: $attempts, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('wifiOnly: $wifiOnly, ')
          ..write('isLarge: $isLarge, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SecurityAlertsTable extends SecurityAlerts
    with TableInfo<$SecurityAlertsTable, SecurityAlert> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SecurityAlertsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _alertIdMeta = const VerificationMeta(
    'alertId',
  );
  @override
  late final GeneratedColumn<String> alertId = GeneratedColumn<String>(
    'alert_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _severityMeta = const VerificationMeta(
    'severity',
  );
  @override
  late final GeneratedColumn<String> severity = GeneratedColumn<String>(
    'severity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleKeyMeta = const VerificationMeta(
    'titleKey',
  );
  @override
  late final GeneratedColumn<String> titleKey = GeneratedColumn<String>(
    'title_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyKeyMeta = const VerificationMeta(
    'bodyKey',
  );
  @override
  late final GeneratedColumn<String> bodyKey = GeneratedColumn<String>(
    'body_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detailJsonMeta = const VerificationMeta(
    'detailJson',
  );
  @override
  late final GeneratedColumn<String> detailJson = GeneratedColumn<String>(
    'detail_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _acknowledgedAtMeta = const VerificationMeta(
    'acknowledgedAt',
  );
  @override
  late final GeneratedColumn<int> acknowledgedAt = GeneratedColumn<int>(
    'acknowledged_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    alertId,
    severity,
    titleKey,
    bodyKey,
    detailJson,
    createdAt,
    acknowledgedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'security_alerts';
  @override
  VerificationContext validateIntegrity(
    Insertable<SecurityAlert> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('alert_id')) {
      context.handle(
        _alertIdMeta,
        alertId.isAcceptableOrUnknown(data['alert_id']!, _alertIdMeta),
      );
    } else if (isInserting) {
      context.missing(_alertIdMeta);
    }
    if (data.containsKey('severity')) {
      context.handle(
        _severityMeta,
        severity.isAcceptableOrUnknown(data['severity']!, _severityMeta),
      );
    } else if (isInserting) {
      context.missing(_severityMeta);
    }
    if (data.containsKey('title_key')) {
      context.handle(
        _titleKeyMeta,
        titleKey.isAcceptableOrUnknown(data['title_key']!, _titleKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_titleKeyMeta);
    }
    if (data.containsKey('body_key')) {
      context.handle(
        _bodyKeyMeta,
        bodyKey.isAcceptableOrUnknown(data['body_key']!, _bodyKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyKeyMeta);
    }
    if (data.containsKey('detail_json')) {
      context.handle(
        _detailJsonMeta,
        detailJson.isAcceptableOrUnknown(data['detail_json']!, _detailJsonMeta),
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
    if (data.containsKey('acknowledged_at')) {
      context.handle(
        _acknowledgedAtMeta,
        acknowledgedAt.isAcceptableOrUnknown(
          data['acknowledged_at']!,
          _acknowledgedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SecurityAlert map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SecurityAlert(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      alertId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alert_id'],
      )!,
      severity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}severity'],
      )!,
      titleKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_key'],
      )!,
      bodyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body_key'],
      )!,
      detailJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail_json'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      acknowledgedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}acknowledged_at'],
      ),
    );
  }

  @override
  $SecurityAlertsTable createAlias(String alias) {
    return $SecurityAlertsTable(attachedDatabase, alias);
  }
}

class SecurityAlert extends DataClass implements Insertable<SecurityAlert> {
  final int id;
  final String alertId;
  final String severity;
  final String titleKey;
  final String bodyKey;
  final String? detailJson;
  final int createdAt;
  final int? acknowledgedAt;
  const SecurityAlert({
    required this.id,
    required this.alertId,
    required this.severity,
    required this.titleKey,
    required this.bodyKey,
    this.detailJson,
    required this.createdAt,
    this.acknowledgedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['alert_id'] = Variable<String>(alertId);
    map['severity'] = Variable<String>(severity);
    map['title_key'] = Variable<String>(titleKey);
    map['body_key'] = Variable<String>(bodyKey);
    if (!nullToAbsent || detailJson != null) {
      map['detail_json'] = Variable<String>(detailJson);
    }
    map['created_at'] = Variable<int>(createdAt);
    if (!nullToAbsent || acknowledgedAt != null) {
      map['acknowledged_at'] = Variable<int>(acknowledgedAt);
    }
    return map;
  }

  SecurityAlertsCompanion toCompanion(bool nullToAbsent) {
    return SecurityAlertsCompanion(
      id: Value(id),
      alertId: Value(alertId),
      severity: Value(severity),
      titleKey: Value(titleKey),
      bodyKey: Value(bodyKey),
      detailJson: detailJson == null && nullToAbsent
          ? const Value.absent()
          : Value(detailJson),
      createdAt: Value(createdAt),
      acknowledgedAt: acknowledgedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(acknowledgedAt),
    );
  }

  factory SecurityAlert.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SecurityAlert(
      id: serializer.fromJson<int>(json['id']),
      alertId: serializer.fromJson<String>(json['alertId']),
      severity: serializer.fromJson<String>(json['severity']),
      titleKey: serializer.fromJson<String>(json['titleKey']),
      bodyKey: serializer.fromJson<String>(json['bodyKey']),
      detailJson: serializer.fromJson<String?>(json['detailJson']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      acknowledgedAt: serializer.fromJson<int?>(json['acknowledgedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'alertId': serializer.toJson<String>(alertId),
      'severity': serializer.toJson<String>(severity),
      'titleKey': serializer.toJson<String>(titleKey),
      'bodyKey': serializer.toJson<String>(bodyKey),
      'detailJson': serializer.toJson<String?>(detailJson),
      'createdAt': serializer.toJson<int>(createdAt),
      'acknowledgedAt': serializer.toJson<int?>(acknowledgedAt),
    };
  }

  SecurityAlert copyWith({
    int? id,
    String? alertId,
    String? severity,
    String? titleKey,
    String? bodyKey,
    Value<String?> detailJson = const Value.absent(),
    int? createdAt,
    Value<int?> acknowledgedAt = const Value.absent(),
  }) => SecurityAlert(
    id: id ?? this.id,
    alertId: alertId ?? this.alertId,
    severity: severity ?? this.severity,
    titleKey: titleKey ?? this.titleKey,
    bodyKey: bodyKey ?? this.bodyKey,
    detailJson: detailJson.present ? detailJson.value : this.detailJson,
    createdAt: createdAt ?? this.createdAt,
    acknowledgedAt: acknowledgedAt.present
        ? acknowledgedAt.value
        : this.acknowledgedAt,
  );
  SecurityAlert copyWithCompanion(SecurityAlertsCompanion data) {
    return SecurityAlert(
      id: data.id.present ? data.id.value : this.id,
      alertId: data.alertId.present ? data.alertId.value : this.alertId,
      severity: data.severity.present ? data.severity.value : this.severity,
      titleKey: data.titleKey.present ? data.titleKey.value : this.titleKey,
      bodyKey: data.bodyKey.present ? data.bodyKey.value : this.bodyKey,
      detailJson: data.detailJson.present
          ? data.detailJson.value
          : this.detailJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      acknowledgedAt: data.acknowledgedAt.present
          ? data.acknowledgedAt.value
          : this.acknowledgedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SecurityAlert(')
          ..write('id: $id, ')
          ..write('alertId: $alertId, ')
          ..write('severity: $severity, ')
          ..write('titleKey: $titleKey, ')
          ..write('bodyKey: $bodyKey, ')
          ..write('detailJson: $detailJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('acknowledgedAt: $acknowledgedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    alertId,
    severity,
    titleKey,
    bodyKey,
    detailJson,
    createdAt,
    acknowledgedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SecurityAlert &&
          other.id == this.id &&
          other.alertId == this.alertId &&
          other.severity == this.severity &&
          other.titleKey == this.titleKey &&
          other.bodyKey == this.bodyKey &&
          other.detailJson == this.detailJson &&
          other.createdAt == this.createdAt &&
          other.acknowledgedAt == this.acknowledgedAt);
}

class SecurityAlertsCompanion extends UpdateCompanion<SecurityAlert> {
  final Value<int> id;
  final Value<String> alertId;
  final Value<String> severity;
  final Value<String> titleKey;
  final Value<String> bodyKey;
  final Value<String?> detailJson;
  final Value<int> createdAt;
  final Value<int?> acknowledgedAt;
  const SecurityAlertsCompanion({
    this.id = const Value.absent(),
    this.alertId = const Value.absent(),
    this.severity = const Value.absent(),
    this.titleKey = const Value.absent(),
    this.bodyKey = const Value.absent(),
    this.detailJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.acknowledgedAt = const Value.absent(),
  });
  SecurityAlertsCompanion.insert({
    this.id = const Value.absent(),
    required String alertId,
    required String severity,
    required String titleKey,
    required String bodyKey,
    this.detailJson = const Value.absent(),
    required int createdAt,
    this.acknowledgedAt = const Value.absent(),
  }) : alertId = Value(alertId),
       severity = Value(severity),
       titleKey = Value(titleKey),
       bodyKey = Value(bodyKey),
       createdAt = Value(createdAt);
  static Insertable<SecurityAlert> custom({
    Expression<int>? id,
    Expression<String>? alertId,
    Expression<String>? severity,
    Expression<String>? titleKey,
    Expression<String>? bodyKey,
    Expression<String>? detailJson,
    Expression<int>? createdAt,
    Expression<int>? acknowledgedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (alertId != null) 'alert_id': alertId,
      if (severity != null) 'severity': severity,
      if (titleKey != null) 'title_key': titleKey,
      if (bodyKey != null) 'body_key': bodyKey,
      if (detailJson != null) 'detail_json': detailJson,
      if (createdAt != null) 'created_at': createdAt,
      if (acknowledgedAt != null) 'acknowledged_at': acknowledgedAt,
    });
  }

  SecurityAlertsCompanion copyWith({
    Value<int>? id,
    Value<String>? alertId,
    Value<String>? severity,
    Value<String>? titleKey,
    Value<String>? bodyKey,
    Value<String?>? detailJson,
    Value<int>? createdAt,
    Value<int?>? acknowledgedAt,
  }) {
    return SecurityAlertsCompanion(
      id: id ?? this.id,
      alertId: alertId ?? this.alertId,
      severity: severity ?? this.severity,
      titleKey: titleKey ?? this.titleKey,
      bodyKey: bodyKey ?? this.bodyKey,
      detailJson: detailJson ?? this.detailJson,
      createdAt: createdAt ?? this.createdAt,
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (alertId.present) {
      map['alert_id'] = Variable<String>(alertId.value);
    }
    if (severity.present) {
      map['severity'] = Variable<String>(severity.value);
    }
    if (titleKey.present) {
      map['title_key'] = Variable<String>(titleKey.value);
    }
    if (bodyKey.present) {
      map['body_key'] = Variable<String>(bodyKey.value);
    }
    if (detailJson.present) {
      map['detail_json'] = Variable<String>(detailJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (acknowledgedAt.present) {
      map['acknowledged_at'] = Variable<int>(acknowledgedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SecurityAlertsCompanion(')
          ..write('id: $id, ')
          ..write('alertId: $alertId, ')
          ..write('severity: $severity, ')
          ..write('titleKey: $titleKey, ')
          ..write('bodyKey: $bodyKey, ')
          ..write('detailJson: $detailJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('acknowledgedAt: $acknowledgedAt')
          ..write(')'))
        .toString();
  }
}

class $DatabaseCheckStatesTable extends DatabaseCheckStates
    with TableInfo<$DatabaseCheckStatesTable, DatabaseCheckState> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DatabaseCheckStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastCheckAtMeta = const VerificationMeta(
    'lastCheckAt',
  );
  @override
  late final GeneratedColumn<int> lastCheckAt = GeneratedColumn<int>(
    'last_check_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastResultMeta = const VerificationMeta(
    'lastResult',
  );
  @override
  late final GeneratedColumn<String> lastResult = GeneratedColumn<String>(
    'last_result',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastRepairAtMeta = const VerificationMeta(
    'lastRepairAt',
  );
  @override
  late final GeneratedColumn<int> lastRepairAt = GeneratedColumn<int>(
    'last_repair_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastRepairSourceMeta = const VerificationMeta(
    'lastRepairSource',
  );
  @override
  late final GeneratedColumn<String> lastRepairSource = GeneratedColumn<String>(
    'last_repair_source',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastRepairSummaryMeta = const VerificationMeta(
    'lastRepairSummary',
  );
  @override
  late final GeneratedColumn<String> lastRepairSummary =
      GeneratedColumn<String>(
        'last_repair_summary',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastSnapshotAtMeta = const VerificationMeta(
    'lastSnapshotAt',
  );
  @override
  late final GeneratedColumn<int> lastSnapshotAt = GeneratedColumn<int>(
    'last_snapshot_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mode,
    lastCheckAt,
    lastResult,
    lastRepairAt,
    lastRepairSource,
    lastRepairSummary,
    lastSnapshotAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'database_check_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<DatabaseCheckState> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('last_check_at')) {
      context.handle(
        _lastCheckAtMeta,
        lastCheckAt.isAcceptableOrUnknown(
          data['last_check_at']!,
          _lastCheckAtMeta,
        ),
      );
    }
    if (data.containsKey('last_result')) {
      context.handle(
        _lastResultMeta,
        lastResult.isAcceptableOrUnknown(data['last_result']!, _lastResultMeta),
      );
    }
    if (data.containsKey('last_repair_at')) {
      context.handle(
        _lastRepairAtMeta,
        lastRepairAt.isAcceptableOrUnknown(
          data['last_repair_at']!,
          _lastRepairAtMeta,
        ),
      );
    }
    if (data.containsKey('last_repair_source')) {
      context.handle(
        _lastRepairSourceMeta,
        lastRepairSource.isAcceptableOrUnknown(
          data['last_repair_source']!,
          _lastRepairSourceMeta,
        ),
      );
    }
    if (data.containsKey('last_repair_summary')) {
      context.handle(
        _lastRepairSummaryMeta,
        lastRepairSummary.isAcceptableOrUnknown(
          data['last_repair_summary']!,
          _lastRepairSummaryMeta,
        ),
      );
    }
    if (data.containsKey('last_snapshot_at')) {
      context.handle(
        _lastSnapshotAtMeta,
        lastSnapshotAt.isAcceptableOrUnknown(
          data['last_snapshot_at']!,
          _lastSnapshotAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DatabaseCheckState map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DatabaseCheckState(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      lastCheckAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_check_at'],
      ),
      lastResult: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_result'],
      ),
      lastRepairAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_repair_at'],
      ),
      lastRepairSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_repair_source'],
      ),
      lastRepairSummary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_repair_summary'],
      ),
      lastSnapshotAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_snapshot_at'],
      ),
    );
  }

  @override
  $DatabaseCheckStatesTable createAlias(String alias) {
    return $DatabaseCheckStatesTable(attachedDatabase, alias);
  }
}

class DatabaseCheckState extends DataClass
    implements Insertable<DatabaseCheckState> {
  final int id;
  final String mode;
  final int? lastCheckAt;
  final String? lastResult;
  final int? lastRepairAt;
  final String? lastRepairSource;
  final String? lastRepairSummary;
  final int? lastSnapshotAt;
  const DatabaseCheckState({
    required this.id,
    required this.mode,
    this.lastCheckAt,
    this.lastResult,
    this.lastRepairAt,
    this.lastRepairSource,
    this.lastRepairSummary,
    this.lastSnapshotAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['mode'] = Variable<String>(mode);
    if (!nullToAbsent || lastCheckAt != null) {
      map['last_check_at'] = Variable<int>(lastCheckAt);
    }
    if (!nullToAbsent || lastResult != null) {
      map['last_result'] = Variable<String>(lastResult);
    }
    if (!nullToAbsent || lastRepairAt != null) {
      map['last_repair_at'] = Variable<int>(lastRepairAt);
    }
    if (!nullToAbsent || lastRepairSource != null) {
      map['last_repair_source'] = Variable<String>(lastRepairSource);
    }
    if (!nullToAbsent || lastRepairSummary != null) {
      map['last_repair_summary'] = Variable<String>(lastRepairSummary);
    }
    if (!nullToAbsent || lastSnapshotAt != null) {
      map['last_snapshot_at'] = Variable<int>(lastSnapshotAt);
    }
    return map;
  }

  DatabaseCheckStatesCompanion toCompanion(bool nullToAbsent) {
    return DatabaseCheckStatesCompanion(
      id: Value(id),
      mode: Value(mode),
      lastCheckAt: lastCheckAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastCheckAt),
      lastResult: lastResult == null && nullToAbsent
          ? const Value.absent()
          : Value(lastResult),
      lastRepairAt: lastRepairAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastRepairAt),
      lastRepairSource: lastRepairSource == null && nullToAbsent
          ? const Value.absent()
          : Value(lastRepairSource),
      lastRepairSummary: lastRepairSummary == null && nullToAbsent
          ? const Value.absent()
          : Value(lastRepairSummary),
      lastSnapshotAt: lastSnapshotAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSnapshotAt),
    );
  }

  factory DatabaseCheckState.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DatabaseCheckState(
      id: serializer.fromJson<int>(json['id']),
      mode: serializer.fromJson<String>(json['mode']),
      lastCheckAt: serializer.fromJson<int?>(json['lastCheckAt']),
      lastResult: serializer.fromJson<String?>(json['lastResult']),
      lastRepairAt: serializer.fromJson<int?>(json['lastRepairAt']),
      lastRepairSource: serializer.fromJson<String?>(json['lastRepairSource']),
      lastRepairSummary: serializer.fromJson<String?>(
        json['lastRepairSummary'],
      ),
      lastSnapshotAt: serializer.fromJson<int?>(json['lastSnapshotAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mode': serializer.toJson<String>(mode),
      'lastCheckAt': serializer.toJson<int?>(lastCheckAt),
      'lastResult': serializer.toJson<String?>(lastResult),
      'lastRepairAt': serializer.toJson<int?>(lastRepairAt),
      'lastRepairSource': serializer.toJson<String?>(lastRepairSource),
      'lastRepairSummary': serializer.toJson<String?>(lastRepairSummary),
      'lastSnapshotAt': serializer.toJson<int?>(lastSnapshotAt),
    };
  }

  DatabaseCheckState copyWith({
    int? id,
    String? mode,
    Value<int?> lastCheckAt = const Value.absent(),
    Value<String?> lastResult = const Value.absent(),
    Value<int?> lastRepairAt = const Value.absent(),
    Value<String?> lastRepairSource = const Value.absent(),
    Value<String?> lastRepairSummary = const Value.absent(),
    Value<int?> lastSnapshotAt = const Value.absent(),
  }) => DatabaseCheckState(
    id: id ?? this.id,
    mode: mode ?? this.mode,
    lastCheckAt: lastCheckAt.present ? lastCheckAt.value : this.lastCheckAt,
    lastResult: lastResult.present ? lastResult.value : this.lastResult,
    lastRepairAt: lastRepairAt.present ? lastRepairAt.value : this.lastRepairAt,
    lastRepairSource: lastRepairSource.present
        ? lastRepairSource.value
        : this.lastRepairSource,
    lastRepairSummary: lastRepairSummary.present
        ? lastRepairSummary.value
        : this.lastRepairSummary,
    lastSnapshotAt: lastSnapshotAt.present
        ? lastSnapshotAt.value
        : this.lastSnapshotAt,
  );
  DatabaseCheckState copyWithCompanion(DatabaseCheckStatesCompanion data) {
    return DatabaseCheckState(
      id: data.id.present ? data.id.value : this.id,
      mode: data.mode.present ? data.mode.value : this.mode,
      lastCheckAt: data.lastCheckAt.present
          ? data.lastCheckAt.value
          : this.lastCheckAt,
      lastResult: data.lastResult.present
          ? data.lastResult.value
          : this.lastResult,
      lastRepairAt: data.lastRepairAt.present
          ? data.lastRepairAt.value
          : this.lastRepairAt,
      lastRepairSource: data.lastRepairSource.present
          ? data.lastRepairSource.value
          : this.lastRepairSource,
      lastRepairSummary: data.lastRepairSummary.present
          ? data.lastRepairSummary.value
          : this.lastRepairSummary,
      lastSnapshotAt: data.lastSnapshotAt.present
          ? data.lastSnapshotAt.value
          : this.lastSnapshotAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DatabaseCheckState(')
          ..write('id: $id, ')
          ..write('mode: $mode, ')
          ..write('lastCheckAt: $lastCheckAt, ')
          ..write('lastResult: $lastResult, ')
          ..write('lastRepairAt: $lastRepairAt, ')
          ..write('lastRepairSource: $lastRepairSource, ')
          ..write('lastRepairSummary: $lastRepairSummary, ')
          ..write('lastSnapshotAt: $lastSnapshotAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    mode,
    lastCheckAt,
    lastResult,
    lastRepairAt,
    lastRepairSource,
    lastRepairSummary,
    lastSnapshotAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DatabaseCheckState &&
          other.id == this.id &&
          other.mode == this.mode &&
          other.lastCheckAt == this.lastCheckAt &&
          other.lastResult == this.lastResult &&
          other.lastRepairAt == this.lastRepairAt &&
          other.lastRepairSource == this.lastRepairSource &&
          other.lastRepairSummary == this.lastRepairSummary &&
          other.lastSnapshotAt == this.lastSnapshotAt);
}

class DatabaseCheckStatesCompanion extends UpdateCompanion<DatabaseCheckState> {
  final Value<int> id;
  final Value<String> mode;
  final Value<int?> lastCheckAt;
  final Value<String?> lastResult;
  final Value<int?> lastRepairAt;
  final Value<String?> lastRepairSource;
  final Value<String?> lastRepairSummary;
  final Value<int?> lastSnapshotAt;
  const DatabaseCheckStatesCompanion({
    this.id = const Value.absent(),
    this.mode = const Value.absent(),
    this.lastCheckAt = const Value.absent(),
    this.lastResult = const Value.absent(),
    this.lastRepairAt = const Value.absent(),
    this.lastRepairSource = const Value.absent(),
    this.lastRepairSummary = const Value.absent(),
    this.lastSnapshotAt = const Value.absent(),
  });
  DatabaseCheckStatesCompanion.insert({
    this.id = const Value.absent(),
    required String mode,
    this.lastCheckAt = const Value.absent(),
    this.lastResult = const Value.absent(),
    this.lastRepairAt = const Value.absent(),
    this.lastRepairSource = const Value.absent(),
    this.lastRepairSummary = const Value.absent(),
    this.lastSnapshotAt = const Value.absent(),
  }) : mode = Value(mode);
  static Insertable<DatabaseCheckState> custom({
    Expression<int>? id,
    Expression<String>? mode,
    Expression<int>? lastCheckAt,
    Expression<String>? lastResult,
    Expression<int>? lastRepairAt,
    Expression<String>? lastRepairSource,
    Expression<String>? lastRepairSummary,
    Expression<int>? lastSnapshotAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mode != null) 'mode': mode,
      if (lastCheckAt != null) 'last_check_at': lastCheckAt,
      if (lastResult != null) 'last_result': lastResult,
      if (lastRepairAt != null) 'last_repair_at': lastRepairAt,
      if (lastRepairSource != null) 'last_repair_source': lastRepairSource,
      if (lastRepairSummary != null) 'last_repair_summary': lastRepairSummary,
      if (lastSnapshotAt != null) 'last_snapshot_at': lastSnapshotAt,
    });
  }

  DatabaseCheckStatesCompanion copyWith({
    Value<int>? id,
    Value<String>? mode,
    Value<int?>? lastCheckAt,
    Value<String?>? lastResult,
    Value<int?>? lastRepairAt,
    Value<String?>? lastRepairSource,
    Value<String?>? lastRepairSummary,
    Value<int?>? lastSnapshotAt,
  }) {
    return DatabaseCheckStatesCompanion(
      id: id ?? this.id,
      mode: mode ?? this.mode,
      lastCheckAt: lastCheckAt ?? this.lastCheckAt,
      lastResult: lastResult ?? this.lastResult,
      lastRepairAt: lastRepairAt ?? this.lastRepairAt,
      lastRepairSource: lastRepairSource ?? this.lastRepairSource,
      lastRepairSummary: lastRepairSummary ?? this.lastRepairSummary,
      lastSnapshotAt: lastSnapshotAt ?? this.lastSnapshotAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (lastCheckAt.present) {
      map['last_check_at'] = Variable<int>(lastCheckAt.value);
    }
    if (lastResult.present) {
      map['last_result'] = Variable<String>(lastResult.value);
    }
    if (lastRepairAt.present) {
      map['last_repair_at'] = Variable<int>(lastRepairAt.value);
    }
    if (lastRepairSource.present) {
      map['last_repair_source'] = Variable<String>(lastRepairSource.value);
    }
    if (lastRepairSummary.present) {
      map['last_repair_summary'] = Variable<String>(lastRepairSummary.value);
    }
    if (lastSnapshotAt.present) {
      map['last_snapshot_at'] = Variable<int>(lastSnapshotAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DatabaseCheckStatesCompanion(')
          ..write('id: $id, ')
          ..write('mode: $mode, ')
          ..write('lastCheckAt: $lastCheckAt, ')
          ..write('lastResult: $lastResult, ')
          ..write('lastRepairAt: $lastRepairAt, ')
          ..write('lastRepairSource: $lastRepairSource, ')
          ..write('lastRepairSummary: $lastRepairSummary, ')
          ..write('lastSnapshotAt: $lastSnapshotAt')
          ..write(')'))
        .toString();
  }
}

class $ComposerJournalsTable extends ComposerJournals
    with TableInfo<$ComposerJournalsTable, ComposerJournal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ComposerJournalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _chatIdMeta = const VerificationMeta('chatId');
  @override
  late final GeneratedColumn<String> chatId = GeneratedColumn<String>(
    'chat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _replyToIdMeta = const VerificationMeta(
    'replyToId',
  );
  @override
  late final GeneratedColumn<String> replyToId = GeneratedColumn<String>(
    'reply_to_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _attachmentsJsonMeta = const VerificationMeta(
    'attachmentsJson',
  );
  @override
  late final GeneratedColumn<String> attachmentsJson = GeneratedColumn<String>(
    'attachments_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _selectionStartMeta = const VerificationMeta(
    'selectionStart',
  );
  @override
  late final GeneratedColumn<int> selectionStart = GeneratedColumn<int>(
    'selection_start',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _selectionEndMeta = const VerificationMeta(
    'selectionEnd',
  );
  @override
  late final GeneratedColumn<int> selectionEnd = GeneratedColumn<int>(
    'selection_end',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    chatId,
    body,
    replyToId,
    attachmentsJson,
    updatedAt,
    selectionStart,
    selectionEnd,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'composer_journals';
  @override
  VerificationContext validateIntegrity(
    Insertable<ComposerJournal> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('chat_id')) {
      context.handle(
        _chatIdMeta,
        chatId.isAcceptableOrUnknown(data['chat_id']!, _chatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chatIdMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('reply_to_id')) {
      context.handle(
        _replyToIdMeta,
        replyToId.isAcceptableOrUnknown(data['reply_to_id']!, _replyToIdMeta),
      );
    }
    if (data.containsKey('attachments_json')) {
      context.handle(
        _attachmentsJsonMeta,
        attachmentsJson.isAcceptableOrUnknown(
          data['attachments_json']!,
          _attachmentsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_attachmentsJsonMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('selection_start')) {
      context.handle(
        _selectionStartMeta,
        selectionStart.isAcceptableOrUnknown(
          data['selection_start']!,
          _selectionStartMeta,
        ),
      );
    }
    if (data.containsKey('selection_end')) {
      context.handle(
        _selectionEndMeta,
        selectionEnd.isAcceptableOrUnknown(
          data['selection_end']!,
          _selectionEndMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {chatId};
  @override
  ComposerJournal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ComposerJournal(
      chatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chat_id'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      replyToId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reply_to_id'],
      ),
      attachmentsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachments_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      selectionStart: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}selection_start'],
      )!,
      selectionEnd: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}selection_end'],
      )!,
    );
  }

  @override
  $ComposerJournalsTable createAlias(String alias) {
    return $ComposerJournalsTable(attachedDatabase, alias);
  }
}

class ComposerJournal extends DataClass implements Insertable<ComposerJournal> {
  final String chatId;
  final String body;
  final String? replyToId;
  final String attachmentsJson;
  final int updatedAt;
  final int selectionStart;
  final int selectionEnd;
  const ComposerJournal({
    required this.chatId,
    required this.body,
    this.replyToId,
    required this.attachmentsJson,
    required this.updatedAt,
    required this.selectionStart,
    required this.selectionEnd,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['chat_id'] = Variable<String>(chatId);
    map['body'] = Variable<String>(body);
    if (!nullToAbsent || replyToId != null) {
      map['reply_to_id'] = Variable<String>(replyToId);
    }
    map['attachments_json'] = Variable<String>(attachmentsJson);
    map['updated_at'] = Variable<int>(updatedAt);
    map['selection_start'] = Variable<int>(selectionStart);
    map['selection_end'] = Variable<int>(selectionEnd);
    return map;
  }

  ComposerJournalsCompanion toCompanion(bool nullToAbsent) {
    return ComposerJournalsCompanion(
      chatId: Value(chatId),
      body: Value(body),
      replyToId: replyToId == null && nullToAbsent
          ? const Value.absent()
          : Value(replyToId),
      attachmentsJson: Value(attachmentsJson),
      updatedAt: Value(updatedAt),
      selectionStart: Value(selectionStart),
      selectionEnd: Value(selectionEnd),
    );
  }

  factory ComposerJournal.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ComposerJournal(
      chatId: serializer.fromJson<String>(json['chatId']),
      body: serializer.fromJson<String>(json['body']),
      replyToId: serializer.fromJson<String?>(json['replyToId']),
      attachmentsJson: serializer.fromJson<String>(json['attachmentsJson']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      selectionStart: serializer.fromJson<int>(json['selectionStart']),
      selectionEnd: serializer.fromJson<int>(json['selectionEnd']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'chatId': serializer.toJson<String>(chatId),
      'body': serializer.toJson<String>(body),
      'replyToId': serializer.toJson<String?>(replyToId),
      'attachmentsJson': serializer.toJson<String>(attachmentsJson),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'selectionStart': serializer.toJson<int>(selectionStart),
      'selectionEnd': serializer.toJson<int>(selectionEnd),
    };
  }

  ComposerJournal copyWith({
    String? chatId,
    String? body,
    Value<String?> replyToId = const Value.absent(),
    String? attachmentsJson,
    int? updatedAt,
    int? selectionStart,
    int? selectionEnd,
  }) => ComposerJournal(
    chatId: chatId ?? this.chatId,
    body: body ?? this.body,
    replyToId: replyToId.present ? replyToId.value : this.replyToId,
    attachmentsJson: attachmentsJson ?? this.attachmentsJson,
    updatedAt: updatedAt ?? this.updatedAt,
    selectionStart: selectionStart ?? this.selectionStart,
    selectionEnd: selectionEnd ?? this.selectionEnd,
  );
  ComposerJournal copyWithCompanion(ComposerJournalsCompanion data) {
    return ComposerJournal(
      chatId: data.chatId.present ? data.chatId.value : this.chatId,
      body: data.body.present ? data.body.value : this.body,
      replyToId: data.replyToId.present ? data.replyToId.value : this.replyToId,
      attachmentsJson: data.attachmentsJson.present
          ? data.attachmentsJson.value
          : this.attachmentsJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      selectionStart: data.selectionStart.present
          ? data.selectionStart.value
          : this.selectionStart,
      selectionEnd: data.selectionEnd.present
          ? data.selectionEnd.value
          : this.selectionEnd,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ComposerJournal(')
          ..write('chatId: $chatId, ')
          ..write('body: $body, ')
          ..write('replyToId: $replyToId, ')
          ..write('attachmentsJson: $attachmentsJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('selectionStart: $selectionStart, ')
          ..write('selectionEnd: $selectionEnd')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    chatId,
    body,
    replyToId,
    attachmentsJson,
    updatedAt,
    selectionStart,
    selectionEnd,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ComposerJournal &&
          other.chatId == this.chatId &&
          other.body == this.body &&
          other.replyToId == this.replyToId &&
          other.attachmentsJson == this.attachmentsJson &&
          other.updatedAt == this.updatedAt &&
          other.selectionStart == this.selectionStart &&
          other.selectionEnd == this.selectionEnd);
}

class ComposerJournalsCompanion extends UpdateCompanion<ComposerJournal> {
  final Value<String> chatId;
  final Value<String> body;
  final Value<String?> replyToId;
  final Value<String> attachmentsJson;
  final Value<int> updatedAt;
  final Value<int> selectionStart;
  final Value<int> selectionEnd;
  final Value<int> rowid;
  const ComposerJournalsCompanion({
    this.chatId = const Value.absent(),
    this.body = const Value.absent(),
    this.replyToId = const Value.absent(),
    this.attachmentsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.selectionStart = const Value.absent(),
    this.selectionEnd = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ComposerJournalsCompanion.insert({
    required String chatId,
    required String body,
    this.replyToId = const Value.absent(),
    required String attachmentsJson,
    required int updatedAt,
    this.selectionStart = const Value.absent(),
    this.selectionEnd = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : chatId = Value(chatId),
       body = Value(body),
       attachmentsJson = Value(attachmentsJson),
       updatedAt = Value(updatedAt);
  static Insertable<ComposerJournal> custom({
    Expression<String>? chatId,
    Expression<String>? body,
    Expression<String>? replyToId,
    Expression<String>? attachmentsJson,
    Expression<int>? updatedAt,
    Expression<int>? selectionStart,
    Expression<int>? selectionEnd,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (chatId != null) 'chat_id': chatId,
      if (body != null) 'body': body,
      if (replyToId != null) 'reply_to_id': replyToId,
      if (attachmentsJson != null) 'attachments_json': attachmentsJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (selectionStart != null) 'selection_start': selectionStart,
      if (selectionEnd != null) 'selection_end': selectionEnd,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ComposerJournalsCompanion copyWith({
    Value<String>? chatId,
    Value<String>? body,
    Value<String?>? replyToId,
    Value<String>? attachmentsJson,
    Value<int>? updatedAt,
    Value<int>? selectionStart,
    Value<int>? selectionEnd,
    Value<int>? rowid,
  }) {
    return ComposerJournalsCompanion(
      chatId: chatId ?? this.chatId,
      body: body ?? this.body,
      replyToId: replyToId ?? this.replyToId,
      attachmentsJson: attachmentsJson ?? this.attachmentsJson,
      updatedAt: updatedAt ?? this.updatedAt,
      selectionStart: selectionStart ?? this.selectionStart,
      selectionEnd: selectionEnd ?? this.selectionEnd,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (chatId.present) {
      map['chat_id'] = Variable<String>(chatId.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (replyToId.present) {
      map['reply_to_id'] = Variable<String>(replyToId.value);
    }
    if (attachmentsJson.present) {
      map['attachments_json'] = Variable<String>(attachmentsJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (selectionStart.present) {
      map['selection_start'] = Variable<int>(selectionStart.value);
    }
    if (selectionEnd.present) {
      map['selection_end'] = Variable<int>(selectionEnd.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ComposerJournalsCompanion(')
          ..write('chatId: $chatId, ')
          ..write('body: $body, ')
          ..write('replyToId: $replyToId, ')
          ..write('attachmentsJson: $attachmentsJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('selectionStart: $selectionStart, ')
          ..write('selectionEnd: $selectionEnd, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalAccountsTable extends LocalAccounts
    with TableInfo<$LocalAccountsTable, LocalAccount> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalAccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _usernameMeta = const VerificationMeta(
    'username',
  );
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
    'username',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _identitySecretMeta = const VerificationMeta(
    'identitySecret',
  );
  @override
  late final GeneratedColumn<Uint8List> identitySecret =
      GeneratedColumn<Uint8List>(
        'identity_secret',
        aliasedName,
        false,
        type: DriftSqlType.blob,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _prekeySecretsMeta = const VerificationMeta(
    'prekeySecrets',
  );
  @override
  late final GeneratedColumn<Uint8List> prekeySecrets =
      GeneratedColumn<Uint8List>(
        'prekey_secrets',
        aliasedName,
        false,
        type: DriftSqlType.blob,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _accessTokenMeta = const VerificationMeta(
    'accessToken',
  );
  @override
  late final GeneratedColumn<String> accessToken = GeneratedColumn<String>(
    'access_token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _refreshTokenMeta = const VerificationMeta(
    'refreshToken',
  );
  @override
  late final GeneratedColumn<String> refreshToken = GeneratedColumn<String>(
    'refresh_token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usernameChangedAtMsMeta =
      const VerificationMeta('usernameChangedAtMs');
  @override
  late final GeneratedColumn<int> usernameChangedAtMs = GeneratedColumn<int>(
    'username_changed_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reservedUsernameMeta = const VerificationMeta(
    'reservedUsername',
  );
  @override
  late final GeneratedColumn<String> reservedUsername = GeneratedColumn<String>(
    'reserved_username',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reservedUntilMsMeta = const VerificationMeta(
    'reservedUntilMs',
  );
  @override
  late final GeneratedColumn<int> reservedUntilMs = GeneratedColumn<int>(
    'reserved_until_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorRingMeta = const VerificationMeta(
    'colorRing',
  );
  @override
  late final GeneratedColumn<String> colorRing = GeneratedColumn<String>(
    'color_ring',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('dawn'),
  );
  static const VerificationMeta _lockModeMeta = const VerificationMeta(
    'lockMode',
  );
  @override
  late final GeneratedColumn<String> lockMode = GeneratedColumn<String>(
    'lock_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('off'),
  );
  static const VerificationMeta _lockAfterMeta = const VerificationMeta(
    'lockAfter',
  );
  @override
  late final GeneratedColumn<String> lockAfter = GeneratedColumn<String>(
    'lock_after',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('1m'),
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    username,
    displayName,
    accountId,
    deviceId,
    identitySecret,
    prekeySecrets,
    accessToken,
    refreshToken,
    createdAtMs,
    usernameChangedAtMs,
    reservedUsername,
    reservedUntilMs,
    colorRing,
    lockMode,
    lockAfter,
    active,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalAccount> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('username')) {
      context.handle(
        _usernameMeta,
        username.isAcceptableOrUnknown(data['username']!, _usernameMeta),
      );
    } else if (isInserting) {
      context.missing(_usernameMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('identity_secret')) {
      context.handle(
        _identitySecretMeta,
        identitySecret.isAcceptableOrUnknown(
          data['identity_secret']!,
          _identitySecretMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_identitySecretMeta);
    }
    if (data.containsKey('prekey_secrets')) {
      context.handle(
        _prekeySecretsMeta,
        prekeySecrets.isAcceptableOrUnknown(
          data['prekey_secrets']!,
          _prekeySecretsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_prekeySecretsMeta);
    }
    if (data.containsKey('access_token')) {
      context.handle(
        _accessTokenMeta,
        accessToken.isAcceptableOrUnknown(
          data['access_token']!,
          _accessTokenMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_accessTokenMeta);
    }
    if (data.containsKey('refresh_token')) {
      context.handle(
        _refreshTokenMeta,
        refreshToken.isAcceptableOrUnknown(
          data['refresh_token']!,
          _refreshTokenMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_refreshTokenMeta);
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('username_changed_at_ms')) {
      context.handle(
        _usernameChangedAtMsMeta,
        usernameChangedAtMs.isAcceptableOrUnknown(
          data['username_changed_at_ms']!,
          _usernameChangedAtMsMeta,
        ),
      );
    }
    if (data.containsKey('reserved_username')) {
      context.handle(
        _reservedUsernameMeta,
        reservedUsername.isAcceptableOrUnknown(
          data['reserved_username']!,
          _reservedUsernameMeta,
        ),
      );
    }
    if (data.containsKey('reserved_until_ms')) {
      context.handle(
        _reservedUntilMsMeta,
        reservedUntilMs.isAcceptableOrUnknown(
          data['reserved_until_ms']!,
          _reservedUntilMsMeta,
        ),
      );
    }
    if (data.containsKey('color_ring')) {
      context.handle(
        _colorRingMeta,
        colorRing.isAcceptableOrUnknown(data['color_ring']!, _colorRingMeta),
      );
    }
    if (data.containsKey('lock_mode')) {
      context.handle(
        _lockModeMeta,
        lockMode.isAcceptableOrUnknown(data['lock_mode']!, _lockModeMeta),
      );
    }
    if (data.containsKey('lock_after')) {
      context.handle(
        _lockAfterMeta,
        lockAfter.isAcceptableOrUnknown(data['lock_after']!, _lockAfterMeta),
      );
    }
    if (data.containsKey('active')) {
      context.handle(
        _activeMeta,
        active.isAcceptableOrUnknown(data['active']!, _activeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalAccount map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalAccount(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      username: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}username'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      identitySecret: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}identity_secret'],
      )!,
      prekeySecrets: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}prekey_secrets'],
      )!,
      accessToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}access_token'],
      )!,
      refreshToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}refresh_token'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      usernameChangedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}username_changed_at_ms'],
      ),
      reservedUsername: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reserved_username'],
      ),
      reservedUntilMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reserved_until_ms'],
      ),
      colorRing: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_ring'],
      )!,
      lockMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lock_mode'],
      )!,
      lockAfter: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lock_after'],
      )!,
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
    );
  }

  @override
  $LocalAccountsTable createAlias(String alias) {
    return $LocalAccountsTable(attachedDatabase, alias);
  }
}

class LocalAccount extends DataClass implements Insertable<LocalAccount> {
  final int id;
  final String username;
  final String displayName;
  final String accountId;
  final String deviceId;
  final Uint8List identitySecret;
  final Uint8List prekeySecrets;
  final String accessToken;
  final String refreshToken;
  final int createdAtMs;
  final int? usernameChangedAtMs;
  final String? reservedUsername;
  final int? reservedUntilMs;
  final String colorRing;
  final String lockMode;
  final String lockAfter;
  final bool active;
  const LocalAccount({
    required this.id,
    required this.username,
    required this.displayName,
    required this.accountId,
    required this.deviceId,
    required this.identitySecret,
    required this.prekeySecrets,
    required this.accessToken,
    required this.refreshToken,
    required this.createdAtMs,
    this.usernameChangedAtMs,
    this.reservedUsername,
    this.reservedUntilMs,
    required this.colorRing,
    required this.lockMode,
    required this.lockAfter,
    required this.active,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['username'] = Variable<String>(username);
    map['display_name'] = Variable<String>(displayName);
    map['account_id'] = Variable<String>(accountId);
    map['device_id'] = Variable<String>(deviceId);
    map['identity_secret'] = Variable<Uint8List>(identitySecret);
    map['prekey_secrets'] = Variable<Uint8List>(prekeySecrets);
    map['access_token'] = Variable<String>(accessToken);
    map['refresh_token'] = Variable<String>(refreshToken);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    if (!nullToAbsent || usernameChangedAtMs != null) {
      map['username_changed_at_ms'] = Variable<int>(usernameChangedAtMs);
    }
    if (!nullToAbsent || reservedUsername != null) {
      map['reserved_username'] = Variable<String>(reservedUsername);
    }
    if (!nullToAbsent || reservedUntilMs != null) {
      map['reserved_until_ms'] = Variable<int>(reservedUntilMs);
    }
    map['color_ring'] = Variable<String>(colorRing);
    map['lock_mode'] = Variable<String>(lockMode);
    map['lock_after'] = Variable<String>(lockAfter);
    map['active'] = Variable<bool>(active);
    return map;
  }

  LocalAccountsCompanion toCompanion(bool nullToAbsent) {
    return LocalAccountsCompanion(
      id: Value(id),
      username: Value(username),
      displayName: Value(displayName),
      accountId: Value(accountId),
      deviceId: Value(deviceId),
      identitySecret: Value(identitySecret),
      prekeySecrets: Value(prekeySecrets),
      accessToken: Value(accessToken),
      refreshToken: Value(refreshToken),
      createdAtMs: Value(createdAtMs),
      usernameChangedAtMs: usernameChangedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(usernameChangedAtMs),
      reservedUsername: reservedUsername == null && nullToAbsent
          ? const Value.absent()
          : Value(reservedUsername),
      reservedUntilMs: reservedUntilMs == null && nullToAbsent
          ? const Value.absent()
          : Value(reservedUntilMs),
      colorRing: Value(colorRing),
      lockMode: Value(lockMode),
      lockAfter: Value(lockAfter),
      active: Value(active),
    );
  }

  factory LocalAccount.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalAccount(
      id: serializer.fromJson<int>(json['id']),
      username: serializer.fromJson<String>(json['username']),
      displayName: serializer.fromJson<String>(json['displayName']),
      accountId: serializer.fromJson<String>(json['accountId']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      identitySecret: serializer.fromJson<Uint8List>(json['identitySecret']),
      prekeySecrets: serializer.fromJson<Uint8List>(json['prekeySecrets']),
      accessToken: serializer.fromJson<String>(json['accessToken']),
      refreshToken: serializer.fromJson<String>(json['refreshToken']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      usernameChangedAtMs: serializer.fromJson<int?>(
        json['usernameChangedAtMs'],
      ),
      reservedUsername: serializer.fromJson<String?>(json['reservedUsername']),
      reservedUntilMs: serializer.fromJson<int?>(json['reservedUntilMs']),
      colorRing: serializer.fromJson<String>(json['colorRing']),
      lockMode: serializer.fromJson<String>(json['lockMode']),
      lockAfter: serializer.fromJson<String>(json['lockAfter']),
      active: serializer.fromJson<bool>(json['active']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'username': serializer.toJson<String>(username),
      'displayName': serializer.toJson<String>(displayName),
      'accountId': serializer.toJson<String>(accountId),
      'deviceId': serializer.toJson<String>(deviceId),
      'identitySecret': serializer.toJson<Uint8List>(identitySecret),
      'prekeySecrets': serializer.toJson<Uint8List>(prekeySecrets),
      'accessToken': serializer.toJson<String>(accessToken),
      'refreshToken': serializer.toJson<String>(refreshToken),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'usernameChangedAtMs': serializer.toJson<int?>(usernameChangedAtMs),
      'reservedUsername': serializer.toJson<String?>(reservedUsername),
      'reservedUntilMs': serializer.toJson<int?>(reservedUntilMs),
      'colorRing': serializer.toJson<String>(colorRing),
      'lockMode': serializer.toJson<String>(lockMode),
      'lockAfter': serializer.toJson<String>(lockAfter),
      'active': serializer.toJson<bool>(active),
    };
  }

  LocalAccount copyWith({
    int? id,
    String? username,
    String? displayName,
    String? accountId,
    String? deviceId,
    Uint8List? identitySecret,
    Uint8List? prekeySecrets,
    String? accessToken,
    String? refreshToken,
    int? createdAtMs,
    Value<int?> usernameChangedAtMs = const Value.absent(),
    Value<String?> reservedUsername = const Value.absent(),
    Value<int?> reservedUntilMs = const Value.absent(),
    String? colorRing,
    String? lockMode,
    String? lockAfter,
    bool? active,
  }) => LocalAccount(
    id: id ?? this.id,
    username: username ?? this.username,
    displayName: displayName ?? this.displayName,
    accountId: accountId ?? this.accountId,
    deviceId: deviceId ?? this.deviceId,
    identitySecret: identitySecret ?? this.identitySecret,
    prekeySecrets: prekeySecrets ?? this.prekeySecrets,
    accessToken: accessToken ?? this.accessToken,
    refreshToken: refreshToken ?? this.refreshToken,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    usernameChangedAtMs: usernameChangedAtMs.present
        ? usernameChangedAtMs.value
        : this.usernameChangedAtMs,
    reservedUsername: reservedUsername.present
        ? reservedUsername.value
        : this.reservedUsername,
    reservedUntilMs: reservedUntilMs.present
        ? reservedUntilMs.value
        : this.reservedUntilMs,
    colorRing: colorRing ?? this.colorRing,
    lockMode: lockMode ?? this.lockMode,
    lockAfter: lockAfter ?? this.lockAfter,
    active: active ?? this.active,
  );
  LocalAccount copyWithCompanion(LocalAccountsCompanion data) {
    return LocalAccount(
      id: data.id.present ? data.id.value : this.id,
      username: data.username.present ? data.username.value : this.username,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      identitySecret: data.identitySecret.present
          ? data.identitySecret.value
          : this.identitySecret,
      prekeySecrets: data.prekeySecrets.present
          ? data.prekeySecrets.value
          : this.prekeySecrets,
      accessToken: data.accessToken.present
          ? data.accessToken.value
          : this.accessToken,
      refreshToken: data.refreshToken.present
          ? data.refreshToken.value
          : this.refreshToken,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      usernameChangedAtMs: data.usernameChangedAtMs.present
          ? data.usernameChangedAtMs.value
          : this.usernameChangedAtMs,
      reservedUsername: data.reservedUsername.present
          ? data.reservedUsername.value
          : this.reservedUsername,
      reservedUntilMs: data.reservedUntilMs.present
          ? data.reservedUntilMs.value
          : this.reservedUntilMs,
      colorRing: data.colorRing.present ? data.colorRing.value : this.colorRing,
      lockMode: data.lockMode.present ? data.lockMode.value : this.lockMode,
      lockAfter: data.lockAfter.present ? data.lockAfter.value : this.lockAfter,
      active: data.active.present ? data.active.value : this.active,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalAccount(')
          ..write('id: $id, ')
          ..write('username: $username, ')
          ..write('displayName: $displayName, ')
          ..write('accountId: $accountId, ')
          ..write('deviceId: $deviceId, ')
          ..write('identitySecret: $identitySecret, ')
          ..write('prekeySecrets: $prekeySecrets, ')
          ..write('accessToken: $accessToken, ')
          ..write('refreshToken: $refreshToken, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('usernameChangedAtMs: $usernameChangedAtMs, ')
          ..write('reservedUsername: $reservedUsername, ')
          ..write('reservedUntilMs: $reservedUntilMs, ')
          ..write('colorRing: $colorRing, ')
          ..write('lockMode: $lockMode, ')
          ..write('lockAfter: $lockAfter, ')
          ..write('active: $active')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    username,
    displayName,
    accountId,
    deviceId,
    $driftBlobEquality.hash(identitySecret),
    $driftBlobEquality.hash(prekeySecrets),
    accessToken,
    refreshToken,
    createdAtMs,
    usernameChangedAtMs,
    reservedUsername,
    reservedUntilMs,
    colorRing,
    lockMode,
    lockAfter,
    active,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalAccount &&
          other.id == this.id &&
          other.username == this.username &&
          other.displayName == this.displayName &&
          other.accountId == this.accountId &&
          other.deviceId == this.deviceId &&
          $driftBlobEquality.equals(
            other.identitySecret,
            this.identitySecret,
          ) &&
          $driftBlobEquality.equals(other.prekeySecrets, this.prekeySecrets) &&
          other.accessToken == this.accessToken &&
          other.refreshToken == this.refreshToken &&
          other.createdAtMs == this.createdAtMs &&
          other.usernameChangedAtMs == this.usernameChangedAtMs &&
          other.reservedUsername == this.reservedUsername &&
          other.reservedUntilMs == this.reservedUntilMs &&
          other.colorRing == this.colorRing &&
          other.lockMode == this.lockMode &&
          other.lockAfter == this.lockAfter &&
          other.active == this.active);
}

class LocalAccountsCompanion extends UpdateCompanion<LocalAccount> {
  final Value<int> id;
  final Value<String> username;
  final Value<String> displayName;
  final Value<String> accountId;
  final Value<String> deviceId;
  final Value<Uint8List> identitySecret;
  final Value<Uint8List> prekeySecrets;
  final Value<String> accessToken;
  final Value<String> refreshToken;
  final Value<int> createdAtMs;
  final Value<int?> usernameChangedAtMs;
  final Value<String?> reservedUsername;
  final Value<int?> reservedUntilMs;
  final Value<String> colorRing;
  final Value<String> lockMode;
  final Value<String> lockAfter;
  final Value<bool> active;
  const LocalAccountsCompanion({
    this.id = const Value.absent(),
    this.username = const Value.absent(),
    this.displayName = const Value.absent(),
    this.accountId = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.identitySecret = const Value.absent(),
    this.prekeySecrets = const Value.absent(),
    this.accessToken = const Value.absent(),
    this.refreshToken = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.usernameChangedAtMs = const Value.absent(),
    this.reservedUsername = const Value.absent(),
    this.reservedUntilMs = const Value.absent(),
    this.colorRing = const Value.absent(),
    this.lockMode = const Value.absent(),
    this.lockAfter = const Value.absent(),
    this.active = const Value.absent(),
  });
  LocalAccountsCompanion.insert({
    this.id = const Value.absent(),
    required String username,
    required String displayName,
    required String accountId,
    required String deviceId,
    required Uint8List identitySecret,
    required Uint8List prekeySecrets,
    required String accessToken,
    required String refreshToken,
    required int createdAtMs,
    this.usernameChangedAtMs = const Value.absent(),
    this.reservedUsername = const Value.absent(),
    this.reservedUntilMs = const Value.absent(),
    this.colorRing = const Value.absent(),
    this.lockMode = const Value.absent(),
    this.lockAfter = const Value.absent(),
    this.active = const Value.absent(),
  }) : username = Value(username),
       displayName = Value(displayName),
       accountId = Value(accountId),
       deviceId = Value(deviceId),
       identitySecret = Value(identitySecret),
       prekeySecrets = Value(prekeySecrets),
       accessToken = Value(accessToken),
       refreshToken = Value(refreshToken),
       createdAtMs = Value(createdAtMs);
  static Insertable<LocalAccount> custom({
    Expression<int>? id,
    Expression<String>? username,
    Expression<String>? displayName,
    Expression<String>? accountId,
    Expression<String>? deviceId,
    Expression<Uint8List>? identitySecret,
    Expression<Uint8List>? prekeySecrets,
    Expression<String>? accessToken,
    Expression<String>? refreshToken,
    Expression<int>? createdAtMs,
    Expression<int>? usernameChangedAtMs,
    Expression<String>? reservedUsername,
    Expression<int>? reservedUntilMs,
    Expression<String>? colorRing,
    Expression<String>? lockMode,
    Expression<String>? lockAfter,
    Expression<bool>? active,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (username != null) 'username': username,
      if (displayName != null) 'display_name': displayName,
      if (accountId != null) 'account_id': accountId,
      if (deviceId != null) 'device_id': deviceId,
      if (identitySecret != null) 'identity_secret': identitySecret,
      if (prekeySecrets != null) 'prekey_secrets': prekeySecrets,
      if (accessToken != null) 'access_token': accessToken,
      if (refreshToken != null) 'refresh_token': refreshToken,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (usernameChangedAtMs != null)
        'username_changed_at_ms': usernameChangedAtMs,
      if (reservedUsername != null) 'reserved_username': reservedUsername,
      if (reservedUntilMs != null) 'reserved_until_ms': reservedUntilMs,
      if (colorRing != null) 'color_ring': colorRing,
      if (lockMode != null) 'lock_mode': lockMode,
      if (lockAfter != null) 'lock_after': lockAfter,
      if (active != null) 'active': active,
    });
  }

  LocalAccountsCompanion copyWith({
    Value<int>? id,
    Value<String>? username,
    Value<String>? displayName,
    Value<String>? accountId,
    Value<String>? deviceId,
    Value<Uint8List>? identitySecret,
    Value<Uint8List>? prekeySecrets,
    Value<String>? accessToken,
    Value<String>? refreshToken,
    Value<int>? createdAtMs,
    Value<int?>? usernameChangedAtMs,
    Value<String?>? reservedUsername,
    Value<int?>? reservedUntilMs,
    Value<String>? colorRing,
    Value<String>? lockMode,
    Value<String>? lockAfter,
    Value<bool>? active,
  }) {
    return LocalAccountsCompanion(
      id: id ?? this.id,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      accountId: accountId ?? this.accountId,
      deviceId: deviceId ?? this.deviceId,
      identitySecret: identitySecret ?? this.identitySecret,
      prekeySecrets: prekeySecrets ?? this.prekeySecrets,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      usernameChangedAtMs: usernameChangedAtMs ?? this.usernameChangedAtMs,
      reservedUsername: reservedUsername ?? this.reservedUsername,
      reservedUntilMs: reservedUntilMs ?? this.reservedUntilMs,
      colorRing: colorRing ?? this.colorRing,
      lockMode: lockMode ?? this.lockMode,
      lockAfter: lockAfter ?? this.lockAfter,
      active: active ?? this.active,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (identitySecret.present) {
      map['identity_secret'] = Variable<Uint8List>(identitySecret.value);
    }
    if (prekeySecrets.present) {
      map['prekey_secrets'] = Variable<Uint8List>(prekeySecrets.value);
    }
    if (accessToken.present) {
      map['access_token'] = Variable<String>(accessToken.value);
    }
    if (refreshToken.present) {
      map['refresh_token'] = Variable<String>(refreshToken.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (usernameChangedAtMs.present) {
      map['username_changed_at_ms'] = Variable<int>(usernameChangedAtMs.value);
    }
    if (reservedUsername.present) {
      map['reserved_username'] = Variable<String>(reservedUsername.value);
    }
    if (reservedUntilMs.present) {
      map['reserved_until_ms'] = Variable<int>(reservedUntilMs.value);
    }
    if (colorRing.present) {
      map['color_ring'] = Variable<String>(colorRing.value);
    }
    if (lockMode.present) {
      map['lock_mode'] = Variable<String>(lockMode.value);
    }
    if (lockAfter.present) {
      map['lock_after'] = Variable<String>(lockAfter.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalAccountsCompanion(')
          ..write('id: $id, ')
          ..write('username: $username, ')
          ..write('displayName: $displayName, ')
          ..write('accountId: $accountId, ')
          ..write('deviceId: $deviceId, ')
          ..write('identitySecret: $identitySecret, ')
          ..write('prekeySecrets: $prekeySecrets, ')
          ..write('accessToken: $accessToken, ')
          ..write('refreshToken: $refreshToken, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('usernameChangedAtMs: $usernameChangedAtMs, ')
          ..write('reservedUsername: $reservedUsername, ')
          ..write('reservedUntilMs: $reservedUntilMs, ')
          ..write('colorRing: $colorRing, ')
          ..write('lockMode: $lockMode, ')
          ..write('lockAfter: $lockAfter, ')
          ..write('active: $active')
          ..write(')'))
        .toString();
  }
}

class $AgeProfilesTable extends AgeProfiles
    with TableInfo<$AgeProfilesTable, AgeProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AgeProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dateOfBirthMeta = const VerificationMeta(
    'dateOfBirth',
  );
  @override
  late final GeneratedColumn<String> dateOfBirth = GeneratedColumn<String>(
    'date_of_birth',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ageBandMeta = const VerificationMeta(
    'ageBand',
  );
  @override
  late final GeneratedColumn<String> ageBand = GeneratedColumn<String>(
    'age_band',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _defaultsJsonMeta = const VerificationMeta(
    'defaultsJson',
  );
  @override
  late final GeneratedColumn<String> defaultsJson = GeneratedColumn<String>(
    'defaults_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _setAtMsMeta = const VerificationMeta(
    'setAtMs',
  );
  @override
  late final GeneratedColumn<int> setAtMs = GeneratedColumn<int>(
    'set_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    dateOfBirth,
    ageBand,
    defaultsJson,
    setAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'age_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<AgeProfile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('date_of_birth')) {
      context.handle(
        _dateOfBirthMeta,
        dateOfBirth.isAcceptableOrUnknown(
          data['date_of_birth']!,
          _dateOfBirthMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dateOfBirthMeta);
    }
    if (data.containsKey('age_band')) {
      context.handle(
        _ageBandMeta,
        ageBand.isAcceptableOrUnknown(data['age_band']!, _ageBandMeta),
      );
    } else if (isInserting) {
      context.missing(_ageBandMeta);
    }
    if (data.containsKey('defaults_json')) {
      context.handle(
        _defaultsJsonMeta,
        defaultsJson.isAcceptableOrUnknown(
          data['defaults_json']!,
          _defaultsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_defaultsJsonMeta);
    }
    if (data.containsKey('set_at_ms')) {
      context.handle(
        _setAtMsMeta,
        setAtMs.isAcceptableOrUnknown(data['set_at_ms']!, _setAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_setAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AgeProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AgeProfile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      dateOfBirth: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_of_birth'],
      )!,
      ageBand: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}age_band'],
      )!,
      defaultsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}defaults_json'],
      )!,
      setAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}set_at_ms'],
      )!,
    );
  }

  @override
  $AgeProfilesTable createAlias(String alias) {
    return $AgeProfilesTable(attachedDatabase, alias);
  }
}

class AgeProfile extends DataClass implements Insertable<AgeProfile> {
  final int id;
  final String dateOfBirth;
  final String ageBand;
  final String defaultsJson;
  final int setAtMs;
  const AgeProfile({
    required this.id,
    required this.dateOfBirth,
    required this.ageBand,
    required this.defaultsJson,
    required this.setAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['date_of_birth'] = Variable<String>(dateOfBirth);
    map['age_band'] = Variable<String>(ageBand);
    map['defaults_json'] = Variable<String>(defaultsJson);
    map['set_at_ms'] = Variable<int>(setAtMs);
    return map;
  }

  AgeProfilesCompanion toCompanion(bool nullToAbsent) {
    return AgeProfilesCompanion(
      id: Value(id),
      dateOfBirth: Value(dateOfBirth),
      ageBand: Value(ageBand),
      defaultsJson: Value(defaultsJson),
      setAtMs: Value(setAtMs),
    );
  }

  factory AgeProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AgeProfile(
      id: serializer.fromJson<int>(json['id']),
      dateOfBirth: serializer.fromJson<String>(json['dateOfBirth']),
      ageBand: serializer.fromJson<String>(json['ageBand']),
      defaultsJson: serializer.fromJson<String>(json['defaultsJson']),
      setAtMs: serializer.fromJson<int>(json['setAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'dateOfBirth': serializer.toJson<String>(dateOfBirth),
      'ageBand': serializer.toJson<String>(ageBand),
      'defaultsJson': serializer.toJson<String>(defaultsJson),
      'setAtMs': serializer.toJson<int>(setAtMs),
    };
  }

  AgeProfile copyWith({
    int? id,
    String? dateOfBirth,
    String? ageBand,
    String? defaultsJson,
    int? setAtMs,
  }) => AgeProfile(
    id: id ?? this.id,
    dateOfBirth: dateOfBirth ?? this.dateOfBirth,
    ageBand: ageBand ?? this.ageBand,
    defaultsJson: defaultsJson ?? this.defaultsJson,
    setAtMs: setAtMs ?? this.setAtMs,
  );
  AgeProfile copyWithCompanion(AgeProfilesCompanion data) {
    return AgeProfile(
      id: data.id.present ? data.id.value : this.id,
      dateOfBirth: data.dateOfBirth.present
          ? data.dateOfBirth.value
          : this.dateOfBirth,
      ageBand: data.ageBand.present ? data.ageBand.value : this.ageBand,
      defaultsJson: data.defaultsJson.present
          ? data.defaultsJson.value
          : this.defaultsJson,
      setAtMs: data.setAtMs.present ? data.setAtMs.value : this.setAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AgeProfile(')
          ..write('id: $id, ')
          ..write('dateOfBirth: $dateOfBirth, ')
          ..write('ageBand: $ageBand, ')
          ..write('defaultsJson: $defaultsJson, ')
          ..write('setAtMs: $setAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, dateOfBirth, ageBand, defaultsJson, setAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AgeProfile &&
          other.id == this.id &&
          other.dateOfBirth == this.dateOfBirth &&
          other.ageBand == this.ageBand &&
          other.defaultsJson == this.defaultsJson &&
          other.setAtMs == this.setAtMs);
}

class AgeProfilesCompanion extends UpdateCompanion<AgeProfile> {
  final Value<int> id;
  final Value<String> dateOfBirth;
  final Value<String> ageBand;
  final Value<String> defaultsJson;
  final Value<int> setAtMs;
  const AgeProfilesCompanion({
    this.id = const Value.absent(),
    this.dateOfBirth = const Value.absent(),
    this.ageBand = const Value.absent(),
    this.defaultsJson = const Value.absent(),
    this.setAtMs = const Value.absent(),
  });
  AgeProfilesCompanion.insert({
    this.id = const Value.absent(),
    required String dateOfBirth,
    required String ageBand,
    required String defaultsJson,
    required int setAtMs,
  }) : dateOfBirth = Value(dateOfBirth),
       ageBand = Value(ageBand),
       defaultsJson = Value(defaultsJson),
       setAtMs = Value(setAtMs);
  static Insertable<AgeProfile> custom({
    Expression<int>? id,
    Expression<String>? dateOfBirth,
    Expression<String>? ageBand,
    Expression<String>? defaultsJson,
    Expression<int>? setAtMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (dateOfBirth != null) 'date_of_birth': dateOfBirth,
      if (ageBand != null) 'age_band': ageBand,
      if (defaultsJson != null) 'defaults_json': defaultsJson,
      if (setAtMs != null) 'set_at_ms': setAtMs,
    });
  }

  AgeProfilesCompanion copyWith({
    Value<int>? id,
    Value<String>? dateOfBirth,
    Value<String>? ageBand,
    Value<String>? defaultsJson,
    Value<int>? setAtMs,
  }) {
    return AgeProfilesCompanion(
      id: id ?? this.id,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      ageBand: ageBand ?? this.ageBand,
      defaultsJson: defaultsJson ?? this.defaultsJson,
      setAtMs: setAtMs ?? this.setAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (dateOfBirth.present) {
      map['date_of_birth'] = Variable<String>(dateOfBirth.value);
    }
    if (ageBand.present) {
      map['age_band'] = Variable<String>(ageBand.value);
    }
    if (defaultsJson.present) {
      map['defaults_json'] = Variable<String>(defaultsJson.value);
    }
    if (setAtMs.present) {
      map['set_at_ms'] = Variable<int>(setAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AgeProfilesCompanion(')
          ..write('id: $id, ')
          ..write('dateOfBirth: $dateOfBirth, ')
          ..write('ageBand: $ageBand, ')
          ..write('defaultsJson: $defaultsJson, ')
          ..write('setAtMs: $setAtMs')
          ..write(')'))
        .toString();
  }
}

class $ProfilesTable extends Profiles with TableInfo<$ProfilesTable, Profile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bioMeta = const VerificationMeta('bio');
  @override
  late final GeneratedColumn<String> bio = GeneratedColumn<String>(
    'bio',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usernameMeta = const VerificationMeta(
    'username',
  );
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
    'username',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _photoMeta = const VerificationMeta('photo');
  @override
  late final GeneratedColumn<Uint8List> photo = GeneratedColumn<Uint8List>(
    'photo',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameVisibilityMeta = const VerificationMeta(
    'nameVisibility',
  );
  @override
  late final GeneratedColumn<String> nameVisibility = GeneratedColumn<String>(
    'name_visibility',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _photoVisibilityMeta = const VerificationMeta(
    'photoVisibility',
  );
  @override
  late final GeneratedColumn<String> photoVisibility = GeneratedColumn<String>(
    'photo_visibility',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bioVisibilityMeta = const VerificationMeta(
    'bioVisibility',
  );
  @override
  late final GeneratedColumn<String> bioVisibility = GeneratedColumn<String>(
    'bio_visibility',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accentIdMeta = const VerificationMeta(
    'accentId',
  );
  @override
  late final GeneratedColumn<String> accentId = GeneratedColumn<String>(
    'accent_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bannerIdMeta = const VerificationMeta(
    'bannerId',
  );
  @override
  late final GeneratedColumn<String> bannerId = GeneratedColumn<String>(
    'banner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _linksJsonMeta = const VerificationMeta(
    'linksJson',
  );
  @override
  late final GeneratedColumn<String> linksJson = GeneratedColumn<String>(
    'links_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _audioPathMeta = const VerificationMeta(
    'audioPath',
  );
  @override
  late final GeneratedColumn<String> audioPath = GeneratedColumn<String>(
    'audio_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _audioDurationMsMeta = const VerificationMeta(
    'audioDurationMs',
  );
  @override
  late final GeneratedColumn<int> audioDurationMs = GeneratedColumn<int>(
    'audio_duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _audioVisibilityMeta = const VerificationMeta(
    'audioVisibility',
  );
  @override
  late final GeneratedColumn<String> audioVisibility = GeneratedColumn<String>(
    'audio_visibility',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    bio,
    username,
    photo,
    nameVisibility,
    photoVisibility,
    bioVisibility,
    accentId,
    bannerId,
    linksJson,
    audioPath,
    audioDurationMs,
    audioVisibility,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<Profile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('bio')) {
      context.handle(
        _bioMeta,
        bio.isAcceptableOrUnknown(data['bio']!, _bioMeta),
      );
    } else if (isInserting) {
      context.missing(_bioMeta);
    }
    if (data.containsKey('username')) {
      context.handle(
        _usernameMeta,
        username.isAcceptableOrUnknown(data['username']!, _usernameMeta),
      );
    } else if (isInserting) {
      context.missing(_usernameMeta);
    }
    if (data.containsKey('photo')) {
      context.handle(
        _photoMeta,
        photo.isAcceptableOrUnknown(data['photo']!, _photoMeta),
      );
    }
    if (data.containsKey('name_visibility')) {
      context.handle(
        _nameVisibilityMeta,
        nameVisibility.isAcceptableOrUnknown(
          data['name_visibility']!,
          _nameVisibilityMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nameVisibilityMeta);
    }
    if (data.containsKey('photo_visibility')) {
      context.handle(
        _photoVisibilityMeta,
        photoVisibility.isAcceptableOrUnknown(
          data['photo_visibility']!,
          _photoVisibilityMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_photoVisibilityMeta);
    }
    if (data.containsKey('bio_visibility')) {
      context.handle(
        _bioVisibilityMeta,
        bioVisibility.isAcceptableOrUnknown(
          data['bio_visibility']!,
          _bioVisibilityMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_bioVisibilityMeta);
    }
    if (data.containsKey('accent_id')) {
      context.handle(
        _accentIdMeta,
        accentId.isAcceptableOrUnknown(data['accent_id']!, _accentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accentIdMeta);
    }
    if (data.containsKey('banner_id')) {
      context.handle(
        _bannerIdMeta,
        bannerId.isAcceptableOrUnknown(data['banner_id']!, _bannerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bannerIdMeta);
    }
    if (data.containsKey('links_json')) {
      context.handle(
        _linksJsonMeta,
        linksJson.isAcceptableOrUnknown(data['links_json']!, _linksJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_linksJsonMeta);
    }
    if (data.containsKey('audio_path')) {
      context.handle(
        _audioPathMeta,
        audioPath.isAcceptableOrUnknown(data['audio_path']!, _audioPathMeta),
      );
    }
    if (data.containsKey('audio_duration_ms')) {
      context.handle(
        _audioDurationMsMeta,
        audioDurationMs.isAcceptableOrUnknown(
          data['audio_duration_ms']!,
          _audioDurationMsMeta,
        ),
      );
    }
    if (data.containsKey('audio_visibility')) {
      context.handle(
        _audioVisibilityMeta,
        audioVisibility.isAcceptableOrUnknown(
          data['audio_visibility']!,
          _audioVisibilityMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_audioVisibilityMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Profile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Profile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      bio: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bio'],
      )!,
      username: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}username'],
      )!,
      photo: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}photo'],
      ),
      nameVisibility: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_visibility'],
      )!,
      photoVisibility: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_visibility'],
      )!,
      bioVisibility: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bio_visibility'],
      )!,
      accentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}accent_id'],
      )!,
      bannerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}banner_id'],
      )!,
      linksJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}links_json'],
      )!,
      audioPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audio_path'],
      ),
      audioDurationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}audio_duration_ms'],
      ),
      audioVisibility: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audio_visibility'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  $ProfilesTable createAlias(String alias) {
    return $ProfilesTable(attachedDatabase, alias);
  }
}

class Profile extends DataClass implements Insertable<Profile> {
  final int id;
  final String displayName;
  final String bio;
  final String username;
  final Uint8List? photo;
  final String nameVisibility;
  final String photoVisibility;
  final String bioVisibility;
  final String accentId;
  final String bannerId;
  final String linksJson;
  final String? audioPath;
  final int? audioDurationMs;
  final String audioVisibility;
  final int updatedAtMs;
  const Profile({
    required this.id,
    required this.displayName,
    required this.bio,
    required this.username,
    this.photo,
    required this.nameVisibility,
    required this.photoVisibility,
    required this.bioVisibility,
    required this.accentId,
    required this.bannerId,
    required this.linksJson,
    this.audioPath,
    this.audioDurationMs,
    required this.audioVisibility,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['display_name'] = Variable<String>(displayName);
    map['bio'] = Variable<String>(bio);
    map['username'] = Variable<String>(username);
    if (!nullToAbsent || photo != null) {
      map['photo'] = Variable<Uint8List>(photo);
    }
    map['name_visibility'] = Variable<String>(nameVisibility);
    map['photo_visibility'] = Variable<String>(photoVisibility);
    map['bio_visibility'] = Variable<String>(bioVisibility);
    map['accent_id'] = Variable<String>(accentId);
    map['banner_id'] = Variable<String>(bannerId);
    map['links_json'] = Variable<String>(linksJson);
    if (!nullToAbsent || audioPath != null) {
      map['audio_path'] = Variable<String>(audioPath);
    }
    if (!nullToAbsent || audioDurationMs != null) {
      map['audio_duration_ms'] = Variable<int>(audioDurationMs);
    }
    map['audio_visibility'] = Variable<String>(audioVisibility);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  ProfilesCompanion toCompanion(bool nullToAbsent) {
    return ProfilesCompanion(
      id: Value(id),
      displayName: Value(displayName),
      bio: Value(bio),
      username: Value(username),
      photo: photo == null && nullToAbsent
          ? const Value.absent()
          : Value(photo),
      nameVisibility: Value(nameVisibility),
      photoVisibility: Value(photoVisibility),
      bioVisibility: Value(bioVisibility),
      accentId: Value(accentId),
      bannerId: Value(bannerId),
      linksJson: Value(linksJson),
      audioPath: audioPath == null && nullToAbsent
          ? const Value.absent()
          : Value(audioPath),
      audioDurationMs: audioDurationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(audioDurationMs),
      audioVisibility: Value(audioVisibility),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory Profile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Profile(
      id: serializer.fromJson<int>(json['id']),
      displayName: serializer.fromJson<String>(json['displayName']),
      bio: serializer.fromJson<String>(json['bio']),
      username: serializer.fromJson<String>(json['username']),
      photo: serializer.fromJson<Uint8List?>(json['photo']),
      nameVisibility: serializer.fromJson<String>(json['nameVisibility']),
      photoVisibility: serializer.fromJson<String>(json['photoVisibility']),
      bioVisibility: serializer.fromJson<String>(json['bioVisibility']),
      accentId: serializer.fromJson<String>(json['accentId']),
      bannerId: serializer.fromJson<String>(json['bannerId']),
      linksJson: serializer.fromJson<String>(json['linksJson']),
      audioPath: serializer.fromJson<String?>(json['audioPath']),
      audioDurationMs: serializer.fromJson<int?>(json['audioDurationMs']),
      audioVisibility: serializer.fromJson<String>(json['audioVisibility']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'displayName': serializer.toJson<String>(displayName),
      'bio': serializer.toJson<String>(bio),
      'username': serializer.toJson<String>(username),
      'photo': serializer.toJson<Uint8List?>(photo),
      'nameVisibility': serializer.toJson<String>(nameVisibility),
      'photoVisibility': serializer.toJson<String>(photoVisibility),
      'bioVisibility': serializer.toJson<String>(bioVisibility),
      'accentId': serializer.toJson<String>(accentId),
      'bannerId': serializer.toJson<String>(bannerId),
      'linksJson': serializer.toJson<String>(linksJson),
      'audioPath': serializer.toJson<String?>(audioPath),
      'audioDurationMs': serializer.toJson<int?>(audioDurationMs),
      'audioVisibility': serializer.toJson<String>(audioVisibility),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  Profile copyWith({
    int? id,
    String? displayName,
    String? bio,
    String? username,
    Value<Uint8List?> photo = const Value.absent(),
    String? nameVisibility,
    String? photoVisibility,
    String? bioVisibility,
    String? accentId,
    String? bannerId,
    String? linksJson,
    Value<String?> audioPath = const Value.absent(),
    Value<int?> audioDurationMs = const Value.absent(),
    String? audioVisibility,
    int? updatedAtMs,
  }) => Profile(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    bio: bio ?? this.bio,
    username: username ?? this.username,
    photo: photo.present ? photo.value : this.photo,
    nameVisibility: nameVisibility ?? this.nameVisibility,
    photoVisibility: photoVisibility ?? this.photoVisibility,
    bioVisibility: bioVisibility ?? this.bioVisibility,
    accentId: accentId ?? this.accentId,
    bannerId: bannerId ?? this.bannerId,
    linksJson: linksJson ?? this.linksJson,
    audioPath: audioPath.present ? audioPath.value : this.audioPath,
    audioDurationMs: audioDurationMs.present
        ? audioDurationMs.value
        : this.audioDurationMs,
    audioVisibility: audioVisibility ?? this.audioVisibility,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  Profile copyWithCompanion(ProfilesCompanion data) {
    return Profile(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      bio: data.bio.present ? data.bio.value : this.bio,
      username: data.username.present ? data.username.value : this.username,
      photo: data.photo.present ? data.photo.value : this.photo,
      nameVisibility: data.nameVisibility.present
          ? data.nameVisibility.value
          : this.nameVisibility,
      photoVisibility: data.photoVisibility.present
          ? data.photoVisibility.value
          : this.photoVisibility,
      bioVisibility: data.bioVisibility.present
          ? data.bioVisibility.value
          : this.bioVisibility,
      accentId: data.accentId.present ? data.accentId.value : this.accentId,
      bannerId: data.bannerId.present ? data.bannerId.value : this.bannerId,
      linksJson: data.linksJson.present ? data.linksJson.value : this.linksJson,
      audioPath: data.audioPath.present ? data.audioPath.value : this.audioPath,
      audioDurationMs: data.audioDurationMs.present
          ? data.audioDurationMs.value
          : this.audioDurationMs,
      audioVisibility: data.audioVisibility.present
          ? data.audioVisibility.value
          : this.audioVisibility,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Profile(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('bio: $bio, ')
          ..write('username: $username, ')
          ..write('photo: $photo, ')
          ..write('nameVisibility: $nameVisibility, ')
          ..write('photoVisibility: $photoVisibility, ')
          ..write('bioVisibility: $bioVisibility, ')
          ..write('accentId: $accentId, ')
          ..write('bannerId: $bannerId, ')
          ..write('linksJson: $linksJson, ')
          ..write('audioPath: $audioPath, ')
          ..write('audioDurationMs: $audioDurationMs, ')
          ..write('audioVisibility: $audioVisibility, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    displayName,
    bio,
    username,
    $driftBlobEquality.hash(photo),
    nameVisibility,
    photoVisibility,
    bioVisibility,
    accentId,
    bannerId,
    linksJson,
    audioPath,
    audioDurationMs,
    audioVisibility,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Profile &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.bio == this.bio &&
          other.username == this.username &&
          $driftBlobEquality.equals(other.photo, this.photo) &&
          other.nameVisibility == this.nameVisibility &&
          other.photoVisibility == this.photoVisibility &&
          other.bioVisibility == this.bioVisibility &&
          other.accentId == this.accentId &&
          other.bannerId == this.bannerId &&
          other.linksJson == this.linksJson &&
          other.audioPath == this.audioPath &&
          other.audioDurationMs == this.audioDurationMs &&
          other.audioVisibility == this.audioVisibility &&
          other.updatedAtMs == this.updatedAtMs);
}

class ProfilesCompanion extends UpdateCompanion<Profile> {
  final Value<int> id;
  final Value<String> displayName;
  final Value<String> bio;
  final Value<String> username;
  final Value<Uint8List?> photo;
  final Value<String> nameVisibility;
  final Value<String> photoVisibility;
  final Value<String> bioVisibility;
  final Value<String> accentId;
  final Value<String> bannerId;
  final Value<String> linksJson;
  final Value<String?> audioPath;
  final Value<int?> audioDurationMs;
  final Value<String> audioVisibility;
  final Value<int> updatedAtMs;
  const ProfilesCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.bio = const Value.absent(),
    this.username = const Value.absent(),
    this.photo = const Value.absent(),
    this.nameVisibility = const Value.absent(),
    this.photoVisibility = const Value.absent(),
    this.bioVisibility = const Value.absent(),
    this.accentId = const Value.absent(),
    this.bannerId = const Value.absent(),
    this.linksJson = const Value.absent(),
    this.audioPath = const Value.absent(),
    this.audioDurationMs = const Value.absent(),
    this.audioVisibility = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
  });
  ProfilesCompanion.insert({
    this.id = const Value.absent(),
    required String displayName,
    required String bio,
    required String username,
    this.photo = const Value.absent(),
    required String nameVisibility,
    required String photoVisibility,
    required String bioVisibility,
    required String accentId,
    required String bannerId,
    required String linksJson,
    this.audioPath = const Value.absent(),
    this.audioDurationMs = const Value.absent(),
    required String audioVisibility,
    required int updatedAtMs,
  }) : displayName = Value(displayName),
       bio = Value(bio),
       username = Value(username),
       nameVisibility = Value(nameVisibility),
       photoVisibility = Value(photoVisibility),
       bioVisibility = Value(bioVisibility),
       accentId = Value(accentId),
       bannerId = Value(bannerId),
       linksJson = Value(linksJson),
       audioVisibility = Value(audioVisibility),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<Profile> custom({
    Expression<int>? id,
    Expression<String>? displayName,
    Expression<String>? bio,
    Expression<String>? username,
    Expression<Uint8List>? photo,
    Expression<String>? nameVisibility,
    Expression<String>? photoVisibility,
    Expression<String>? bioVisibility,
    Expression<String>? accentId,
    Expression<String>? bannerId,
    Expression<String>? linksJson,
    Expression<String>? audioPath,
    Expression<int>? audioDurationMs,
    Expression<String>? audioVisibility,
    Expression<int>? updatedAtMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (bio != null) 'bio': bio,
      if (username != null) 'username': username,
      if (photo != null) 'photo': photo,
      if (nameVisibility != null) 'name_visibility': nameVisibility,
      if (photoVisibility != null) 'photo_visibility': photoVisibility,
      if (bioVisibility != null) 'bio_visibility': bioVisibility,
      if (accentId != null) 'accent_id': accentId,
      if (bannerId != null) 'banner_id': bannerId,
      if (linksJson != null) 'links_json': linksJson,
      if (audioPath != null) 'audio_path': audioPath,
      if (audioDurationMs != null) 'audio_duration_ms': audioDurationMs,
      if (audioVisibility != null) 'audio_visibility': audioVisibility,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
    });
  }

  ProfilesCompanion copyWith({
    Value<int>? id,
    Value<String>? displayName,
    Value<String>? bio,
    Value<String>? username,
    Value<Uint8List?>? photo,
    Value<String>? nameVisibility,
    Value<String>? photoVisibility,
    Value<String>? bioVisibility,
    Value<String>? accentId,
    Value<String>? bannerId,
    Value<String>? linksJson,
    Value<String?>? audioPath,
    Value<int?>? audioDurationMs,
    Value<String>? audioVisibility,
    Value<int>? updatedAtMs,
  }) {
    return ProfilesCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      bio: bio ?? this.bio,
      username: username ?? this.username,
      photo: photo ?? this.photo,
      nameVisibility: nameVisibility ?? this.nameVisibility,
      photoVisibility: photoVisibility ?? this.photoVisibility,
      bioVisibility: bioVisibility ?? this.bioVisibility,
      accentId: accentId ?? this.accentId,
      bannerId: bannerId ?? this.bannerId,
      linksJson: linksJson ?? this.linksJson,
      audioPath: audioPath ?? this.audioPath,
      audioDurationMs: audioDurationMs ?? this.audioDurationMs,
      audioVisibility: audioVisibility ?? this.audioVisibility,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (bio.present) {
      map['bio'] = Variable<String>(bio.value);
    }
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (photo.present) {
      map['photo'] = Variable<Uint8List>(photo.value);
    }
    if (nameVisibility.present) {
      map['name_visibility'] = Variable<String>(nameVisibility.value);
    }
    if (photoVisibility.present) {
      map['photo_visibility'] = Variable<String>(photoVisibility.value);
    }
    if (bioVisibility.present) {
      map['bio_visibility'] = Variable<String>(bioVisibility.value);
    }
    if (accentId.present) {
      map['accent_id'] = Variable<String>(accentId.value);
    }
    if (bannerId.present) {
      map['banner_id'] = Variable<String>(bannerId.value);
    }
    if (linksJson.present) {
      map['links_json'] = Variable<String>(linksJson.value);
    }
    if (audioPath.present) {
      map['audio_path'] = Variable<String>(audioPath.value);
    }
    if (audioDurationMs.present) {
      map['audio_duration_ms'] = Variable<int>(audioDurationMs.value);
    }
    if (audioVisibility.present) {
      map['audio_visibility'] = Variable<String>(audioVisibility.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfilesCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('bio: $bio, ')
          ..write('username: $username, ')
          ..write('photo: $photo, ')
          ..write('nameVisibility: $nameVisibility, ')
          ..write('photoVisibility: $photoVisibility, ')
          ..write('bioVisibility: $bioVisibility, ')
          ..write('accentId: $accentId, ')
          ..write('bannerId: $bannerId, ')
          ..write('linksJson: $linksJson, ')
          ..write('audioPath: $audioPath, ')
          ..write('audioDurationMs: $audioDurationMs, ')
          ..write('audioVisibility: $audioVisibility, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }
}

class $StatusesTable extends Statuses with TableInfo<$StatusesTable, Statuse> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StatusesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusTextMeta = const VerificationMeta(
    'statusText',
  );
  @override
  late final GeneratedColumn<String> statusText = GeneratedColumn<String>(
    'status_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _emojiMeta = const VerificationMeta('emoji');
  @override
  late final GeneratedColumn<String> emoji = GeneratedColumn<String>(
    'emoji',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endAtMsMeta = const VerificationMeta(
    'endAtMs',
  );
  @override
  late final GeneratedColumn<int> endAtMs = GeneratedColumn<int>(
    'end_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _audienceMeta = const VerificationMeta(
    'audience',
  );
  @override
  late final GeneratedColumn<String> audience = GeneratedColumn<String>(
    'audience',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _presetIdMeta = const VerificationMeta(
    'presetId',
  );
  @override
  late final GeneratedColumn<String> presetId = GeneratedColumn<String>(
    'preset_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _setAtMsMeta = const VerificationMeta(
    'setAtMs',
  );
  @override
  late final GeneratedColumn<int> setAtMs = GeneratedColumn<int>(
    'set_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    statusText,
    emoji,
    endAtMs,
    audience,
    source,
    presetId,
    setAtMs,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'statuses';
  @override
  VerificationContext validateIntegrity(
    Insertable<Statuse> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('status_text')) {
      context.handle(
        _statusTextMeta,
        statusText.isAcceptableOrUnknown(data['status_text']!, _statusTextMeta),
      );
    } else if (isInserting) {
      context.missing(_statusTextMeta);
    }
    if (data.containsKey('emoji')) {
      context.handle(
        _emojiMeta,
        emoji.isAcceptableOrUnknown(data['emoji']!, _emojiMeta),
      );
    } else if (isInserting) {
      context.missing(_emojiMeta);
    }
    if (data.containsKey('end_at_ms')) {
      context.handle(
        _endAtMsMeta,
        endAtMs.isAcceptableOrUnknown(data['end_at_ms']!, _endAtMsMeta),
      );
    }
    if (data.containsKey('audience')) {
      context.handle(
        _audienceMeta,
        audience.isAcceptableOrUnknown(data['audience']!, _audienceMeta),
      );
    } else if (isInserting) {
      context.missing(_audienceMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('preset_id')) {
      context.handle(
        _presetIdMeta,
        presetId.isAcceptableOrUnknown(data['preset_id']!, _presetIdMeta),
      );
    }
    if (data.containsKey('set_at_ms')) {
      context.handle(
        _setAtMsMeta,
        setAtMs.isAcceptableOrUnknown(data['set_at_ms']!, _setAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_setAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Statuse map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Statuse(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      statusText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status_text'],
      )!,
      emoji: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}emoji'],
      )!,
      endAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_at_ms'],
      ),
      audience: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audience'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      presetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preset_id'],
      ),
      setAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}set_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  $StatusesTable createAlias(String alias) {
    return $StatusesTable(attachedDatabase, alias);
  }
}

class Statuse extends DataClass implements Insertable<Statuse> {
  final int id;
  final String statusText;
  final String emoji;
  final int? endAtMs;
  final String audience;
  final String source;
  final String? presetId;
  final int setAtMs;
  final int updatedAtMs;
  const Statuse({
    required this.id,
    required this.statusText,
    required this.emoji,
    this.endAtMs,
    required this.audience,
    required this.source,
    this.presetId,
    required this.setAtMs,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['status_text'] = Variable<String>(statusText);
    map['emoji'] = Variable<String>(emoji);
    if (!nullToAbsent || endAtMs != null) {
      map['end_at_ms'] = Variable<int>(endAtMs);
    }
    map['audience'] = Variable<String>(audience);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || presetId != null) {
      map['preset_id'] = Variable<String>(presetId);
    }
    map['set_at_ms'] = Variable<int>(setAtMs);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  StatusesCompanion toCompanion(bool nullToAbsent) {
    return StatusesCompanion(
      id: Value(id),
      statusText: Value(statusText),
      emoji: Value(emoji),
      endAtMs: endAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(endAtMs),
      audience: Value(audience),
      source: Value(source),
      presetId: presetId == null && nullToAbsent
          ? const Value.absent()
          : Value(presetId),
      setAtMs: Value(setAtMs),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory Statuse.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Statuse(
      id: serializer.fromJson<int>(json['id']),
      statusText: serializer.fromJson<String>(json['statusText']),
      emoji: serializer.fromJson<String>(json['emoji']),
      endAtMs: serializer.fromJson<int?>(json['endAtMs']),
      audience: serializer.fromJson<String>(json['audience']),
      source: serializer.fromJson<String>(json['source']),
      presetId: serializer.fromJson<String?>(json['presetId']),
      setAtMs: serializer.fromJson<int>(json['setAtMs']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'statusText': serializer.toJson<String>(statusText),
      'emoji': serializer.toJson<String>(emoji),
      'endAtMs': serializer.toJson<int?>(endAtMs),
      'audience': serializer.toJson<String>(audience),
      'source': serializer.toJson<String>(source),
      'presetId': serializer.toJson<String?>(presetId),
      'setAtMs': serializer.toJson<int>(setAtMs),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  Statuse copyWith({
    int? id,
    String? statusText,
    String? emoji,
    Value<int?> endAtMs = const Value.absent(),
    String? audience,
    String? source,
    Value<String?> presetId = const Value.absent(),
    int? setAtMs,
    int? updatedAtMs,
  }) => Statuse(
    id: id ?? this.id,
    statusText: statusText ?? this.statusText,
    emoji: emoji ?? this.emoji,
    endAtMs: endAtMs.present ? endAtMs.value : this.endAtMs,
    audience: audience ?? this.audience,
    source: source ?? this.source,
    presetId: presetId.present ? presetId.value : this.presetId,
    setAtMs: setAtMs ?? this.setAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  Statuse copyWithCompanion(StatusesCompanion data) {
    return Statuse(
      id: data.id.present ? data.id.value : this.id,
      statusText: data.statusText.present
          ? data.statusText.value
          : this.statusText,
      emoji: data.emoji.present ? data.emoji.value : this.emoji,
      endAtMs: data.endAtMs.present ? data.endAtMs.value : this.endAtMs,
      audience: data.audience.present ? data.audience.value : this.audience,
      source: data.source.present ? data.source.value : this.source,
      presetId: data.presetId.present ? data.presetId.value : this.presetId,
      setAtMs: data.setAtMs.present ? data.setAtMs.value : this.setAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Statuse(')
          ..write('id: $id, ')
          ..write('statusText: $statusText, ')
          ..write('emoji: $emoji, ')
          ..write('endAtMs: $endAtMs, ')
          ..write('audience: $audience, ')
          ..write('source: $source, ')
          ..write('presetId: $presetId, ')
          ..write('setAtMs: $setAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    statusText,
    emoji,
    endAtMs,
    audience,
    source,
    presetId,
    setAtMs,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Statuse &&
          other.id == this.id &&
          other.statusText == this.statusText &&
          other.emoji == this.emoji &&
          other.endAtMs == this.endAtMs &&
          other.audience == this.audience &&
          other.source == this.source &&
          other.presetId == this.presetId &&
          other.setAtMs == this.setAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class StatusesCompanion extends UpdateCompanion<Statuse> {
  final Value<int> id;
  final Value<String> statusText;
  final Value<String> emoji;
  final Value<int?> endAtMs;
  final Value<String> audience;
  final Value<String> source;
  final Value<String?> presetId;
  final Value<int> setAtMs;
  final Value<int> updatedAtMs;
  const StatusesCompanion({
    this.id = const Value.absent(),
    this.statusText = const Value.absent(),
    this.emoji = const Value.absent(),
    this.endAtMs = const Value.absent(),
    this.audience = const Value.absent(),
    this.source = const Value.absent(),
    this.presetId = const Value.absent(),
    this.setAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
  });
  StatusesCompanion.insert({
    this.id = const Value.absent(),
    required String statusText,
    required String emoji,
    this.endAtMs = const Value.absent(),
    required String audience,
    required String source,
    this.presetId = const Value.absent(),
    required int setAtMs,
    required int updatedAtMs,
  }) : statusText = Value(statusText),
       emoji = Value(emoji),
       audience = Value(audience),
       source = Value(source),
       setAtMs = Value(setAtMs),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<Statuse> custom({
    Expression<int>? id,
    Expression<String>? statusText,
    Expression<String>? emoji,
    Expression<int>? endAtMs,
    Expression<String>? audience,
    Expression<String>? source,
    Expression<String>? presetId,
    Expression<int>? setAtMs,
    Expression<int>? updatedAtMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (statusText != null) 'status_text': statusText,
      if (emoji != null) 'emoji': emoji,
      if (endAtMs != null) 'end_at_ms': endAtMs,
      if (audience != null) 'audience': audience,
      if (source != null) 'source': source,
      if (presetId != null) 'preset_id': presetId,
      if (setAtMs != null) 'set_at_ms': setAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
    });
  }

  StatusesCompanion copyWith({
    Value<int>? id,
    Value<String>? statusText,
    Value<String>? emoji,
    Value<int?>? endAtMs,
    Value<String>? audience,
    Value<String>? source,
    Value<String?>? presetId,
    Value<int>? setAtMs,
    Value<int>? updatedAtMs,
  }) {
    return StatusesCompanion(
      id: id ?? this.id,
      statusText: statusText ?? this.statusText,
      emoji: emoji ?? this.emoji,
      endAtMs: endAtMs ?? this.endAtMs,
      audience: audience ?? this.audience,
      source: source ?? this.source,
      presetId: presetId ?? this.presetId,
      setAtMs: setAtMs ?? this.setAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (statusText.present) {
      map['status_text'] = Variable<String>(statusText.value);
    }
    if (emoji.present) {
      map['emoji'] = Variable<String>(emoji.value);
    }
    if (endAtMs.present) {
      map['end_at_ms'] = Variable<int>(endAtMs.value);
    }
    if (audience.present) {
      map['audience'] = Variable<String>(audience.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (presetId.present) {
      map['preset_id'] = Variable<String>(presetId.value);
    }
    if (setAtMs.present) {
      map['set_at_ms'] = Variable<int>(setAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StatusesCompanion(')
          ..write('id: $id, ')
          ..write('statusText: $statusText, ')
          ..write('emoji: $emoji, ')
          ..write('endAtMs: $endAtMs, ')
          ..write('audience: $audience, ')
          ..write('source: $source, ')
          ..write('presetId: $presetId, ')
          ..write('setAtMs: $setAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }
}

class $RecoveryKeysTable extends RecoveryKeys
    with TableInfo<$RecoveryKeysTable, RecoveryKey> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecoveryKeysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _phraseMeta = const VerificationMeta('phrase');
  @override
  late final GeneratedColumn<String> phrase = GeneratedColumn<String>(
    'phrase',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, phrase, createdAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recovery_keys';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecoveryKey> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('phrase')) {
      context.handle(
        _phraseMeta,
        phrase.isAcceptableOrUnknown(data['phrase']!, _phraseMeta),
      );
    } else if (isInserting) {
      context.missing(_phraseMeta);
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecoveryKey map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecoveryKey(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      phrase: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phrase'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
    );
  }

  @override
  $RecoveryKeysTable createAlias(String alias) {
    return $RecoveryKeysTable(attachedDatabase, alias);
  }
}

class RecoveryKey extends DataClass implements Insertable<RecoveryKey> {
  final int id;
  final String phrase;
  final int createdAtMs;
  const RecoveryKey({
    required this.id,
    required this.phrase,
    required this.createdAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['phrase'] = Variable<String>(phrase);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  RecoveryKeysCompanion toCompanion(bool nullToAbsent) {
    return RecoveryKeysCompanion(
      id: Value(id),
      phrase: Value(phrase),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory RecoveryKey.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecoveryKey(
      id: serializer.fromJson<int>(json['id']),
      phrase: serializer.fromJson<String>(json['phrase']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'phrase': serializer.toJson<String>(phrase),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
    };
  }

  RecoveryKey copyWith({int? id, String? phrase, int? createdAtMs}) =>
      RecoveryKey(
        id: id ?? this.id,
        phrase: phrase ?? this.phrase,
        createdAtMs: createdAtMs ?? this.createdAtMs,
      );
  RecoveryKey copyWithCompanion(RecoveryKeysCompanion data) {
    return RecoveryKey(
      id: data.id.present ? data.id.value : this.id,
      phrase: data.phrase.present ? data.phrase.value : this.phrase,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecoveryKey(')
          ..write('id: $id, ')
          ..write('phrase: $phrase, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, phrase, createdAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecoveryKey &&
          other.id == this.id &&
          other.phrase == this.phrase &&
          other.createdAtMs == this.createdAtMs);
}

class RecoveryKeysCompanion extends UpdateCompanion<RecoveryKey> {
  final Value<int> id;
  final Value<String> phrase;
  final Value<int> createdAtMs;
  const RecoveryKeysCompanion({
    this.id = const Value.absent(),
    this.phrase = const Value.absent(),
    this.createdAtMs = const Value.absent(),
  });
  RecoveryKeysCompanion.insert({
    this.id = const Value.absent(),
    required String phrase,
    required int createdAtMs,
  }) : phrase = Value(phrase),
       createdAtMs = Value(createdAtMs);
  static Insertable<RecoveryKey> custom({
    Expression<int>? id,
    Expression<String>? phrase,
    Expression<int>? createdAtMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (phrase != null) 'phrase': phrase,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
    });
  }

  RecoveryKeysCompanion copyWith({
    Value<int>? id,
    Value<String>? phrase,
    Value<int>? createdAtMs,
  }) {
    return RecoveryKeysCompanion(
      id: id ?? this.id,
      phrase: phrase ?? this.phrase,
      createdAtMs: createdAtMs ?? this.createdAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (phrase.present) {
      map['phrase'] = Variable<String>(phrase.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecoveryKeysCompanion(')
          ..write('id: $id, ')
          ..write('phrase: $phrase, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }
}

class $ContactsTable extends Contacts with TableInfo<$ContactsTable, Contact> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ContactsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _usernameMeta = const VerificationMeta(
    'username',
  );
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
    'username',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addedAtMsMeta = const VerificationMeta(
    'addedAtMs',
  );
  @override
  late final GeneratedColumn<int> addedAtMs = GeneratedColumn<int>(
    'added_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nicknameMeta = const VerificationMeta(
    'nickname',
  );
  @override
  late final GeneratedColumn<String> nickname = GeneratedColumn<String>(
    'nickname',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _privateNoteMeta = const VerificationMeta(
    'privateNote',
  );
  @override
  late final GeneratedColumn<String> privateNote = GeneratedColumn<String>(
    'private_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesUpdatedAtMsMeta = const VerificationMeta(
    'notesUpdatedAtMs',
  );
  @override
  late final GeneratedColumn<int> notesUpdatedAtMs = GeneratedColumn<int>(
    'notes_updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _showDeliveredMeta = const VerificationMeta(
    'showDelivered',
  );
  @override
  late final GeneratedColumn<bool> showDelivered = GeneratedColumn<bool>(
    'show_delivered',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("show_delivered" IN (0, 1))',
    ),
  );
  static const VerificationMeta _showReadMeta = const VerificationMeta(
    'showRead',
  );
  @override
  late final GeneratedColumn<bool> showRead = GeneratedColumn<bool>(
    'show_read',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("show_read" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    username,
    displayName,
    source,
    addedAtMs,
    nickname,
    privateNote,
    notesUpdatedAtMs,
    showDelivered,
    showRead,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'contacts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Contact> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('username')) {
      context.handle(
        _usernameMeta,
        username.isAcceptableOrUnknown(data['username']!, _usernameMeta),
      );
    } else if (isInserting) {
      context.missing(_usernameMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('added_at_ms')) {
      context.handle(
        _addedAtMsMeta,
        addedAtMs.isAcceptableOrUnknown(data['added_at_ms']!, _addedAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMsMeta);
    }
    if (data.containsKey('nickname')) {
      context.handle(
        _nicknameMeta,
        nickname.isAcceptableOrUnknown(data['nickname']!, _nicknameMeta),
      );
    }
    if (data.containsKey('private_note')) {
      context.handle(
        _privateNoteMeta,
        privateNote.isAcceptableOrUnknown(
          data['private_note']!,
          _privateNoteMeta,
        ),
      );
    }
    if (data.containsKey('notes_updated_at_ms')) {
      context.handle(
        _notesUpdatedAtMsMeta,
        notesUpdatedAtMs.isAcceptableOrUnknown(
          data['notes_updated_at_ms']!,
          _notesUpdatedAtMsMeta,
        ),
      );
    }
    if (data.containsKey('show_delivered')) {
      context.handle(
        _showDeliveredMeta,
        showDelivered.isAcceptableOrUnknown(
          data['show_delivered']!,
          _showDeliveredMeta,
        ),
      );
    }
    if (data.containsKey('show_read')) {
      context.handle(
        _showReadMeta,
        showRead.isAcceptableOrUnknown(data['show_read']!, _showReadMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {username};
  @override
  Contact map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Contact(
      username: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}username'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      addedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}added_at_ms'],
      )!,
      nickname: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nickname'],
      ),
      privateNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}private_note'],
      ),
      notesUpdatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}notes_updated_at_ms'],
      )!,
      showDelivered: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}show_delivered'],
      ),
      showRead: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}show_read'],
      ),
    );
  }

  @override
  $ContactsTable createAlias(String alias) {
    return $ContactsTable(attachedDatabase, alias);
  }
}

class Contact extends DataClass implements Insertable<Contact> {
  final String username;
  final String displayName;
  final String source;
  final int addedAtMs;
  final String? nickname;
  final String? privateNote;
  final int notesUpdatedAtMs;
  final bool? showDelivered;
  final bool? showRead;
  const Contact({
    required this.username,
    required this.displayName,
    required this.source,
    required this.addedAtMs,
    this.nickname,
    this.privateNote,
    required this.notesUpdatedAtMs,
    this.showDelivered,
    this.showRead,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['username'] = Variable<String>(username);
    map['display_name'] = Variable<String>(displayName);
    map['source'] = Variable<String>(source);
    map['added_at_ms'] = Variable<int>(addedAtMs);
    if (!nullToAbsent || nickname != null) {
      map['nickname'] = Variable<String>(nickname);
    }
    if (!nullToAbsent || privateNote != null) {
      map['private_note'] = Variable<String>(privateNote);
    }
    map['notes_updated_at_ms'] = Variable<int>(notesUpdatedAtMs);
    if (!nullToAbsent || showDelivered != null) {
      map['show_delivered'] = Variable<bool>(showDelivered);
    }
    if (!nullToAbsent || showRead != null) {
      map['show_read'] = Variable<bool>(showRead);
    }
    return map;
  }

  ContactsCompanion toCompanion(bool nullToAbsent) {
    return ContactsCompanion(
      username: Value(username),
      displayName: Value(displayName),
      source: Value(source),
      addedAtMs: Value(addedAtMs),
      nickname: nickname == null && nullToAbsent
          ? const Value.absent()
          : Value(nickname),
      privateNote: privateNote == null && nullToAbsent
          ? const Value.absent()
          : Value(privateNote),
      notesUpdatedAtMs: Value(notesUpdatedAtMs),
      showDelivered: showDelivered == null && nullToAbsent
          ? const Value.absent()
          : Value(showDelivered),
      showRead: showRead == null && nullToAbsent
          ? const Value.absent()
          : Value(showRead),
    );
  }

  factory Contact.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Contact(
      username: serializer.fromJson<String>(json['username']),
      displayName: serializer.fromJson<String>(json['displayName']),
      source: serializer.fromJson<String>(json['source']),
      addedAtMs: serializer.fromJson<int>(json['addedAtMs']),
      nickname: serializer.fromJson<String?>(json['nickname']),
      privateNote: serializer.fromJson<String?>(json['privateNote']),
      notesUpdatedAtMs: serializer.fromJson<int>(json['notesUpdatedAtMs']),
      showDelivered: serializer.fromJson<bool?>(json['showDelivered']),
      showRead: serializer.fromJson<bool?>(json['showRead']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'username': serializer.toJson<String>(username),
      'displayName': serializer.toJson<String>(displayName),
      'source': serializer.toJson<String>(source),
      'addedAtMs': serializer.toJson<int>(addedAtMs),
      'nickname': serializer.toJson<String?>(nickname),
      'privateNote': serializer.toJson<String?>(privateNote),
      'notesUpdatedAtMs': serializer.toJson<int>(notesUpdatedAtMs),
      'showDelivered': serializer.toJson<bool?>(showDelivered),
      'showRead': serializer.toJson<bool?>(showRead),
    };
  }

  Contact copyWith({
    String? username,
    String? displayName,
    String? source,
    int? addedAtMs,
    Value<String?> nickname = const Value.absent(),
    Value<String?> privateNote = const Value.absent(),
    int? notesUpdatedAtMs,
    Value<bool?> showDelivered = const Value.absent(),
    Value<bool?> showRead = const Value.absent(),
  }) => Contact(
    username: username ?? this.username,
    displayName: displayName ?? this.displayName,
    source: source ?? this.source,
    addedAtMs: addedAtMs ?? this.addedAtMs,
    nickname: nickname.present ? nickname.value : this.nickname,
    privateNote: privateNote.present ? privateNote.value : this.privateNote,
    notesUpdatedAtMs: notesUpdatedAtMs ?? this.notesUpdatedAtMs,
    showDelivered: showDelivered.present
        ? showDelivered.value
        : this.showDelivered,
    showRead: showRead.present ? showRead.value : this.showRead,
  );
  Contact copyWithCompanion(ContactsCompanion data) {
    return Contact(
      username: data.username.present ? data.username.value : this.username,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      source: data.source.present ? data.source.value : this.source,
      addedAtMs: data.addedAtMs.present ? data.addedAtMs.value : this.addedAtMs,
      nickname: data.nickname.present ? data.nickname.value : this.nickname,
      privateNote: data.privateNote.present
          ? data.privateNote.value
          : this.privateNote,
      notesUpdatedAtMs: data.notesUpdatedAtMs.present
          ? data.notesUpdatedAtMs.value
          : this.notesUpdatedAtMs,
      showDelivered: data.showDelivered.present
          ? data.showDelivered.value
          : this.showDelivered,
      showRead: data.showRead.present ? data.showRead.value : this.showRead,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Contact(')
          ..write('username: $username, ')
          ..write('displayName: $displayName, ')
          ..write('source: $source, ')
          ..write('addedAtMs: $addedAtMs, ')
          ..write('nickname: $nickname, ')
          ..write('privateNote: $privateNote, ')
          ..write('notesUpdatedAtMs: $notesUpdatedAtMs, ')
          ..write('showDelivered: $showDelivered, ')
          ..write('showRead: $showRead')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    username,
    displayName,
    source,
    addedAtMs,
    nickname,
    privateNote,
    notesUpdatedAtMs,
    showDelivered,
    showRead,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Contact &&
          other.username == this.username &&
          other.displayName == this.displayName &&
          other.source == this.source &&
          other.addedAtMs == this.addedAtMs &&
          other.nickname == this.nickname &&
          other.privateNote == this.privateNote &&
          other.notesUpdatedAtMs == this.notesUpdatedAtMs &&
          other.showDelivered == this.showDelivered &&
          other.showRead == this.showRead);
}

class ContactsCompanion extends UpdateCompanion<Contact> {
  final Value<String> username;
  final Value<String> displayName;
  final Value<String> source;
  final Value<int> addedAtMs;
  final Value<String?> nickname;
  final Value<String?> privateNote;
  final Value<int> notesUpdatedAtMs;
  final Value<bool?> showDelivered;
  final Value<bool?> showRead;
  final Value<int> rowid;
  const ContactsCompanion({
    this.username = const Value.absent(),
    this.displayName = const Value.absent(),
    this.source = const Value.absent(),
    this.addedAtMs = const Value.absent(),
    this.nickname = const Value.absent(),
    this.privateNote = const Value.absent(),
    this.notesUpdatedAtMs = const Value.absent(),
    this.showDelivered = const Value.absent(),
    this.showRead = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ContactsCompanion.insert({
    required String username,
    required String displayName,
    required String source,
    required int addedAtMs,
    this.nickname = const Value.absent(),
    this.privateNote = const Value.absent(),
    this.notesUpdatedAtMs = const Value.absent(),
    this.showDelivered = const Value.absent(),
    this.showRead = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : username = Value(username),
       displayName = Value(displayName),
       source = Value(source),
       addedAtMs = Value(addedAtMs);
  static Insertable<Contact> custom({
    Expression<String>? username,
    Expression<String>? displayName,
    Expression<String>? source,
    Expression<int>? addedAtMs,
    Expression<String>? nickname,
    Expression<String>? privateNote,
    Expression<int>? notesUpdatedAtMs,
    Expression<bool>? showDelivered,
    Expression<bool>? showRead,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (username != null) 'username': username,
      if (displayName != null) 'display_name': displayName,
      if (source != null) 'source': source,
      if (addedAtMs != null) 'added_at_ms': addedAtMs,
      if (nickname != null) 'nickname': nickname,
      if (privateNote != null) 'private_note': privateNote,
      if (notesUpdatedAtMs != null) 'notes_updated_at_ms': notesUpdatedAtMs,
      if (showDelivered != null) 'show_delivered': showDelivered,
      if (showRead != null) 'show_read': showRead,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ContactsCompanion copyWith({
    Value<String>? username,
    Value<String>? displayName,
    Value<String>? source,
    Value<int>? addedAtMs,
    Value<String?>? nickname,
    Value<String?>? privateNote,
    Value<int>? notesUpdatedAtMs,
    Value<bool?>? showDelivered,
    Value<bool?>? showRead,
    Value<int>? rowid,
  }) {
    return ContactsCompanion(
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      source: source ?? this.source,
      addedAtMs: addedAtMs ?? this.addedAtMs,
      nickname: nickname ?? this.nickname,
      privateNote: privateNote ?? this.privateNote,
      notesUpdatedAtMs: notesUpdatedAtMs ?? this.notesUpdatedAtMs,
      showDelivered: showDelivered ?? this.showDelivered,
      showRead: showRead ?? this.showRead,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (addedAtMs.present) {
      map['added_at_ms'] = Variable<int>(addedAtMs.value);
    }
    if (nickname.present) {
      map['nickname'] = Variable<String>(nickname.value);
    }
    if (privateNote.present) {
      map['private_note'] = Variable<String>(privateNote.value);
    }
    if (notesUpdatedAtMs.present) {
      map['notes_updated_at_ms'] = Variable<int>(notesUpdatedAtMs.value);
    }
    if (showDelivered.present) {
      map['show_delivered'] = Variable<bool>(showDelivered.value);
    }
    if (showRead.present) {
      map['show_read'] = Variable<bool>(showRead.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ContactsCompanion(')
          ..write('username: $username, ')
          ..write('displayName: $displayName, ')
          ..write('source: $source, ')
          ..write('addedAtMs: $addedAtMs, ')
          ..write('nickname: $nickname, ')
          ..write('privateNote: $privateNote, ')
          ..write('notesUpdatedAtMs: $notesUpdatedAtMs, ')
          ..write('showDelivered: $showDelivered, ')
          ..write('showRead: $showRead, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MessageSessionsTable extends MessageSessions
    with TableInfo<$MessageSessionsTable, MessageSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessageSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _peerUsernameMeta = const VerificationMeta(
    'peerUsername',
  );
  @override
  late final GeneratedColumn<String> peerUsername = GeneratedColumn<String>(
    'peer_username',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _peerDeviceIdMeta = const VerificationMeta(
    'peerDeviceId',
  );
  @override
  late final GeneratedColumn<String> peerDeviceId = GeneratedColumn<String>(
    'peer_device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionBlobMeta = const VerificationMeta(
    'sessionBlob',
  );
  @override
  late final GeneratedColumn<Uint8List> sessionBlob =
      GeneratedColumn<Uint8List>(
        'session_blob',
        aliasedName,
        false,
        type: DriftSqlType.blob,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _pendingHandshakeMeta = const VerificationMeta(
    'pendingHandshake',
  );
  @override
  late final GeneratedColumn<Uint8List> pendingHandshake =
      GeneratedColumn<Uint8List>(
        'pending_handshake',
        aliasedName,
        true,
        type: DriftSqlType.blob,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    peerUsername,
    peerDeviceId,
    sessionBlob,
    pendingHandshake,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'message_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<MessageSession> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('peer_username')) {
      context.handle(
        _peerUsernameMeta,
        peerUsername.isAcceptableOrUnknown(
          data['peer_username']!,
          _peerUsernameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_peerUsernameMeta);
    }
    if (data.containsKey('peer_device_id')) {
      context.handle(
        _peerDeviceIdMeta,
        peerDeviceId.isAcceptableOrUnknown(
          data['peer_device_id']!,
          _peerDeviceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_peerDeviceIdMeta);
    }
    if (data.containsKey('session_blob')) {
      context.handle(
        _sessionBlobMeta,
        sessionBlob.isAcceptableOrUnknown(
          data['session_blob']!,
          _sessionBlobMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sessionBlobMeta);
    }
    if (data.containsKey('pending_handshake')) {
      context.handle(
        _pendingHandshakeMeta,
        pendingHandshake.isAcceptableOrUnknown(
          data['pending_handshake']!,
          _pendingHandshakeMeta,
        ),
      );
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {peerUsername, peerDeviceId};
  @override
  MessageSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MessageSession(
      peerUsername: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}peer_username'],
      )!,
      peerDeviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}peer_device_id'],
      )!,
      sessionBlob: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}session_blob'],
      )!,
      pendingHandshake: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}pending_handshake'],
      ),
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  $MessageSessionsTable createAlias(String alias) {
    return $MessageSessionsTable(attachedDatabase, alias);
  }
}

class MessageSession extends DataClass implements Insertable<MessageSession> {
  final String peerUsername;
  final String peerDeviceId;
  final Uint8List sessionBlob;
  final Uint8List? pendingHandshake;
  final int updatedAtMs;
  const MessageSession({
    required this.peerUsername,
    required this.peerDeviceId,
    required this.sessionBlob,
    this.pendingHandshake,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['peer_username'] = Variable<String>(peerUsername);
    map['peer_device_id'] = Variable<String>(peerDeviceId);
    map['session_blob'] = Variable<Uint8List>(sessionBlob);
    if (!nullToAbsent || pendingHandshake != null) {
      map['pending_handshake'] = Variable<Uint8List>(pendingHandshake);
    }
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  MessageSessionsCompanion toCompanion(bool nullToAbsent) {
    return MessageSessionsCompanion(
      peerUsername: Value(peerUsername),
      peerDeviceId: Value(peerDeviceId),
      sessionBlob: Value(sessionBlob),
      pendingHandshake: pendingHandshake == null && nullToAbsent
          ? const Value.absent()
          : Value(pendingHandshake),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory MessageSession.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MessageSession(
      peerUsername: serializer.fromJson<String>(json['peerUsername']),
      peerDeviceId: serializer.fromJson<String>(json['peerDeviceId']),
      sessionBlob: serializer.fromJson<Uint8List>(json['sessionBlob']),
      pendingHandshake: serializer.fromJson<Uint8List?>(
        json['pendingHandshake'],
      ),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'peerUsername': serializer.toJson<String>(peerUsername),
      'peerDeviceId': serializer.toJson<String>(peerDeviceId),
      'sessionBlob': serializer.toJson<Uint8List>(sessionBlob),
      'pendingHandshake': serializer.toJson<Uint8List?>(pendingHandshake),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  MessageSession copyWith({
    String? peerUsername,
    String? peerDeviceId,
    Uint8List? sessionBlob,
    Value<Uint8List?> pendingHandshake = const Value.absent(),
    int? updatedAtMs,
  }) => MessageSession(
    peerUsername: peerUsername ?? this.peerUsername,
    peerDeviceId: peerDeviceId ?? this.peerDeviceId,
    sessionBlob: sessionBlob ?? this.sessionBlob,
    pendingHandshake: pendingHandshake.present
        ? pendingHandshake.value
        : this.pendingHandshake,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  MessageSession copyWithCompanion(MessageSessionsCompanion data) {
    return MessageSession(
      peerUsername: data.peerUsername.present
          ? data.peerUsername.value
          : this.peerUsername,
      peerDeviceId: data.peerDeviceId.present
          ? data.peerDeviceId.value
          : this.peerDeviceId,
      sessionBlob: data.sessionBlob.present
          ? data.sessionBlob.value
          : this.sessionBlob,
      pendingHandshake: data.pendingHandshake.present
          ? data.pendingHandshake.value
          : this.pendingHandshake,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MessageSession(')
          ..write('peerUsername: $peerUsername, ')
          ..write('peerDeviceId: $peerDeviceId, ')
          ..write('sessionBlob: $sessionBlob, ')
          ..write('pendingHandshake: $pendingHandshake, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    peerUsername,
    peerDeviceId,
    $driftBlobEquality.hash(sessionBlob),
    $driftBlobEquality.hash(pendingHandshake),
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MessageSession &&
          other.peerUsername == this.peerUsername &&
          other.peerDeviceId == this.peerDeviceId &&
          $driftBlobEquality.equals(other.sessionBlob, this.sessionBlob) &&
          $driftBlobEquality.equals(
            other.pendingHandshake,
            this.pendingHandshake,
          ) &&
          other.updatedAtMs == this.updatedAtMs);
}

class MessageSessionsCompanion extends UpdateCompanion<MessageSession> {
  final Value<String> peerUsername;
  final Value<String> peerDeviceId;
  final Value<Uint8List> sessionBlob;
  final Value<Uint8List?> pendingHandshake;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const MessageSessionsCompanion({
    this.peerUsername = const Value.absent(),
    this.peerDeviceId = const Value.absent(),
    this.sessionBlob = const Value.absent(),
    this.pendingHandshake = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MessageSessionsCompanion.insert({
    required String peerUsername,
    required String peerDeviceId,
    required Uint8List sessionBlob,
    this.pendingHandshake = const Value.absent(),
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : peerUsername = Value(peerUsername),
       peerDeviceId = Value(peerDeviceId),
       sessionBlob = Value(sessionBlob),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<MessageSession> custom({
    Expression<String>? peerUsername,
    Expression<String>? peerDeviceId,
    Expression<Uint8List>? sessionBlob,
    Expression<Uint8List>? pendingHandshake,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (peerUsername != null) 'peer_username': peerUsername,
      if (peerDeviceId != null) 'peer_device_id': peerDeviceId,
      if (sessionBlob != null) 'session_blob': sessionBlob,
      if (pendingHandshake != null) 'pending_handshake': pendingHandshake,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MessageSessionsCompanion copyWith({
    Value<String>? peerUsername,
    Value<String>? peerDeviceId,
    Value<Uint8List>? sessionBlob,
    Value<Uint8List?>? pendingHandshake,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return MessageSessionsCompanion(
      peerUsername: peerUsername ?? this.peerUsername,
      peerDeviceId: peerDeviceId ?? this.peerDeviceId,
      sessionBlob: sessionBlob ?? this.sessionBlob,
      pendingHandshake: pendingHandshake ?? this.pendingHandshake,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (peerUsername.present) {
      map['peer_username'] = Variable<String>(peerUsername.value);
    }
    if (peerDeviceId.present) {
      map['peer_device_id'] = Variable<String>(peerDeviceId.value);
    }
    if (sessionBlob.present) {
      map['session_blob'] = Variable<Uint8List>(sessionBlob.value);
    }
    if (pendingHandshake.present) {
      map['pending_handshake'] = Variable<Uint8List>(pendingHandshake.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessageSessionsCompanion(')
          ..write('peerUsername: $peerUsername, ')
          ..write('peerDeviceId: $peerDeviceId, ')
          ..write('sessionBlob: $sessionBlob, ')
          ..write('pendingHandshake: $pendingHandshake, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChatFoldersTable extends ChatFolders
    with TableInfo<$ChatFoldersTable, ChatFolder> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChatFoldersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _autoRuleMeta = const VerificationMeta(
    'autoRule',
  );
  @override
  late final GeneratedColumn<String> autoRule = GeneratedColumn<String>(
    'auto_rule',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manual'),
  );
  static const VerificationMeta _labelIdMeta = const VerificationMeta(
    'labelId',
  );
  @override
  late final GeneratedColumn<String> labelId = GeneratedColumn<String>(
    'label_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _spaceIdMeta = const VerificationMeta(
    'spaceId',
  );
  @override
  late final GeneratedColumn<String> spaceId = GeneratedColumn<String>(
    'space_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('personal'),
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    icon,
    color,
    sortOrder,
    autoRule,
    labelId,
    spaceId,
    createdAtMs,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'chat_folders';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChatFolder> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    } else if (isInserting) {
      context.missing(_iconMeta);
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    } else if (isInserting) {
      context.missing(_colorMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('auto_rule')) {
      context.handle(
        _autoRuleMeta,
        autoRule.isAcceptableOrUnknown(data['auto_rule']!, _autoRuleMeta),
      );
    }
    if (data.containsKey('label_id')) {
      context.handle(
        _labelIdMeta,
        labelId.isAcceptableOrUnknown(data['label_id']!, _labelIdMeta),
      );
    }
    if (data.containsKey('space_id')) {
      context.handle(
        _spaceIdMeta,
        spaceId.isAcceptableOrUnknown(data['space_id']!, _spaceIdMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ChatFolder map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChatFolder(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      autoRule: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}auto_rule'],
      )!,
      labelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label_id'],
      ),
      spaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}space_id'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  $ChatFoldersTable createAlias(String alias) {
    return $ChatFoldersTable(attachedDatabase, alias);
  }
}

class ChatFolder extends DataClass implements Insertable<ChatFolder> {
  final String id;
  final String name;
  final String icon;
  final String color;
  final int sortOrder;
  final String autoRule;
  final String? labelId;
  final String spaceId;
  final int createdAtMs;
  final int updatedAtMs;
  const ChatFolder({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.sortOrder,
    required this.autoRule,
    this.labelId,
    required this.spaceId,
    required this.createdAtMs,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['icon'] = Variable<String>(icon);
    map['color'] = Variable<String>(color);
    map['sort_order'] = Variable<int>(sortOrder);
    map['auto_rule'] = Variable<String>(autoRule);
    if (!nullToAbsent || labelId != null) {
      map['label_id'] = Variable<String>(labelId);
    }
    map['space_id'] = Variable<String>(spaceId);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  ChatFoldersCompanion toCompanion(bool nullToAbsent) {
    return ChatFoldersCompanion(
      id: Value(id),
      name: Value(name),
      icon: Value(icon),
      color: Value(color),
      sortOrder: Value(sortOrder),
      autoRule: Value(autoRule),
      labelId: labelId == null && nullToAbsent
          ? const Value.absent()
          : Value(labelId),
      spaceId: Value(spaceId),
      createdAtMs: Value(createdAtMs),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory ChatFolder.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChatFolder(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String>(json['icon']),
      color: serializer.fromJson<String>(json['color']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      autoRule: serializer.fromJson<String>(json['autoRule']),
      labelId: serializer.fromJson<String?>(json['labelId']),
      spaceId: serializer.fromJson<String>(json['spaceId']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String>(icon),
      'color': serializer.toJson<String>(color),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'autoRule': serializer.toJson<String>(autoRule),
      'labelId': serializer.toJson<String?>(labelId),
      'spaceId': serializer.toJson<String>(spaceId),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  ChatFolder copyWith({
    String? id,
    String? name,
    String? icon,
    String? color,
    int? sortOrder,
    String? autoRule,
    Value<String?> labelId = const Value.absent(),
    String? spaceId,
    int? createdAtMs,
    int? updatedAtMs,
  }) => ChatFolder(
    id: id ?? this.id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    color: color ?? this.color,
    sortOrder: sortOrder ?? this.sortOrder,
    autoRule: autoRule ?? this.autoRule,
    labelId: labelId.present ? labelId.value : this.labelId,
    spaceId: spaceId ?? this.spaceId,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  ChatFolder copyWithCompanion(ChatFoldersCompanion data) {
    return ChatFolder(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      color: data.color.present ? data.color.value : this.color,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      autoRule: data.autoRule.present ? data.autoRule.value : this.autoRule,
      labelId: data.labelId.present ? data.labelId.value : this.labelId,
      spaceId: data.spaceId.present ? data.spaceId.value : this.spaceId,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChatFolder(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('color: $color, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('autoRule: $autoRule, ')
          ..write('labelId: $labelId, ')
          ..write('spaceId: $spaceId, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    icon,
    color,
    sortOrder,
    autoRule,
    labelId,
    spaceId,
    createdAtMs,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChatFolder &&
          other.id == this.id &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.color == this.color &&
          other.sortOrder == this.sortOrder &&
          other.autoRule == this.autoRule &&
          other.labelId == this.labelId &&
          other.spaceId == this.spaceId &&
          other.createdAtMs == this.createdAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class ChatFoldersCompanion extends UpdateCompanion<ChatFolder> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> icon;
  final Value<String> color;
  final Value<int> sortOrder;
  final Value<String> autoRule;
  final Value<String?> labelId;
  final Value<String> spaceId;
  final Value<int> createdAtMs;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const ChatFoldersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.color = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.autoRule = const Value.absent(),
    this.labelId = const Value.absent(),
    this.spaceId = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChatFoldersCompanion.insert({
    required String id,
    required String name,
    required String icon,
    required String color,
    this.sortOrder = const Value.absent(),
    this.autoRule = const Value.absent(),
    this.labelId = const Value.absent(),
    this.spaceId = const Value.absent(),
    required int createdAtMs,
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       icon = Value(icon),
       color = Value(color),
       createdAtMs = Value(createdAtMs),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<ChatFolder> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<String>? color,
    Expression<int>? sortOrder,
    Expression<String>? autoRule,
    Expression<String>? labelId,
    Expression<String>? spaceId,
    Expression<int>? createdAtMs,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (color != null) 'color': color,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (autoRule != null) 'auto_rule': autoRule,
      if (labelId != null) 'label_id': labelId,
      if (spaceId != null) 'space_id': spaceId,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChatFoldersCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? icon,
    Value<String>? color,
    Value<int>? sortOrder,
    Value<String>? autoRule,
    Value<String?>? labelId,
    Value<String>? spaceId,
    Value<int>? createdAtMs,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return ChatFoldersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      sortOrder: sortOrder ?? this.sortOrder,
      autoRule: autoRule ?? this.autoRule,
      labelId: labelId ?? this.labelId,
      spaceId: spaceId ?? this.spaceId,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (autoRule.present) {
      map['auto_rule'] = Variable<String>(autoRule.value);
    }
    if (labelId.present) {
      map['label_id'] = Variable<String>(labelId.value);
    }
    if (spaceId.present) {
      map['space_id'] = Variable<String>(spaceId.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChatFoldersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('color: $color, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('autoRule: $autoRule, ')
          ..write('labelId: $labelId, ')
          ..write('spaceId: $spaceId, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SpacePrefsTable extends SpacePrefs
    with TableInfo<$SpacePrefsTable, SpacePref> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpacePrefsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _spaceIdMeta = const VerificationMeta(
    'spaceId',
  );
  @override
  late final GeneratedColumn<String> spaceId = GeneratedColumn<String>(
    'space_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _densityMeta = const VerificationMeta(
    'density',
  );
  @override
  late final GeneratedColumn<String> density = GeneratedColumn<String>(
    'density',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [spaceId, density, updatedAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'space_prefs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SpacePref> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('space_id')) {
      context.handle(
        _spaceIdMeta,
        spaceId.isAcceptableOrUnknown(data['space_id']!, _spaceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_spaceIdMeta);
    }
    if (data.containsKey('density')) {
      context.handle(
        _densityMeta,
        density.isAcceptableOrUnknown(data['density']!, _densityMeta),
      );
    } else if (isInserting) {
      context.missing(_densityMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {spaceId};
  @override
  SpacePref map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SpacePref(
      spaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}space_id'],
      )!,
      density: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}density'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  $SpacePrefsTable createAlias(String alias) {
    return $SpacePrefsTable(attachedDatabase, alias);
  }
}

class SpacePref extends DataClass implements Insertable<SpacePref> {
  final String spaceId;
  final String density;
  final int updatedAtMs;
  const SpacePref({
    required this.spaceId,
    required this.density,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['space_id'] = Variable<String>(spaceId);
    map['density'] = Variable<String>(density);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  SpacePrefsCompanion toCompanion(bool nullToAbsent) {
    return SpacePrefsCompanion(
      spaceId: Value(spaceId),
      density: Value(density),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory SpacePref.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SpacePref(
      spaceId: serializer.fromJson<String>(json['spaceId']),
      density: serializer.fromJson<String>(json['density']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'spaceId': serializer.toJson<String>(spaceId),
      'density': serializer.toJson<String>(density),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  SpacePref copyWith({String? spaceId, String? density, int? updatedAtMs}) =>
      SpacePref(
        spaceId: spaceId ?? this.spaceId,
        density: density ?? this.density,
        updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      );
  SpacePref copyWithCompanion(SpacePrefsCompanion data) {
    return SpacePref(
      spaceId: data.spaceId.present ? data.spaceId.value : this.spaceId,
      density: data.density.present ? data.density.value : this.density,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SpacePref(')
          ..write('spaceId: $spaceId, ')
          ..write('density: $density, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(spaceId, density, updatedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SpacePref &&
          other.spaceId == this.spaceId &&
          other.density == this.density &&
          other.updatedAtMs == this.updatedAtMs);
}

class SpacePrefsCompanion extends UpdateCompanion<SpacePref> {
  final Value<String> spaceId;
  final Value<String> density;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const SpacePrefsCompanion({
    this.spaceId = const Value.absent(),
    this.density = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SpacePrefsCompanion.insert({
    required String spaceId,
    required String density,
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : spaceId = Value(spaceId),
       density = Value(density),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<SpacePref> custom({
    Expression<String>? spaceId,
    Expression<String>? density,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (spaceId != null) 'space_id': spaceId,
      if (density != null) 'density': density,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SpacePrefsCompanion copyWith({
    Value<String>? spaceId,
    Value<String>? density,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return SpacePrefsCompanion(
      spaceId: spaceId ?? this.spaceId,
      density: density ?? this.density,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (spaceId.present) {
      map['space_id'] = Variable<String>(spaceId.value);
    }
    if (density.present) {
      map['density'] = Variable<String>(density.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpacePrefsCompanion(')
          ..write('spaceId: $spaceId, ')
          ..write('density: $density, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LinkPreviewsTable extends LinkPreviews
    with TableInfo<$LinkPreviewsTable, LinkPreview> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LinkPreviewsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _siteMeta = const VerificationMeta('site');
  @override
  late final GeneratedColumn<String> site = GeneratedColumn<String>(
    'site',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unsafeMeta = const VerificationMeta('unsafe');
  @override
  late final GeneratedColumn<bool> unsafe = GeneratedColumn<bool>(
    'unsafe',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("unsafe" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _fetchedAtMsMeta = const VerificationMeta(
    'fetchedAtMs',
  );
  @override
  late final GeneratedColumn<int> fetchedAtMs = GeneratedColumn<int>(
    'fetched_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    url,
    title,
    description,
    site,
    unsafe,
    fetchedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'link_previews';
  @override
  VerificationContext validateIntegrity(
    Insertable<LinkPreview> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('site')) {
      context.handle(
        _siteMeta,
        site.isAcceptableOrUnknown(data['site']!, _siteMeta),
      );
    } else if (isInserting) {
      context.missing(_siteMeta);
    }
    if (data.containsKey('unsafe')) {
      context.handle(
        _unsafeMeta,
        unsafe.isAcceptableOrUnknown(data['unsafe']!, _unsafeMeta),
      );
    }
    if (data.containsKey('fetched_at_ms')) {
      context.handle(
        _fetchedAtMsMeta,
        fetchedAtMs.isAcceptableOrUnknown(
          data['fetched_at_ms']!,
          _fetchedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {url};
  @override
  LinkPreview map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LinkPreview(
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      site: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}site'],
      )!,
      unsafe: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}unsafe'],
      )!,
      fetchedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fetched_at_ms'],
      )!,
    );
  }

  @override
  $LinkPreviewsTable createAlias(String alias) {
    return $LinkPreviewsTable(attachedDatabase, alias);
  }
}

class LinkPreview extends DataClass implements Insertable<LinkPreview> {
  final String url;
  final String title;
  final String description;
  final String site;
  final bool unsafe;
  final int fetchedAtMs;
  const LinkPreview({
    required this.url,
    required this.title,
    required this.description,
    required this.site,
    required this.unsafe,
    required this.fetchedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['url'] = Variable<String>(url);
    map['title'] = Variable<String>(title);
    map['description'] = Variable<String>(description);
    map['site'] = Variable<String>(site);
    map['unsafe'] = Variable<bool>(unsafe);
    map['fetched_at_ms'] = Variable<int>(fetchedAtMs);
    return map;
  }

  LinkPreviewsCompanion toCompanion(bool nullToAbsent) {
    return LinkPreviewsCompanion(
      url: Value(url),
      title: Value(title),
      description: Value(description),
      site: Value(site),
      unsafe: Value(unsafe),
      fetchedAtMs: Value(fetchedAtMs),
    );
  }

  factory LinkPreview.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LinkPreview(
      url: serializer.fromJson<String>(json['url']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String>(json['description']),
      site: serializer.fromJson<String>(json['site']),
      unsafe: serializer.fromJson<bool>(json['unsafe']),
      fetchedAtMs: serializer.fromJson<int>(json['fetchedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'url': serializer.toJson<String>(url),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String>(description),
      'site': serializer.toJson<String>(site),
      'unsafe': serializer.toJson<bool>(unsafe),
      'fetchedAtMs': serializer.toJson<int>(fetchedAtMs),
    };
  }

  LinkPreview copyWith({
    String? url,
    String? title,
    String? description,
    String? site,
    bool? unsafe,
    int? fetchedAtMs,
  }) => LinkPreview(
    url: url ?? this.url,
    title: title ?? this.title,
    description: description ?? this.description,
    site: site ?? this.site,
    unsafe: unsafe ?? this.unsafe,
    fetchedAtMs: fetchedAtMs ?? this.fetchedAtMs,
  );
  LinkPreview copyWithCompanion(LinkPreviewsCompanion data) {
    return LinkPreview(
      url: data.url.present ? data.url.value : this.url,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      site: data.site.present ? data.site.value : this.site,
      unsafe: data.unsafe.present ? data.unsafe.value : this.unsafe,
      fetchedAtMs: data.fetchedAtMs.present
          ? data.fetchedAtMs.value
          : this.fetchedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LinkPreview(')
          ..write('url: $url, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('site: $site, ')
          ..write('unsafe: $unsafe, ')
          ..write('fetchedAtMs: $fetchedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(url, title, description, site, unsafe, fetchedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LinkPreview &&
          other.url == this.url &&
          other.title == this.title &&
          other.description == this.description &&
          other.site == this.site &&
          other.unsafe == this.unsafe &&
          other.fetchedAtMs == this.fetchedAtMs);
}

class LinkPreviewsCompanion extends UpdateCompanion<LinkPreview> {
  final Value<String> url;
  final Value<String> title;
  final Value<String> description;
  final Value<String> site;
  final Value<bool> unsafe;
  final Value<int> fetchedAtMs;
  final Value<int> rowid;
  const LinkPreviewsCompanion({
    this.url = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.site = const Value.absent(),
    this.unsafe = const Value.absent(),
    this.fetchedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LinkPreviewsCompanion.insert({
    required String url,
    required String title,
    required String description,
    required String site,
    this.unsafe = const Value.absent(),
    required int fetchedAtMs,
    this.rowid = const Value.absent(),
  }) : url = Value(url),
       title = Value(title),
       description = Value(description),
       site = Value(site),
       fetchedAtMs = Value(fetchedAtMs);
  static Insertable<LinkPreview> custom({
    Expression<String>? url,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? site,
    Expression<bool>? unsafe,
    Expression<int>? fetchedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (url != null) 'url': url,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (site != null) 'site': site,
      if (unsafe != null) 'unsafe': unsafe,
      if (fetchedAtMs != null) 'fetched_at_ms': fetchedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LinkPreviewsCompanion copyWith({
    Value<String>? url,
    Value<String>? title,
    Value<String>? description,
    Value<String>? site,
    Value<bool>? unsafe,
    Value<int>? fetchedAtMs,
    Value<int>? rowid,
  }) {
    return LinkPreviewsCompanion(
      url: url ?? this.url,
      title: title ?? this.title,
      description: description ?? this.description,
      site: site ?? this.site,
      unsafe: unsafe ?? this.unsafe,
      fetchedAtMs: fetchedAtMs ?? this.fetchedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (site.present) {
      map['site'] = Variable<String>(site.value);
    }
    if (unsafe.present) {
      map['unsafe'] = Variable<bool>(unsafe.value);
    }
    if (fetchedAtMs.present) {
      map['fetched_at_ms'] = Variable<int>(fetchedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LinkPreviewsCompanion(')
          ..write('url: $url, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('site: $site, ')
          ..write('unsafe: $unsafe, ')
          ..write('fetchedAtMs: $fetchedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecentSearchesTable extends RecentSearches
    with TableInfo<$RecentSearchesTable, RecentSearche> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecentSearchesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _queryMeta = const VerificationMeta('query');
  @override
  late final GeneratedColumn<String> query = GeneratedColumn<String>(
    'query',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _searchedAtMsMeta = const VerificationMeta(
    'searchedAtMs',
  );
  @override
  late final GeneratedColumn<int> searchedAtMs = GeneratedColumn<int>(
    'searched_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [query, searchedAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recent_searches';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecentSearche> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('query')) {
      context.handle(
        _queryMeta,
        query.isAcceptableOrUnknown(data['query']!, _queryMeta),
      );
    } else if (isInserting) {
      context.missing(_queryMeta);
    }
    if (data.containsKey('searched_at_ms')) {
      context.handle(
        _searchedAtMsMeta,
        searchedAtMs.isAcceptableOrUnknown(
          data['searched_at_ms']!,
          _searchedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_searchedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {query};
  @override
  RecentSearche map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecentSearche(
      query: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}query'],
      )!,
      searchedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}searched_at_ms'],
      )!,
    );
  }

  @override
  $RecentSearchesTable createAlias(String alias) {
    return $RecentSearchesTable(attachedDatabase, alias);
  }
}

class RecentSearche extends DataClass implements Insertable<RecentSearche> {
  final String query;
  final int searchedAtMs;
  const RecentSearche({required this.query, required this.searchedAtMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['query'] = Variable<String>(query);
    map['searched_at_ms'] = Variable<int>(searchedAtMs);
    return map;
  }

  RecentSearchesCompanion toCompanion(bool nullToAbsent) {
    return RecentSearchesCompanion(
      query: Value(query),
      searchedAtMs: Value(searchedAtMs),
    );
  }

  factory RecentSearche.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecentSearche(
      query: serializer.fromJson<String>(json['query']),
      searchedAtMs: serializer.fromJson<int>(json['searchedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'query': serializer.toJson<String>(query),
      'searchedAtMs': serializer.toJson<int>(searchedAtMs),
    };
  }

  RecentSearche copyWith({String? query, int? searchedAtMs}) => RecentSearche(
    query: query ?? this.query,
    searchedAtMs: searchedAtMs ?? this.searchedAtMs,
  );
  RecentSearche copyWithCompanion(RecentSearchesCompanion data) {
    return RecentSearche(
      query: data.query.present ? data.query.value : this.query,
      searchedAtMs: data.searchedAtMs.present
          ? data.searchedAtMs.value
          : this.searchedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecentSearche(')
          ..write('query: $query, ')
          ..write('searchedAtMs: $searchedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(query, searchedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecentSearche &&
          other.query == this.query &&
          other.searchedAtMs == this.searchedAtMs);
}

class RecentSearchesCompanion extends UpdateCompanion<RecentSearche> {
  final Value<String> query;
  final Value<int> searchedAtMs;
  final Value<int> rowid;
  const RecentSearchesCompanion({
    this.query = const Value.absent(),
    this.searchedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecentSearchesCompanion.insert({
    required String query,
    required int searchedAtMs,
    this.rowid = const Value.absent(),
  }) : query = Value(query),
       searchedAtMs = Value(searchedAtMs);
  static Insertable<RecentSearche> custom({
    Expression<String>? query,
    Expression<int>? searchedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (query != null) 'query': query,
      if (searchedAtMs != null) 'searched_at_ms': searchedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecentSearchesCompanion copyWith({
    Value<String>? query,
    Value<int>? searchedAtMs,
    Value<int>? rowid,
  }) {
    return RecentSearchesCompanion(
      query: query ?? this.query,
      searchedAtMs: searchedAtMs ?? this.searchedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (query.present) {
      map['query'] = Variable<String>(query.value);
    }
    if (searchedAtMs.present) {
      map['searched_at_ms'] = Variable<int>(searchedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecentSearchesCompanion(')
          ..write('query: $query, ')
          ..write('searchedAtMs: $searchedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingOverridesTable extends SettingOverrides
    with TableInfo<$SettingOverridesTable, SettingOverride> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingOverridesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [scope, targetId, key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'setting_overrides';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingOverride> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_targetIdMeta);
    }
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scope, targetId, key};
  @override
  SettingOverride map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingOverride(
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      )!,
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingOverridesTable createAlias(String alias) {
    return $SettingOverridesTable(attachedDatabase, alias);
  }
}

class SettingOverride extends DataClass implements Insertable<SettingOverride> {
  final String scope;
  final String targetId;
  final String key;
  final String value;
  const SettingOverride({
    required this.scope,
    required this.targetId,
    required this.key,
    required this.value,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scope'] = Variable<String>(scope);
    map['target_id'] = Variable<String>(targetId);
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingOverridesCompanion toCompanion(bool nullToAbsent) {
    return SettingOverridesCompanion(
      scope: Value(scope),
      targetId: Value(targetId),
      key: Value(key),
      value: Value(value),
    );
  }

  factory SettingOverride.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingOverride(
      scope: serializer.fromJson<String>(json['scope']),
      targetId: serializer.fromJson<String>(json['targetId']),
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scope': serializer.toJson<String>(scope),
      'targetId': serializer.toJson<String>(targetId),
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingOverride copyWith({
    String? scope,
    String? targetId,
    String? key,
    String? value,
  }) => SettingOverride(
    scope: scope ?? this.scope,
    targetId: targetId ?? this.targetId,
    key: key ?? this.key,
    value: value ?? this.value,
  );
  SettingOverride copyWithCompanion(SettingOverridesCompanion data) {
    return SettingOverride(
      scope: data.scope.present ? data.scope.value : this.scope,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingOverride(')
          ..write('scope: $scope, ')
          ..write('targetId: $targetId, ')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(scope, targetId, key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingOverride &&
          other.scope == this.scope &&
          other.targetId == this.targetId &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingOverridesCompanion extends UpdateCompanion<SettingOverride> {
  final Value<String> scope;
  final Value<String> targetId;
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingOverridesCompanion({
    this.scope = const Value.absent(),
    this.targetId = const Value.absent(),
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingOverridesCompanion.insert({
    required String scope,
    required String targetId,
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : scope = Value(scope),
       targetId = Value(targetId),
       key = Value(key),
       value = Value(value);
  static Insertable<SettingOverride> custom({
    Expression<String>? scope,
    Expression<String>? targetId,
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scope != null) 'scope': scope,
      if (targetId != null) 'target_id': targetId,
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingOverridesCompanion copyWith({
    Value<String>? scope,
    Value<String>? targetId,
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingOverridesCompanion(
      scope: scope ?? this.scope,
      targetId: targetId ?? this.targetId,
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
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
    return (StringBuffer('SettingOverridesCompanion(')
          ..write('scope: $scope, ')
          ..write('targetId: $targetId, ')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ScheduledMessagesTable extends ScheduledMessages
    with TableInfo<$ScheduledMessagesTable, ScheduledMessage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScheduledMessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chatIdMeta = const VerificationMeta('chatId');
  @override
  late final GeneratedColumn<String> chatId = GeneratedColumn<String>(
    'chat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<Uint8List> payload = GeneratedColumn<Uint8List>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _releaseAtMsMeta = const VerificationMeta(
    'releaseAtMs',
  );
  @override
  late final GeneratedColumn<int> releaseAtMs = GeneratedColumn<int>(
    'release_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tzOffsetMinMeta = const VerificationMeta(
    'tzOffsetMin',
  );
  @override
  late final GeneratedColumn<int> tzOffsetMin = GeneratedColumn<int>(
    'tz_offset_min',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _capsuleMeta = const VerificationMeta(
    'capsule',
  );
  @override
  late final GeneratedColumn<bool> capsule = GeneratedColumn<bool>(
    'capsule',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("capsule" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _opensAtMsMeta = const VerificationMeta(
    'opensAtMs',
  );
  @override
  late final GeneratedColumn<int> opensAtMs = GeneratedColumn<int>(
    'opens_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
    'server_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    chatId,
    body,
    payload,
    releaseAtMs,
    tzOffsetMin,
    capsule,
    opensAtMs,
    serverId,
    state,
    createdAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scheduled_messages';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduledMessage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('chat_id')) {
      context.handle(
        _chatIdMeta,
        chatId.isAcceptableOrUnknown(data['chat_id']!, _chatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chatIdMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('release_at_ms')) {
      context.handle(
        _releaseAtMsMeta,
        releaseAtMs.isAcceptableOrUnknown(
          data['release_at_ms']!,
          _releaseAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_releaseAtMsMeta);
    }
    if (data.containsKey('tz_offset_min')) {
      context.handle(
        _tzOffsetMinMeta,
        tzOffsetMin.isAcceptableOrUnknown(
          data['tz_offset_min']!,
          _tzOffsetMinMeta,
        ),
      );
    }
    if (data.containsKey('capsule')) {
      context.handle(
        _capsuleMeta,
        capsule.isAcceptableOrUnknown(data['capsule']!, _capsuleMeta),
      );
    }
    if (data.containsKey('opens_at_ms')) {
      context.handle(
        _opensAtMsMeta,
        opensAtMs.isAcceptableOrUnknown(data['opens_at_ms']!, _opensAtMsMeta),
      );
    }
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScheduledMessage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduledMessage(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      chatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chat_id'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}payload'],
      )!,
      releaseAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}release_at_ms'],
      )!,
      tzOffsetMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tz_offset_min'],
      )!,
      capsule: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}capsule'],
      )!,
      opensAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opens_at_ms'],
      ),
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_id'],
      ),
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
    );
  }

  @override
  $ScheduledMessagesTable createAlias(String alias) {
    return $ScheduledMessagesTable(attachedDatabase, alias);
  }
}

class ScheduledMessage extends DataClass
    implements Insertable<ScheduledMessage> {
  final String id;
  final String chatId;
  final String body;
  final Uint8List payload;
  final int releaseAtMs;
  final int tzOffsetMin;
  final bool capsule;
  final int? opensAtMs;
  final String? serverId;
  final String state;
  final int createdAtMs;
  const ScheduledMessage({
    required this.id,
    required this.chatId,
    required this.body,
    required this.payload,
    required this.releaseAtMs,
    required this.tzOffsetMin,
    required this.capsule,
    this.opensAtMs,
    this.serverId,
    required this.state,
    required this.createdAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['chat_id'] = Variable<String>(chatId);
    map['body'] = Variable<String>(body);
    map['payload'] = Variable<Uint8List>(payload);
    map['release_at_ms'] = Variable<int>(releaseAtMs);
    map['tz_offset_min'] = Variable<int>(tzOffsetMin);
    map['capsule'] = Variable<bool>(capsule);
    if (!nullToAbsent || opensAtMs != null) {
      map['opens_at_ms'] = Variable<int>(opensAtMs);
    }
    if (!nullToAbsent || serverId != null) {
      map['server_id'] = Variable<String>(serverId);
    }
    map['state'] = Variable<String>(state);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  ScheduledMessagesCompanion toCompanion(bool nullToAbsent) {
    return ScheduledMessagesCompanion(
      id: Value(id),
      chatId: Value(chatId),
      body: Value(body),
      payload: Value(payload),
      releaseAtMs: Value(releaseAtMs),
      tzOffsetMin: Value(tzOffsetMin),
      capsule: Value(capsule),
      opensAtMs: opensAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(opensAtMs),
      serverId: serverId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverId),
      state: Value(state),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory ScheduledMessage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduledMessage(
      id: serializer.fromJson<String>(json['id']),
      chatId: serializer.fromJson<String>(json['chatId']),
      body: serializer.fromJson<String>(json['body']),
      payload: serializer.fromJson<Uint8List>(json['payload']),
      releaseAtMs: serializer.fromJson<int>(json['releaseAtMs']),
      tzOffsetMin: serializer.fromJson<int>(json['tzOffsetMin']),
      capsule: serializer.fromJson<bool>(json['capsule']),
      opensAtMs: serializer.fromJson<int?>(json['opensAtMs']),
      serverId: serializer.fromJson<String?>(json['serverId']),
      state: serializer.fromJson<String>(json['state']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'chatId': serializer.toJson<String>(chatId),
      'body': serializer.toJson<String>(body),
      'payload': serializer.toJson<Uint8List>(payload),
      'releaseAtMs': serializer.toJson<int>(releaseAtMs),
      'tzOffsetMin': serializer.toJson<int>(tzOffsetMin),
      'capsule': serializer.toJson<bool>(capsule),
      'opensAtMs': serializer.toJson<int?>(opensAtMs),
      'serverId': serializer.toJson<String?>(serverId),
      'state': serializer.toJson<String>(state),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
    };
  }

  ScheduledMessage copyWith({
    String? id,
    String? chatId,
    String? body,
    Uint8List? payload,
    int? releaseAtMs,
    int? tzOffsetMin,
    bool? capsule,
    Value<int?> opensAtMs = const Value.absent(),
    Value<String?> serverId = const Value.absent(),
    String? state,
    int? createdAtMs,
  }) => ScheduledMessage(
    id: id ?? this.id,
    chatId: chatId ?? this.chatId,
    body: body ?? this.body,
    payload: payload ?? this.payload,
    releaseAtMs: releaseAtMs ?? this.releaseAtMs,
    tzOffsetMin: tzOffsetMin ?? this.tzOffsetMin,
    capsule: capsule ?? this.capsule,
    opensAtMs: opensAtMs.present ? opensAtMs.value : this.opensAtMs,
    serverId: serverId.present ? serverId.value : this.serverId,
    state: state ?? this.state,
    createdAtMs: createdAtMs ?? this.createdAtMs,
  );
  ScheduledMessage copyWithCompanion(ScheduledMessagesCompanion data) {
    return ScheduledMessage(
      id: data.id.present ? data.id.value : this.id,
      chatId: data.chatId.present ? data.chatId.value : this.chatId,
      body: data.body.present ? data.body.value : this.body,
      payload: data.payload.present ? data.payload.value : this.payload,
      releaseAtMs: data.releaseAtMs.present
          ? data.releaseAtMs.value
          : this.releaseAtMs,
      tzOffsetMin: data.tzOffsetMin.present
          ? data.tzOffsetMin.value
          : this.tzOffsetMin,
      capsule: data.capsule.present ? data.capsule.value : this.capsule,
      opensAtMs: data.opensAtMs.present ? data.opensAtMs.value : this.opensAtMs,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      state: data.state.present ? data.state.value : this.state,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledMessage(')
          ..write('id: $id, ')
          ..write('chatId: $chatId, ')
          ..write('body: $body, ')
          ..write('payload: $payload, ')
          ..write('releaseAtMs: $releaseAtMs, ')
          ..write('tzOffsetMin: $tzOffsetMin, ')
          ..write('capsule: $capsule, ')
          ..write('opensAtMs: $opensAtMs, ')
          ..write('serverId: $serverId, ')
          ..write('state: $state, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    chatId,
    body,
    $driftBlobEquality.hash(payload),
    releaseAtMs,
    tzOffsetMin,
    capsule,
    opensAtMs,
    serverId,
    state,
    createdAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduledMessage &&
          other.id == this.id &&
          other.chatId == this.chatId &&
          other.body == this.body &&
          $driftBlobEquality.equals(other.payload, this.payload) &&
          other.releaseAtMs == this.releaseAtMs &&
          other.tzOffsetMin == this.tzOffsetMin &&
          other.capsule == this.capsule &&
          other.opensAtMs == this.opensAtMs &&
          other.serverId == this.serverId &&
          other.state == this.state &&
          other.createdAtMs == this.createdAtMs);
}

class ScheduledMessagesCompanion extends UpdateCompanion<ScheduledMessage> {
  final Value<String> id;
  final Value<String> chatId;
  final Value<String> body;
  final Value<Uint8List> payload;
  final Value<int> releaseAtMs;
  final Value<int> tzOffsetMin;
  final Value<bool> capsule;
  final Value<int?> opensAtMs;
  final Value<String?> serverId;
  final Value<String> state;
  final Value<int> createdAtMs;
  final Value<int> rowid;
  const ScheduledMessagesCompanion({
    this.id = const Value.absent(),
    this.chatId = const Value.absent(),
    this.body = const Value.absent(),
    this.payload = const Value.absent(),
    this.releaseAtMs = const Value.absent(),
    this.tzOffsetMin = const Value.absent(),
    this.capsule = const Value.absent(),
    this.opensAtMs = const Value.absent(),
    this.serverId = const Value.absent(),
    this.state = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScheduledMessagesCompanion.insert({
    required String id,
    required String chatId,
    required String body,
    required Uint8List payload,
    required int releaseAtMs,
    this.tzOffsetMin = const Value.absent(),
    this.capsule = const Value.absent(),
    this.opensAtMs = const Value.absent(),
    this.serverId = const Value.absent(),
    required String state,
    required int createdAtMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       chatId = Value(chatId),
       body = Value(body),
       payload = Value(payload),
       releaseAtMs = Value(releaseAtMs),
       state = Value(state),
       createdAtMs = Value(createdAtMs);
  static Insertable<ScheduledMessage> custom({
    Expression<String>? id,
    Expression<String>? chatId,
    Expression<String>? body,
    Expression<Uint8List>? payload,
    Expression<int>? releaseAtMs,
    Expression<int>? tzOffsetMin,
    Expression<bool>? capsule,
    Expression<int>? opensAtMs,
    Expression<String>? serverId,
    Expression<String>? state,
    Expression<int>? createdAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (chatId != null) 'chat_id': chatId,
      if (body != null) 'body': body,
      if (payload != null) 'payload': payload,
      if (releaseAtMs != null) 'release_at_ms': releaseAtMs,
      if (tzOffsetMin != null) 'tz_offset_min': tzOffsetMin,
      if (capsule != null) 'capsule': capsule,
      if (opensAtMs != null) 'opens_at_ms': opensAtMs,
      if (serverId != null) 'server_id': serverId,
      if (state != null) 'state': state,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScheduledMessagesCompanion copyWith({
    Value<String>? id,
    Value<String>? chatId,
    Value<String>? body,
    Value<Uint8List>? payload,
    Value<int>? releaseAtMs,
    Value<int>? tzOffsetMin,
    Value<bool>? capsule,
    Value<int?>? opensAtMs,
    Value<String?>? serverId,
    Value<String>? state,
    Value<int>? createdAtMs,
    Value<int>? rowid,
  }) {
    return ScheduledMessagesCompanion(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      body: body ?? this.body,
      payload: payload ?? this.payload,
      releaseAtMs: releaseAtMs ?? this.releaseAtMs,
      tzOffsetMin: tzOffsetMin ?? this.tzOffsetMin,
      capsule: capsule ?? this.capsule,
      opensAtMs: opensAtMs ?? this.opensAtMs,
      serverId: serverId ?? this.serverId,
      state: state ?? this.state,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (chatId.present) {
      map['chat_id'] = Variable<String>(chatId.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (payload.present) {
      map['payload'] = Variable<Uint8List>(payload.value);
    }
    if (releaseAtMs.present) {
      map['release_at_ms'] = Variable<int>(releaseAtMs.value);
    }
    if (tzOffsetMin.present) {
      map['tz_offset_min'] = Variable<int>(tzOffsetMin.value);
    }
    if (capsule.present) {
      map['capsule'] = Variable<bool>(capsule.value);
    }
    if (opensAtMs.present) {
      map['opens_at_ms'] = Variable<int>(opensAtMs.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledMessagesCompanion(')
          ..write('id: $id, ')
          ..write('chatId: $chatId, ')
          ..write('body: $body, ')
          ..write('payload: $payload, ')
          ..write('releaseAtMs: $releaseAtMs, ')
          ..write('tzOffsetMin: $tzOffsetMin, ')
          ..write('capsule: $capsule, ')
          ..write('opensAtMs: $opensAtMs, ')
          ..write('serverId: $serverId, ')
          ..write('state: $state, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MessageRemindersTable extends MessageReminders
    with TableInfo<$MessageRemindersTable, MessageReminder> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessageRemindersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chatIdMeta = const VerificationMeta('chatId');
  @override
  late final GeneratedColumn<String> chatId = GeneratedColumn<String>(
    'chat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _previewMeta = const VerificationMeta(
    'preview',
  );
  @override
  late final GeneratedColumn<String> preview = GeneratedColumn<String>(
    'preview',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _remindAtMsMeta = const VerificationMeta(
    'remindAtMs',
  );
  @override
  late final GeneratedColumn<int> remindAtMs = GeneratedColumn<int>(
    'remind_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    messageId,
    chatId,
    preview,
    remindAtMs,
    state,
    createdAtMs,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'message_reminders';
  @override
  VerificationContext validateIntegrity(
    Insertable<MessageReminder> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_messageIdMeta);
    }
    if (data.containsKey('chat_id')) {
      context.handle(
        _chatIdMeta,
        chatId.isAcceptableOrUnknown(data['chat_id']!, _chatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chatIdMeta);
    }
    if (data.containsKey('preview')) {
      context.handle(
        _previewMeta,
        preview.isAcceptableOrUnknown(data['preview']!, _previewMeta),
      );
    }
    if (data.containsKey('remind_at_ms')) {
      context.handle(
        _remindAtMsMeta,
        remindAtMs.isAcceptableOrUnknown(
          data['remind_at_ms']!,
          _remindAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_remindAtMsMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MessageReminder map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MessageReminder(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      )!,
      chatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chat_id'],
      )!,
      preview: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preview'],
      )!,
      remindAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remind_at_ms'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  $MessageRemindersTable createAlias(String alias) {
    return $MessageRemindersTable(attachedDatabase, alias);
  }
}

class MessageReminder extends DataClass implements Insertable<MessageReminder> {
  final String id;
  final String messageId;
  final String chatId;
  final String preview;
  final int remindAtMs;
  final String state;
  final int createdAtMs;
  final int updatedAtMs;
  const MessageReminder({
    required this.id,
    required this.messageId,
    required this.chatId,
    required this.preview,
    required this.remindAtMs,
    required this.state,
    required this.createdAtMs,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['message_id'] = Variable<String>(messageId);
    map['chat_id'] = Variable<String>(chatId);
    map['preview'] = Variable<String>(preview);
    map['remind_at_ms'] = Variable<int>(remindAtMs);
    map['state'] = Variable<String>(state);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  MessageRemindersCompanion toCompanion(bool nullToAbsent) {
    return MessageRemindersCompanion(
      id: Value(id),
      messageId: Value(messageId),
      chatId: Value(chatId),
      preview: Value(preview),
      remindAtMs: Value(remindAtMs),
      state: Value(state),
      createdAtMs: Value(createdAtMs),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory MessageReminder.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MessageReminder(
      id: serializer.fromJson<String>(json['id']),
      messageId: serializer.fromJson<String>(json['messageId']),
      chatId: serializer.fromJson<String>(json['chatId']),
      preview: serializer.fromJson<String>(json['preview']),
      remindAtMs: serializer.fromJson<int>(json['remindAtMs']),
      state: serializer.fromJson<String>(json['state']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'messageId': serializer.toJson<String>(messageId),
      'chatId': serializer.toJson<String>(chatId),
      'preview': serializer.toJson<String>(preview),
      'remindAtMs': serializer.toJson<int>(remindAtMs),
      'state': serializer.toJson<String>(state),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  MessageReminder copyWith({
    String? id,
    String? messageId,
    String? chatId,
    String? preview,
    int? remindAtMs,
    String? state,
    int? createdAtMs,
    int? updatedAtMs,
  }) => MessageReminder(
    id: id ?? this.id,
    messageId: messageId ?? this.messageId,
    chatId: chatId ?? this.chatId,
    preview: preview ?? this.preview,
    remindAtMs: remindAtMs ?? this.remindAtMs,
    state: state ?? this.state,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  MessageReminder copyWithCompanion(MessageRemindersCompanion data) {
    return MessageReminder(
      id: data.id.present ? data.id.value : this.id,
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      chatId: data.chatId.present ? data.chatId.value : this.chatId,
      preview: data.preview.present ? data.preview.value : this.preview,
      remindAtMs: data.remindAtMs.present
          ? data.remindAtMs.value
          : this.remindAtMs,
      state: data.state.present ? data.state.value : this.state,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MessageReminder(')
          ..write('id: $id, ')
          ..write('messageId: $messageId, ')
          ..write('chatId: $chatId, ')
          ..write('preview: $preview, ')
          ..write('remindAtMs: $remindAtMs, ')
          ..write('state: $state, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    messageId,
    chatId,
    preview,
    remindAtMs,
    state,
    createdAtMs,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MessageReminder &&
          other.id == this.id &&
          other.messageId == this.messageId &&
          other.chatId == this.chatId &&
          other.preview == this.preview &&
          other.remindAtMs == this.remindAtMs &&
          other.state == this.state &&
          other.createdAtMs == this.createdAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class MessageRemindersCompanion extends UpdateCompanion<MessageReminder> {
  final Value<String> id;
  final Value<String> messageId;
  final Value<String> chatId;
  final Value<String> preview;
  final Value<int> remindAtMs;
  final Value<String> state;
  final Value<int> createdAtMs;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const MessageRemindersCompanion({
    this.id = const Value.absent(),
    this.messageId = const Value.absent(),
    this.chatId = const Value.absent(),
    this.preview = const Value.absent(),
    this.remindAtMs = const Value.absent(),
    this.state = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MessageRemindersCompanion.insert({
    required String id,
    required String messageId,
    required String chatId,
    this.preview = const Value.absent(),
    required int remindAtMs,
    required String state,
    required int createdAtMs,
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       messageId = Value(messageId),
       chatId = Value(chatId),
       remindAtMs = Value(remindAtMs),
       state = Value(state),
       createdAtMs = Value(createdAtMs),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<MessageReminder> custom({
    Expression<String>? id,
    Expression<String>? messageId,
    Expression<String>? chatId,
    Expression<String>? preview,
    Expression<int>? remindAtMs,
    Expression<String>? state,
    Expression<int>? createdAtMs,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (messageId != null) 'message_id': messageId,
      if (chatId != null) 'chat_id': chatId,
      if (preview != null) 'preview': preview,
      if (remindAtMs != null) 'remind_at_ms': remindAtMs,
      if (state != null) 'state': state,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MessageRemindersCompanion copyWith({
    Value<String>? id,
    Value<String>? messageId,
    Value<String>? chatId,
    Value<String>? preview,
    Value<int>? remindAtMs,
    Value<String>? state,
    Value<int>? createdAtMs,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return MessageRemindersCompanion(
      id: id ?? this.id,
      messageId: messageId ?? this.messageId,
      chatId: chatId ?? this.chatId,
      preview: preview ?? this.preview,
      remindAtMs: remindAtMs ?? this.remindAtMs,
      state: state ?? this.state,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (chatId.present) {
      map['chat_id'] = Variable<String>(chatId.value);
    }
    if (preview.present) {
      map['preview'] = Variable<String>(preview.value);
    }
    if (remindAtMs.present) {
      map['remind_at_ms'] = Variable<int>(remindAtMs.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessageRemindersCompanion(')
          ..write('id: $id, ')
          ..write('messageId: $messageId, ')
          ..write('chatId: $chatId, ')
          ..write('preview: $preview, ')
          ..write('remindAtMs: $remindAtMs, ')
          ..write('state: $state, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MessageReceiptsTable extends MessageReceipts
    with TableInfo<$MessageReceiptsTable, MessageReceipt> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessageReceiptsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _memberIdMeta = const VerificationMeta(
    'memberId',
  );
  @override
  late final GeneratedColumn<String> memberId = GeneratedColumn<String>(
    'member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deliveredAtMsMeta = const VerificationMeta(
    'deliveredAtMs',
  );
  @override
  late final GeneratedColumn<int> deliveredAtMs = GeneratedColumn<int>(
    'delivered_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readAtMsMeta = const VerificationMeta(
    'readAtMs',
  );
  @override
  late final GeneratedColumn<int> readAtMs = GeneratedColumn<int>(
    'read_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    messageId,
    memberId,
    deliveredAtMs,
    readAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'message_receipts';
  @override
  VerificationContext validateIntegrity(
    Insertable<MessageReceipt> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_messageIdMeta);
    }
    if (data.containsKey('member_id')) {
      context.handle(
        _memberIdMeta,
        memberId.isAcceptableOrUnknown(data['member_id']!, _memberIdMeta),
      );
    } else if (isInserting) {
      context.missing(_memberIdMeta);
    }
    if (data.containsKey('delivered_at_ms')) {
      context.handle(
        _deliveredAtMsMeta,
        deliveredAtMs.isAcceptableOrUnknown(
          data['delivered_at_ms']!,
          _deliveredAtMsMeta,
        ),
      );
    }
    if (data.containsKey('read_at_ms')) {
      context.handle(
        _readAtMsMeta,
        readAtMs.isAcceptableOrUnknown(data['read_at_ms']!, _readAtMsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {messageId, memberId};
  @override
  MessageReceipt map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MessageReceipt(
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      )!,
      memberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_id'],
      )!,
      deliveredAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}delivered_at_ms'],
      ),
      readAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}read_at_ms'],
      ),
    );
  }

  @override
  $MessageReceiptsTable createAlias(String alias) {
    return $MessageReceiptsTable(attachedDatabase, alias);
  }
}

class MessageReceipt extends DataClass implements Insertable<MessageReceipt> {
  final String messageId;
  final String memberId;
  final int? deliveredAtMs;
  final int? readAtMs;
  const MessageReceipt({
    required this.messageId,
    required this.memberId,
    this.deliveredAtMs,
    this.readAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['message_id'] = Variable<String>(messageId);
    map['member_id'] = Variable<String>(memberId);
    if (!nullToAbsent || deliveredAtMs != null) {
      map['delivered_at_ms'] = Variable<int>(deliveredAtMs);
    }
    if (!nullToAbsent || readAtMs != null) {
      map['read_at_ms'] = Variable<int>(readAtMs);
    }
    return map;
  }

  MessageReceiptsCompanion toCompanion(bool nullToAbsent) {
    return MessageReceiptsCompanion(
      messageId: Value(messageId),
      memberId: Value(memberId),
      deliveredAtMs: deliveredAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(deliveredAtMs),
      readAtMs: readAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(readAtMs),
    );
  }

  factory MessageReceipt.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MessageReceipt(
      messageId: serializer.fromJson<String>(json['messageId']),
      memberId: serializer.fromJson<String>(json['memberId']),
      deliveredAtMs: serializer.fromJson<int?>(json['deliveredAtMs']),
      readAtMs: serializer.fromJson<int?>(json['readAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'messageId': serializer.toJson<String>(messageId),
      'memberId': serializer.toJson<String>(memberId),
      'deliveredAtMs': serializer.toJson<int?>(deliveredAtMs),
      'readAtMs': serializer.toJson<int?>(readAtMs),
    };
  }

  MessageReceipt copyWith({
    String? messageId,
    String? memberId,
    Value<int?> deliveredAtMs = const Value.absent(),
    Value<int?> readAtMs = const Value.absent(),
  }) => MessageReceipt(
    messageId: messageId ?? this.messageId,
    memberId: memberId ?? this.memberId,
    deliveredAtMs: deliveredAtMs.present
        ? deliveredAtMs.value
        : this.deliveredAtMs,
    readAtMs: readAtMs.present ? readAtMs.value : this.readAtMs,
  );
  MessageReceipt copyWithCompanion(MessageReceiptsCompanion data) {
    return MessageReceipt(
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      memberId: data.memberId.present ? data.memberId.value : this.memberId,
      deliveredAtMs: data.deliveredAtMs.present
          ? data.deliveredAtMs.value
          : this.deliveredAtMs,
      readAtMs: data.readAtMs.present ? data.readAtMs.value : this.readAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MessageReceipt(')
          ..write('messageId: $messageId, ')
          ..write('memberId: $memberId, ')
          ..write('deliveredAtMs: $deliveredAtMs, ')
          ..write('readAtMs: $readAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(messageId, memberId, deliveredAtMs, readAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MessageReceipt &&
          other.messageId == this.messageId &&
          other.memberId == this.memberId &&
          other.deliveredAtMs == this.deliveredAtMs &&
          other.readAtMs == this.readAtMs);
}

class MessageReceiptsCompanion extends UpdateCompanion<MessageReceipt> {
  final Value<String> messageId;
  final Value<String> memberId;
  final Value<int?> deliveredAtMs;
  final Value<int?> readAtMs;
  final Value<int> rowid;
  const MessageReceiptsCompanion({
    this.messageId = const Value.absent(),
    this.memberId = const Value.absent(),
    this.deliveredAtMs = const Value.absent(),
    this.readAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MessageReceiptsCompanion.insert({
    required String messageId,
    required String memberId,
    this.deliveredAtMs = const Value.absent(),
    this.readAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : messageId = Value(messageId),
       memberId = Value(memberId);
  static Insertable<MessageReceipt> custom({
    Expression<String>? messageId,
    Expression<String>? memberId,
    Expression<int>? deliveredAtMs,
    Expression<int>? readAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (messageId != null) 'message_id': messageId,
      if (memberId != null) 'member_id': memberId,
      if (deliveredAtMs != null) 'delivered_at_ms': deliveredAtMs,
      if (readAtMs != null) 'read_at_ms': readAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MessageReceiptsCompanion copyWith({
    Value<String>? messageId,
    Value<String>? memberId,
    Value<int?>? deliveredAtMs,
    Value<int?>? readAtMs,
    Value<int>? rowid,
  }) {
    return MessageReceiptsCompanion(
      messageId: messageId ?? this.messageId,
      memberId: memberId ?? this.memberId,
      deliveredAtMs: deliveredAtMs ?? this.deliveredAtMs,
      readAtMs: readAtMs ?? this.readAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (memberId.present) {
      map['member_id'] = Variable<String>(memberId.value);
    }
    if (deliveredAtMs.present) {
      map['delivered_at_ms'] = Variable<int>(deliveredAtMs.value);
    }
    if (readAtMs.present) {
      map['read_at_ms'] = Variable<int>(readAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessageReceiptsCompanion(')
          ..write('messageId: $messageId, ')
          ..write('memberId: $memberId, ')
          ..write('deliveredAtMs: $deliveredAtMs, ')
          ..write('readAtMs: $readAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChatLabelsTable extends ChatLabels
    with TableInfo<$ChatLabelsTable, ChatLabel> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChatLabelsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, color, createdAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'chat_labels';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChatLabel> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    } else if (isInserting) {
      context.missing(_colorMeta);
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ChatLabel map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChatLabel(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
    );
  }

  @override
  $ChatLabelsTable createAlias(String alias) {
    return $ChatLabelsTable(attachedDatabase, alias);
  }
}

class ChatLabel extends DataClass implements Insertable<ChatLabel> {
  final String id;
  final String name;
  final String color;
  final int createdAtMs;
  const ChatLabel({
    required this.id,
    required this.name,
    required this.color,
    required this.createdAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['color'] = Variable<String>(color);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  ChatLabelsCompanion toCompanion(bool nullToAbsent) {
    return ChatLabelsCompanion(
      id: Value(id),
      name: Value(name),
      color: Value(color),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory ChatLabel.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChatLabel(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      color: serializer.fromJson<String>(json['color']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'color': serializer.toJson<String>(color),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
    };
  }

  ChatLabel copyWith({
    String? id,
    String? name,
    String? color,
    int? createdAtMs,
  }) => ChatLabel(
    id: id ?? this.id,
    name: name ?? this.name,
    color: color ?? this.color,
    createdAtMs: createdAtMs ?? this.createdAtMs,
  );
  ChatLabel copyWithCompanion(ChatLabelsCompanion data) {
    return ChatLabel(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      color: data.color.present ? data.color.value : this.color,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChatLabel(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, color, createdAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChatLabel &&
          other.id == this.id &&
          other.name == this.name &&
          other.color == this.color &&
          other.createdAtMs == this.createdAtMs);
}

class ChatLabelsCompanion extends UpdateCompanion<ChatLabel> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> color;
  final Value<int> createdAtMs;
  final Value<int> rowid;
  const ChatLabelsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.color = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChatLabelsCompanion.insert({
    required String id,
    required String name,
    required String color,
    required int createdAtMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       color = Value(color),
       createdAtMs = Value(createdAtMs);
  static Insertable<ChatLabel> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? color,
    Expression<int>? createdAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (color != null) 'color': color,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChatLabelsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? color,
    Value<int>? createdAtMs,
    Value<int>? rowid,
  }) {
    return ChatLabelsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChatLabelsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChatLabelLinksTable extends ChatLabelLinks
    with TableInfo<$ChatLabelLinksTable, ChatLabelLink> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChatLabelLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _labelIdMeta = const VerificationMeta(
    'labelId',
  );
  @override
  late final GeneratedColumn<String> labelId = GeneratedColumn<String>(
    'label_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES chat_labels (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _chatIdMeta = const VerificationMeta('chatId');
  @override
  late final GeneratedColumn<String> chatId = GeneratedColumn<String>(
    'chat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES chats (id) ON DELETE CASCADE',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [labelId, chatId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'chat_label_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChatLabelLink> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('label_id')) {
      context.handle(
        _labelIdMeta,
        labelId.isAcceptableOrUnknown(data['label_id']!, _labelIdMeta),
      );
    } else if (isInserting) {
      context.missing(_labelIdMeta);
    }
    if (data.containsKey('chat_id')) {
      context.handle(
        _chatIdMeta,
        chatId.isAcceptableOrUnknown(data['chat_id']!, _chatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chatIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {labelId, chatId};
  @override
  ChatLabelLink map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChatLabelLink(
      labelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label_id'],
      )!,
      chatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chat_id'],
      )!,
    );
  }

  @override
  $ChatLabelLinksTable createAlias(String alias) {
    return $ChatLabelLinksTable(attachedDatabase, alias);
  }
}

class ChatLabelLink extends DataClass implements Insertable<ChatLabelLink> {
  final String labelId;
  final String chatId;
  const ChatLabelLink({required this.labelId, required this.chatId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['label_id'] = Variable<String>(labelId);
    map['chat_id'] = Variable<String>(chatId);
    return map;
  }

  ChatLabelLinksCompanion toCompanion(bool nullToAbsent) {
    return ChatLabelLinksCompanion(
      labelId: Value(labelId),
      chatId: Value(chatId),
    );
  }

  factory ChatLabelLink.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChatLabelLink(
      labelId: serializer.fromJson<String>(json['labelId']),
      chatId: serializer.fromJson<String>(json['chatId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'labelId': serializer.toJson<String>(labelId),
      'chatId': serializer.toJson<String>(chatId),
    };
  }

  ChatLabelLink copyWith({String? labelId, String? chatId}) => ChatLabelLink(
    labelId: labelId ?? this.labelId,
    chatId: chatId ?? this.chatId,
  );
  ChatLabelLink copyWithCompanion(ChatLabelLinksCompanion data) {
    return ChatLabelLink(
      labelId: data.labelId.present ? data.labelId.value : this.labelId,
      chatId: data.chatId.present ? data.chatId.value : this.chatId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChatLabelLink(')
          ..write('labelId: $labelId, ')
          ..write('chatId: $chatId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(labelId, chatId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChatLabelLink &&
          other.labelId == this.labelId &&
          other.chatId == this.chatId);
}

class ChatLabelLinksCompanion extends UpdateCompanion<ChatLabelLink> {
  final Value<String> labelId;
  final Value<String> chatId;
  final Value<int> rowid;
  const ChatLabelLinksCompanion({
    this.labelId = const Value.absent(),
    this.chatId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChatLabelLinksCompanion.insert({
    required String labelId,
    required String chatId,
    this.rowid = const Value.absent(),
  }) : labelId = Value(labelId),
       chatId = Value(chatId);
  static Insertable<ChatLabelLink> custom({
    Expression<String>? labelId,
    Expression<String>? chatId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (labelId != null) 'label_id': labelId,
      if (chatId != null) 'chat_id': chatId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChatLabelLinksCompanion copyWith({
    Value<String>? labelId,
    Value<String>? chatId,
    Value<int>? rowid,
  }) {
    return ChatLabelLinksCompanion(
      labelId: labelId ?? this.labelId,
      chatId: chatId ?? this.chatId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (labelId.present) {
      map['label_id'] = Variable<String>(labelId.value);
    }
    if (chatId.present) {
      map['chat_id'] = Variable<String>(chatId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChatLabelLinksCompanion(')
          ..write('labelId: $labelId, ')
          ..write('chatId: $chatId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MessageStarsTable extends MessageStars
    with TableInfo<$MessageStarsTable, MessageStar> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessageStarsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES messages (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _chatIdMeta = const VerificationMeta('chatId');
  @override
  late final GeneratedColumn<String> chatId = GeneratedColumn<String>(
    'chat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _starredAtMsMeta = const VerificationMeta(
    'starredAtMs',
  );
  @override
  late final GeneratedColumn<int> starredAtMs = GeneratedColumn<int>(
    'starred_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [messageId, chatId, starredAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'message_stars';
  @override
  VerificationContext validateIntegrity(
    Insertable<MessageStar> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_messageIdMeta);
    }
    if (data.containsKey('chat_id')) {
      context.handle(
        _chatIdMeta,
        chatId.isAcceptableOrUnknown(data['chat_id']!, _chatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chatIdMeta);
    }
    if (data.containsKey('starred_at_ms')) {
      context.handle(
        _starredAtMsMeta,
        starredAtMs.isAcceptableOrUnknown(
          data['starred_at_ms']!,
          _starredAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_starredAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {messageId};
  @override
  MessageStar map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MessageStar(
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      )!,
      chatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chat_id'],
      )!,
      starredAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}starred_at_ms'],
      )!,
    );
  }

  @override
  $MessageStarsTable createAlias(String alias) {
    return $MessageStarsTable(attachedDatabase, alias);
  }
}

class MessageStar extends DataClass implements Insertable<MessageStar> {
  final String messageId;
  final String chatId;
  final int starredAtMs;
  const MessageStar({
    required this.messageId,
    required this.chatId,
    required this.starredAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['message_id'] = Variable<String>(messageId);
    map['chat_id'] = Variable<String>(chatId);
    map['starred_at_ms'] = Variable<int>(starredAtMs);
    return map;
  }

  MessageStarsCompanion toCompanion(bool nullToAbsent) {
    return MessageStarsCompanion(
      messageId: Value(messageId),
      chatId: Value(chatId),
      starredAtMs: Value(starredAtMs),
    );
  }

  factory MessageStar.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MessageStar(
      messageId: serializer.fromJson<String>(json['messageId']),
      chatId: serializer.fromJson<String>(json['chatId']),
      starredAtMs: serializer.fromJson<int>(json['starredAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'messageId': serializer.toJson<String>(messageId),
      'chatId': serializer.toJson<String>(chatId),
      'starredAtMs': serializer.toJson<int>(starredAtMs),
    };
  }

  MessageStar copyWith({String? messageId, String? chatId, int? starredAtMs}) =>
      MessageStar(
        messageId: messageId ?? this.messageId,
        chatId: chatId ?? this.chatId,
        starredAtMs: starredAtMs ?? this.starredAtMs,
      );
  MessageStar copyWithCompanion(MessageStarsCompanion data) {
    return MessageStar(
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      chatId: data.chatId.present ? data.chatId.value : this.chatId,
      starredAtMs: data.starredAtMs.present
          ? data.starredAtMs.value
          : this.starredAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MessageStar(')
          ..write('messageId: $messageId, ')
          ..write('chatId: $chatId, ')
          ..write('starredAtMs: $starredAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(messageId, chatId, starredAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MessageStar &&
          other.messageId == this.messageId &&
          other.chatId == this.chatId &&
          other.starredAtMs == this.starredAtMs);
}

class MessageStarsCompanion extends UpdateCompanion<MessageStar> {
  final Value<String> messageId;
  final Value<String> chatId;
  final Value<int> starredAtMs;
  final Value<int> rowid;
  const MessageStarsCompanion({
    this.messageId = const Value.absent(),
    this.chatId = const Value.absent(),
    this.starredAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MessageStarsCompanion.insert({
    required String messageId,
    required String chatId,
    required int starredAtMs,
    this.rowid = const Value.absent(),
  }) : messageId = Value(messageId),
       chatId = Value(chatId),
       starredAtMs = Value(starredAtMs);
  static Insertable<MessageStar> custom({
    Expression<String>? messageId,
    Expression<String>? chatId,
    Expression<int>? starredAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (messageId != null) 'message_id': messageId,
      if (chatId != null) 'chat_id': chatId,
      if (starredAtMs != null) 'starred_at_ms': starredAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MessageStarsCompanion copyWith({
    Value<String>? messageId,
    Value<String>? chatId,
    Value<int>? starredAtMs,
    Value<int>? rowid,
  }) {
    return MessageStarsCompanion(
      messageId: messageId ?? this.messageId,
      chatId: chatId ?? this.chatId,
      starredAtMs: starredAtMs ?? this.starredAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (chatId.present) {
      map['chat_id'] = Variable<String>(chatId.value);
    }
    if (starredAtMs.present) {
      map['starred_at_ms'] = Variable<int>(starredAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessageStarsCompanion(')
          ..write('messageId: $messageId, ')
          ..write('chatId: $chatId, ')
          ..write('starredAtMs: $starredAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PinnedMessagesTable extends PinnedMessages
    with TableInfo<$PinnedMessagesTable, PinnedMessage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PinnedMessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES messages (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _chatIdMeta = const VerificationMeta('chatId');
  @override
  late final GeneratedColumn<String> chatId = GeneratedColumn<String>(
    'chat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pinnedAtMsMeta = const VerificationMeta(
    'pinnedAtMs',
  );
  @override
  late final GeneratedColumn<int> pinnedAtMs = GeneratedColumn<int>(
    'pinned_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [messageId, chatId, pinnedAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pinned_messages';
  @override
  VerificationContext validateIntegrity(
    Insertable<PinnedMessage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_messageIdMeta);
    }
    if (data.containsKey('chat_id')) {
      context.handle(
        _chatIdMeta,
        chatId.isAcceptableOrUnknown(data['chat_id']!, _chatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chatIdMeta);
    }
    if (data.containsKey('pinned_at_ms')) {
      context.handle(
        _pinnedAtMsMeta,
        pinnedAtMs.isAcceptableOrUnknown(
          data['pinned_at_ms']!,
          _pinnedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_pinnedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {messageId};
  @override
  PinnedMessage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PinnedMessage(
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      )!,
      chatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chat_id'],
      )!,
      pinnedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pinned_at_ms'],
      )!,
    );
  }

  @override
  $PinnedMessagesTable createAlias(String alias) {
    return $PinnedMessagesTable(attachedDatabase, alias);
  }
}

class PinnedMessage extends DataClass implements Insertable<PinnedMessage> {
  final String messageId;
  final String chatId;
  final int pinnedAtMs;
  const PinnedMessage({
    required this.messageId,
    required this.chatId,
    required this.pinnedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['message_id'] = Variable<String>(messageId);
    map['chat_id'] = Variable<String>(chatId);
    map['pinned_at_ms'] = Variable<int>(pinnedAtMs);
    return map;
  }

  PinnedMessagesCompanion toCompanion(bool nullToAbsent) {
    return PinnedMessagesCompanion(
      messageId: Value(messageId),
      chatId: Value(chatId),
      pinnedAtMs: Value(pinnedAtMs),
    );
  }

  factory PinnedMessage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PinnedMessage(
      messageId: serializer.fromJson<String>(json['messageId']),
      chatId: serializer.fromJson<String>(json['chatId']),
      pinnedAtMs: serializer.fromJson<int>(json['pinnedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'messageId': serializer.toJson<String>(messageId),
      'chatId': serializer.toJson<String>(chatId),
      'pinnedAtMs': serializer.toJson<int>(pinnedAtMs),
    };
  }

  PinnedMessage copyWith({
    String? messageId,
    String? chatId,
    int? pinnedAtMs,
  }) => PinnedMessage(
    messageId: messageId ?? this.messageId,
    chatId: chatId ?? this.chatId,
    pinnedAtMs: pinnedAtMs ?? this.pinnedAtMs,
  );
  PinnedMessage copyWithCompanion(PinnedMessagesCompanion data) {
    return PinnedMessage(
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      chatId: data.chatId.present ? data.chatId.value : this.chatId,
      pinnedAtMs: data.pinnedAtMs.present
          ? data.pinnedAtMs.value
          : this.pinnedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PinnedMessage(')
          ..write('messageId: $messageId, ')
          ..write('chatId: $chatId, ')
          ..write('pinnedAtMs: $pinnedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(messageId, chatId, pinnedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PinnedMessage &&
          other.messageId == this.messageId &&
          other.chatId == this.chatId &&
          other.pinnedAtMs == this.pinnedAtMs);
}

class PinnedMessagesCompanion extends UpdateCompanion<PinnedMessage> {
  final Value<String> messageId;
  final Value<String> chatId;
  final Value<int> pinnedAtMs;
  final Value<int> rowid;
  const PinnedMessagesCompanion({
    this.messageId = const Value.absent(),
    this.chatId = const Value.absent(),
    this.pinnedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PinnedMessagesCompanion.insert({
    required String messageId,
    required String chatId,
    required int pinnedAtMs,
    this.rowid = const Value.absent(),
  }) : messageId = Value(messageId),
       chatId = Value(chatId),
       pinnedAtMs = Value(pinnedAtMs);
  static Insertable<PinnedMessage> custom({
    Expression<String>? messageId,
    Expression<String>? chatId,
    Expression<int>? pinnedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (messageId != null) 'message_id': messageId,
      if (chatId != null) 'chat_id': chatId,
      if (pinnedAtMs != null) 'pinned_at_ms': pinnedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PinnedMessagesCompanion copyWith({
    Value<String>? messageId,
    Value<String>? chatId,
    Value<int>? pinnedAtMs,
    Value<int>? rowid,
  }) {
    return PinnedMessagesCompanion(
      messageId: messageId ?? this.messageId,
      chatId: chatId ?? this.chatId,
      pinnedAtMs: pinnedAtMs ?? this.pinnedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (chatId.present) {
      map['chat_id'] = Variable<String>(chatId.value);
    }
    if (pinnedAtMs.present) {
      map['pinned_at_ms'] = Variable<int>(pinnedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PinnedMessagesCompanion(')
          ..write('messageId: $messageId, ')
          ..write('chatId: $chatId, ')
          ..write('pinnedAtMs: $pinnedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PersonasTable extends Personas with TableInfo<$PersonasTable, Persona> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PersonasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bioMeta = const VerificationMeta('bio');
  @override
  late final GeneratedColumn<String> bio = GeneratedColumn<String>(
    'bio',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorRingMeta = const VerificationMeta(
    'colorRing',
  );
  @override
  late final GeneratedColumn<String> colorRing = GeneratedColumn<String>(
    'color_ring',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _photoMeta = const VerificationMeta('photo');
  @override
  late final GeneratedColumn<Uint8List> photo = GeneratedColumn<Uint8List>(
    'photo',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    bio,
    colorRing,
    photo,
    createdAtMs,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'personas';
  @override
  VerificationContext validateIntegrity(
    Insertable<Persona> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('bio')) {
      context.handle(
        _bioMeta,
        bio.isAcceptableOrUnknown(data['bio']!, _bioMeta),
      );
    } else if (isInserting) {
      context.missing(_bioMeta);
    }
    if (data.containsKey('color_ring')) {
      context.handle(
        _colorRingMeta,
        colorRing.isAcceptableOrUnknown(data['color_ring']!, _colorRingMeta),
      );
    } else if (isInserting) {
      context.missing(_colorRingMeta);
    }
    if (data.containsKey('photo')) {
      context.handle(
        _photoMeta,
        photo.isAcceptableOrUnknown(data['photo']!, _photoMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Persona map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Persona(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      bio: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bio'],
      )!,
      colorRing: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_ring'],
      )!,
      photo: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}photo'],
      ),
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  $PersonasTable createAlias(String alias) {
    return $PersonasTable(attachedDatabase, alias);
  }
}

class Persona extends DataClass implements Insertable<Persona> {
  final String id;
  final String name;
  final String bio;
  final String colorRing;
  final Uint8List? photo;
  final int createdAtMs;
  final int updatedAtMs;
  const Persona({
    required this.id,
    required this.name,
    required this.bio,
    required this.colorRing,
    this.photo,
    required this.createdAtMs,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['bio'] = Variable<String>(bio);
    map['color_ring'] = Variable<String>(colorRing);
    if (!nullToAbsent || photo != null) {
      map['photo'] = Variable<Uint8List>(photo);
    }
    map['created_at_ms'] = Variable<int>(createdAtMs);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  PersonasCompanion toCompanion(bool nullToAbsent) {
    return PersonasCompanion(
      id: Value(id),
      name: Value(name),
      bio: Value(bio),
      colorRing: Value(colorRing),
      photo: photo == null && nullToAbsent
          ? const Value.absent()
          : Value(photo),
      createdAtMs: Value(createdAtMs),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory Persona.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Persona(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      bio: serializer.fromJson<String>(json['bio']),
      colorRing: serializer.fromJson<String>(json['colorRing']),
      photo: serializer.fromJson<Uint8List?>(json['photo']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'bio': serializer.toJson<String>(bio),
      'colorRing': serializer.toJson<String>(colorRing),
      'photo': serializer.toJson<Uint8List?>(photo),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  Persona copyWith({
    String? id,
    String? name,
    String? bio,
    String? colorRing,
    Value<Uint8List?> photo = const Value.absent(),
    int? createdAtMs,
    int? updatedAtMs,
  }) => Persona(
    id: id ?? this.id,
    name: name ?? this.name,
    bio: bio ?? this.bio,
    colorRing: colorRing ?? this.colorRing,
    photo: photo.present ? photo.value : this.photo,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  Persona copyWithCompanion(PersonasCompanion data) {
    return Persona(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      bio: data.bio.present ? data.bio.value : this.bio,
      colorRing: data.colorRing.present ? data.colorRing.value : this.colorRing,
      photo: data.photo.present ? data.photo.value : this.photo,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Persona(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('bio: $bio, ')
          ..write('colorRing: $colorRing, ')
          ..write('photo: $photo, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    bio,
    colorRing,
    $driftBlobEquality.hash(photo),
    createdAtMs,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Persona &&
          other.id == this.id &&
          other.name == this.name &&
          other.bio == this.bio &&
          other.colorRing == this.colorRing &&
          $driftBlobEquality.equals(other.photo, this.photo) &&
          other.createdAtMs == this.createdAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class PersonasCompanion extends UpdateCompanion<Persona> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> bio;
  final Value<String> colorRing;
  final Value<Uint8List?> photo;
  final Value<int> createdAtMs;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const PersonasCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.bio = const Value.absent(),
    this.colorRing = const Value.absent(),
    this.photo = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PersonasCompanion.insert({
    required String id,
    required String name,
    required String bio,
    required String colorRing,
    this.photo = const Value.absent(),
    required int createdAtMs,
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       bio = Value(bio),
       colorRing = Value(colorRing),
       createdAtMs = Value(createdAtMs),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<Persona> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? bio,
    Expression<String>? colorRing,
    Expression<Uint8List>? photo,
    Expression<int>? createdAtMs,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (bio != null) 'bio': bio,
      if (colorRing != null) 'color_ring': colorRing,
      if (photo != null) 'photo': photo,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PersonasCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? bio,
    Value<String>? colorRing,
    Value<Uint8List?>? photo,
    Value<int>? createdAtMs,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return PersonasCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      bio: bio ?? this.bio,
      colorRing: colorRing ?? this.colorRing,
      photo: photo ?? this.photo,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (bio.present) {
      map['bio'] = Variable<String>(bio.value);
    }
    if (colorRing.present) {
      map['color_ring'] = Variable<String>(colorRing.value);
    }
    if (photo.present) {
      map['photo'] = Variable<Uint8List>(photo.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PersonasCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('bio: $bio, ')
          ..write('colorRing: $colorRing, ')
          ..write('photo: $photo, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChatPersonasTable extends ChatPersonas
    with TableInfo<$ChatPersonasTable, ChatPersona> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChatPersonasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _chatIdMeta = const VerificationMeta('chatId');
  @override
  late final GeneratedColumn<String> chatId = GeneratedColumn<String>(
    'chat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES chats (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _personaIdMeta = const VerificationMeta(
    'personaId',
  );
  @override
  late final GeneratedColumn<String> personaId = GeneratedColumn<String>(
    'persona_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES personas (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _assignedAtMsMeta = const VerificationMeta(
    'assignedAtMs',
  );
  @override
  late final GeneratedColumn<int> assignedAtMs = GeneratedColumn<int>(
    'assigned_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [chatId, personaId, assignedAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'chat_personas';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChatPersona> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('chat_id')) {
      context.handle(
        _chatIdMeta,
        chatId.isAcceptableOrUnknown(data['chat_id']!, _chatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chatIdMeta);
    }
    if (data.containsKey('persona_id')) {
      context.handle(
        _personaIdMeta,
        personaId.isAcceptableOrUnknown(data['persona_id']!, _personaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_personaIdMeta);
    }
    if (data.containsKey('assigned_at_ms')) {
      context.handle(
        _assignedAtMsMeta,
        assignedAtMs.isAcceptableOrUnknown(
          data['assigned_at_ms']!,
          _assignedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_assignedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {chatId};
  @override
  ChatPersona map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChatPersona(
      chatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chat_id'],
      )!,
      personaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}persona_id'],
      )!,
      assignedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}assigned_at_ms'],
      )!,
    );
  }

  @override
  $ChatPersonasTable createAlias(String alias) {
    return $ChatPersonasTable(attachedDatabase, alias);
  }
}

class ChatPersona extends DataClass implements Insertable<ChatPersona> {
  final String chatId;
  final String personaId;
  final int assignedAtMs;
  const ChatPersona({
    required this.chatId,
    required this.personaId,
    required this.assignedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['chat_id'] = Variable<String>(chatId);
    map['persona_id'] = Variable<String>(personaId);
    map['assigned_at_ms'] = Variable<int>(assignedAtMs);
    return map;
  }

  ChatPersonasCompanion toCompanion(bool nullToAbsent) {
    return ChatPersonasCompanion(
      chatId: Value(chatId),
      personaId: Value(personaId),
      assignedAtMs: Value(assignedAtMs),
    );
  }

  factory ChatPersona.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChatPersona(
      chatId: serializer.fromJson<String>(json['chatId']),
      personaId: serializer.fromJson<String>(json['personaId']),
      assignedAtMs: serializer.fromJson<int>(json['assignedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'chatId': serializer.toJson<String>(chatId),
      'personaId': serializer.toJson<String>(personaId),
      'assignedAtMs': serializer.toJson<int>(assignedAtMs),
    };
  }

  ChatPersona copyWith({
    String? chatId,
    String? personaId,
    int? assignedAtMs,
  }) => ChatPersona(
    chatId: chatId ?? this.chatId,
    personaId: personaId ?? this.personaId,
    assignedAtMs: assignedAtMs ?? this.assignedAtMs,
  );
  ChatPersona copyWithCompanion(ChatPersonasCompanion data) {
    return ChatPersona(
      chatId: data.chatId.present ? data.chatId.value : this.chatId,
      personaId: data.personaId.present ? data.personaId.value : this.personaId,
      assignedAtMs: data.assignedAtMs.present
          ? data.assignedAtMs.value
          : this.assignedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChatPersona(')
          ..write('chatId: $chatId, ')
          ..write('personaId: $personaId, ')
          ..write('assignedAtMs: $assignedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(chatId, personaId, assignedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChatPersona &&
          other.chatId == this.chatId &&
          other.personaId == this.personaId &&
          other.assignedAtMs == this.assignedAtMs);
}

class ChatPersonasCompanion extends UpdateCompanion<ChatPersona> {
  final Value<String> chatId;
  final Value<String> personaId;
  final Value<int> assignedAtMs;
  final Value<int> rowid;
  const ChatPersonasCompanion({
    this.chatId = const Value.absent(),
    this.personaId = const Value.absent(),
    this.assignedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChatPersonasCompanion.insert({
    required String chatId,
    required String personaId,
    required int assignedAtMs,
    this.rowid = const Value.absent(),
  }) : chatId = Value(chatId),
       personaId = Value(personaId),
       assignedAtMs = Value(assignedAtMs);
  static Insertable<ChatPersona> custom({
    Expression<String>? chatId,
    Expression<String>? personaId,
    Expression<int>? assignedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (chatId != null) 'chat_id': chatId,
      if (personaId != null) 'persona_id': personaId,
      if (assignedAtMs != null) 'assigned_at_ms': assignedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChatPersonasCompanion copyWith({
    Value<String>? chatId,
    Value<String>? personaId,
    Value<int>? assignedAtMs,
    Value<int>? rowid,
  }) {
    return ChatPersonasCompanion(
      chatId: chatId ?? this.chatId,
      personaId: personaId ?? this.personaId,
      assignedAtMs: assignedAtMs ?? this.assignedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (chatId.present) {
      map['chat_id'] = Variable<String>(chatId.value);
    }
    if (personaId.present) {
      map['persona_id'] = Variable<String>(personaId.value);
    }
    if (assignedAtMs.present) {
      map['assigned_at_ms'] = Variable<int>(assignedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChatPersonasCompanion(')
          ..write('chatId: $chatId, ')
          ..write('personaId: $personaId, ')
          ..write('assignedAtMs: $assignedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BurnerUsernamesTable extends BurnerUsernames
    with TableInfo<$BurnerUsernamesTable, BurnerUsername> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BurnerUsernamesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _usernameMeta = const VerificationMeta(
    'username',
  );
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
    'username',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expiresAtMsMeta = const VerificationMeta(
    'expiresAtMs',
  );
  @override
  late final GeneratedColumn<int> expiresAtMs = GeneratedColumn<int>(
    'expires_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _extendedOnceMeta = const VerificationMeta(
    'extendedOnce',
  );
  @override
  late final GeneratedColumn<bool> extendedOnce = GeneratedColumn<bool>(
    'extended_once',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("extended_once" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _revokedAtMsMeta = const VerificationMeta(
    'revokedAtMs',
  );
  @override
  late final GeneratedColumn<int> revokedAtMs = GeneratedColumn<int>(
    'revoked_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chatsArchivedMeta = const VerificationMeta(
    'chatsArchived',
  );
  @override
  late final GeneratedColumn<bool> chatsArchived = GeneratedColumn<bool>(
    'chats_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("chats_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    username,
    createdAtMs,
    expiresAtMs,
    extendedOnce,
    revokedAtMs,
    chatsArchived,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'burner_usernames';
  @override
  VerificationContext validateIntegrity(
    Insertable<BurnerUsername> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('username')) {
      context.handle(
        _usernameMeta,
        username.isAcceptableOrUnknown(data['username']!, _usernameMeta),
      );
    } else if (isInserting) {
      context.missing(_usernameMeta);
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('expires_at_ms')) {
      context.handle(
        _expiresAtMsMeta,
        expiresAtMs.isAcceptableOrUnknown(
          data['expires_at_ms']!,
          _expiresAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expiresAtMsMeta);
    }
    if (data.containsKey('extended_once')) {
      context.handle(
        _extendedOnceMeta,
        extendedOnce.isAcceptableOrUnknown(
          data['extended_once']!,
          _extendedOnceMeta,
        ),
      );
    }
    if (data.containsKey('revoked_at_ms')) {
      context.handle(
        _revokedAtMsMeta,
        revokedAtMs.isAcceptableOrUnknown(
          data['revoked_at_ms']!,
          _revokedAtMsMeta,
        ),
      );
    }
    if (data.containsKey('chats_archived')) {
      context.handle(
        _chatsArchivedMeta,
        chatsArchived.isAcceptableOrUnknown(
          data['chats_archived']!,
          _chatsArchivedMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {username};
  @override
  BurnerUsername map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BurnerUsername(
      username: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}username'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      expiresAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expires_at_ms'],
      )!,
      extendedOnce: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}extended_once'],
      )!,
      revokedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revoked_at_ms'],
      ),
      chatsArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}chats_archived'],
      )!,
    );
  }

  @override
  $BurnerUsernamesTable createAlias(String alias) {
    return $BurnerUsernamesTable(attachedDatabase, alias);
  }
}

class BurnerUsername extends DataClass implements Insertable<BurnerUsername> {
  final String username;
  final int createdAtMs;
  final int expiresAtMs;
  final bool extendedOnce;
  final int? revokedAtMs;
  final bool chatsArchived;
  const BurnerUsername({
    required this.username,
    required this.createdAtMs,
    required this.expiresAtMs,
    required this.extendedOnce,
    this.revokedAtMs,
    required this.chatsArchived,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['username'] = Variable<String>(username);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    map['expires_at_ms'] = Variable<int>(expiresAtMs);
    map['extended_once'] = Variable<bool>(extendedOnce);
    if (!nullToAbsent || revokedAtMs != null) {
      map['revoked_at_ms'] = Variable<int>(revokedAtMs);
    }
    map['chats_archived'] = Variable<bool>(chatsArchived);
    return map;
  }

  BurnerUsernamesCompanion toCompanion(bool nullToAbsent) {
    return BurnerUsernamesCompanion(
      username: Value(username),
      createdAtMs: Value(createdAtMs),
      expiresAtMs: Value(expiresAtMs),
      extendedOnce: Value(extendedOnce),
      revokedAtMs: revokedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(revokedAtMs),
      chatsArchived: Value(chatsArchived),
    );
  }

  factory BurnerUsername.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BurnerUsername(
      username: serializer.fromJson<String>(json['username']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      expiresAtMs: serializer.fromJson<int>(json['expiresAtMs']),
      extendedOnce: serializer.fromJson<bool>(json['extendedOnce']),
      revokedAtMs: serializer.fromJson<int?>(json['revokedAtMs']),
      chatsArchived: serializer.fromJson<bool>(json['chatsArchived']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'username': serializer.toJson<String>(username),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'expiresAtMs': serializer.toJson<int>(expiresAtMs),
      'extendedOnce': serializer.toJson<bool>(extendedOnce),
      'revokedAtMs': serializer.toJson<int?>(revokedAtMs),
      'chatsArchived': serializer.toJson<bool>(chatsArchived),
    };
  }

  BurnerUsername copyWith({
    String? username,
    int? createdAtMs,
    int? expiresAtMs,
    bool? extendedOnce,
    Value<int?> revokedAtMs = const Value.absent(),
    bool? chatsArchived,
  }) => BurnerUsername(
    username: username ?? this.username,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    expiresAtMs: expiresAtMs ?? this.expiresAtMs,
    extendedOnce: extendedOnce ?? this.extendedOnce,
    revokedAtMs: revokedAtMs.present ? revokedAtMs.value : this.revokedAtMs,
    chatsArchived: chatsArchived ?? this.chatsArchived,
  );
  BurnerUsername copyWithCompanion(BurnerUsernamesCompanion data) {
    return BurnerUsername(
      username: data.username.present ? data.username.value : this.username,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      expiresAtMs: data.expiresAtMs.present
          ? data.expiresAtMs.value
          : this.expiresAtMs,
      extendedOnce: data.extendedOnce.present
          ? data.extendedOnce.value
          : this.extendedOnce,
      revokedAtMs: data.revokedAtMs.present
          ? data.revokedAtMs.value
          : this.revokedAtMs,
      chatsArchived: data.chatsArchived.present
          ? data.chatsArchived.value
          : this.chatsArchived,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BurnerUsername(')
          ..write('username: $username, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('expiresAtMs: $expiresAtMs, ')
          ..write('extendedOnce: $extendedOnce, ')
          ..write('revokedAtMs: $revokedAtMs, ')
          ..write('chatsArchived: $chatsArchived')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    username,
    createdAtMs,
    expiresAtMs,
    extendedOnce,
    revokedAtMs,
    chatsArchived,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BurnerUsername &&
          other.username == this.username &&
          other.createdAtMs == this.createdAtMs &&
          other.expiresAtMs == this.expiresAtMs &&
          other.extendedOnce == this.extendedOnce &&
          other.revokedAtMs == this.revokedAtMs &&
          other.chatsArchived == this.chatsArchived);
}

class BurnerUsernamesCompanion extends UpdateCompanion<BurnerUsername> {
  final Value<String> username;
  final Value<int> createdAtMs;
  final Value<int> expiresAtMs;
  final Value<bool> extendedOnce;
  final Value<int?> revokedAtMs;
  final Value<bool> chatsArchived;
  final Value<int> rowid;
  const BurnerUsernamesCompanion({
    this.username = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.expiresAtMs = const Value.absent(),
    this.extendedOnce = const Value.absent(),
    this.revokedAtMs = const Value.absent(),
    this.chatsArchived = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BurnerUsernamesCompanion.insert({
    required String username,
    required int createdAtMs,
    required int expiresAtMs,
    this.extendedOnce = const Value.absent(),
    this.revokedAtMs = const Value.absent(),
    this.chatsArchived = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : username = Value(username),
       createdAtMs = Value(createdAtMs),
       expiresAtMs = Value(expiresAtMs);
  static Insertable<BurnerUsername> custom({
    Expression<String>? username,
    Expression<int>? createdAtMs,
    Expression<int>? expiresAtMs,
    Expression<bool>? extendedOnce,
    Expression<int>? revokedAtMs,
    Expression<bool>? chatsArchived,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (username != null) 'username': username,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (expiresAtMs != null) 'expires_at_ms': expiresAtMs,
      if (extendedOnce != null) 'extended_once': extendedOnce,
      if (revokedAtMs != null) 'revoked_at_ms': revokedAtMs,
      if (chatsArchived != null) 'chats_archived': chatsArchived,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BurnerUsernamesCompanion copyWith({
    Value<String>? username,
    Value<int>? createdAtMs,
    Value<int>? expiresAtMs,
    Value<bool>? extendedOnce,
    Value<int?>? revokedAtMs,
    Value<bool>? chatsArchived,
    Value<int>? rowid,
  }) {
    return BurnerUsernamesCompanion(
      username: username ?? this.username,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      expiresAtMs: expiresAtMs ?? this.expiresAtMs,
      extendedOnce: extendedOnce ?? this.extendedOnce,
      revokedAtMs: revokedAtMs ?? this.revokedAtMs,
      chatsArchived: chatsArchived ?? this.chatsArchived,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (expiresAtMs.present) {
      map['expires_at_ms'] = Variable<int>(expiresAtMs.value);
    }
    if (extendedOnce.present) {
      map['extended_once'] = Variable<bool>(extendedOnce.value);
    }
    if (revokedAtMs.present) {
      map['revoked_at_ms'] = Variable<int>(revokedAtMs.value);
    }
    if (chatsArchived.present) {
      map['chats_archived'] = Variable<bool>(chatsArchived.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BurnerUsernamesCompanion(')
          ..write('username: $username, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('expiresAtMs: $expiresAtMs, ')
          ..write('extendedOnce: $extendedOnce, ')
          ..write('revokedAtMs: $revokedAtMs, ')
          ..write('chatsArchived: $chatsArchived, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SavedItemsTable extends SavedItems
    with TableInfo<$SavedItemsTable, SavedItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('text'),
  );
  static const VerificationMeta _attachmentNameMeta = const VerificationMeta(
    'attachmentName',
  );
  @override
  late final GeneratedColumn<String> attachmentName = GeneratedColumn<String>(
    'attachment_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _attachmentPathMeta = const VerificationMeta(
    'attachmentPath',
  );
  @override
  late final GeneratedColumn<String> attachmentPath = GeneratedColumn<String>(
    'attachment_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    body,
    kind,
    attachmentName,
    attachmentPath,
    durationMs,
    createdAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('attachment_name')) {
      context.handle(
        _attachmentNameMeta,
        attachmentName.isAcceptableOrUnknown(
          data['attachment_name']!,
          _attachmentNameMeta,
        ),
      );
    }
    if (data.containsKey('attachment_path')) {
      context.handle(
        _attachmentPathMeta,
        attachmentPath.isAcceptableOrUnknown(
          data['attachment_path']!,
          _attachmentPathMeta,
        ),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavedItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      attachmentName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachment_name'],
      ),
      attachmentPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachment_path'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
    );
  }

  @override
  $SavedItemsTable createAlias(String alias) {
    return $SavedItemsTable(attachedDatabase, alias);
  }
}

class SavedItem extends DataClass implements Insertable<SavedItem> {
  final String id;
  final String body;
  final String kind;
  final String? attachmentName;
  final String? attachmentPath;
  final int? durationMs;
  final int createdAtMs;
  const SavedItem({
    required this.id,
    required this.body,
    required this.kind,
    this.attachmentName,
    this.attachmentPath,
    this.durationMs,
    required this.createdAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['body'] = Variable<String>(body);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || attachmentName != null) {
      map['attachment_name'] = Variable<String>(attachmentName);
    }
    if (!nullToAbsent || attachmentPath != null) {
      map['attachment_path'] = Variable<String>(attachmentPath);
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  SavedItemsCompanion toCompanion(bool nullToAbsent) {
    return SavedItemsCompanion(
      id: Value(id),
      body: Value(body),
      kind: Value(kind),
      attachmentName: attachmentName == null && nullToAbsent
          ? const Value.absent()
          : Value(attachmentName),
      attachmentPath: attachmentPath == null && nullToAbsent
          ? const Value.absent()
          : Value(attachmentPath),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory SavedItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedItem(
      id: serializer.fromJson<String>(json['id']),
      body: serializer.fromJson<String>(json['body']),
      kind: serializer.fromJson<String>(json['kind']),
      attachmentName: serializer.fromJson<String?>(json['attachmentName']),
      attachmentPath: serializer.fromJson<String?>(json['attachmentPath']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'body': serializer.toJson<String>(body),
      'kind': serializer.toJson<String>(kind),
      'attachmentName': serializer.toJson<String?>(attachmentName),
      'attachmentPath': serializer.toJson<String?>(attachmentPath),
      'durationMs': serializer.toJson<int?>(durationMs),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
    };
  }

  SavedItem copyWith({
    String? id,
    String? body,
    String? kind,
    Value<String?> attachmentName = const Value.absent(),
    Value<String?> attachmentPath = const Value.absent(),
    Value<int?> durationMs = const Value.absent(),
    int? createdAtMs,
  }) => SavedItem(
    id: id ?? this.id,
    body: body ?? this.body,
    kind: kind ?? this.kind,
    attachmentName: attachmentName.present
        ? attachmentName.value
        : this.attachmentName,
    attachmentPath: attachmentPath.present
        ? attachmentPath.value
        : this.attachmentPath,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
    createdAtMs: createdAtMs ?? this.createdAtMs,
  );
  SavedItem copyWithCompanion(SavedItemsCompanion data) {
    return SavedItem(
      id: data.id.present ? data.id.value : this.id,
      body: data.body.present ? data.body.value : this.body,
      kind: data.kind.present ? data.kind.value : this.kind,
      attachmentName: data.attachmentName.present
          ? data.attachmentName.value
          : this.attachmentName,
      attachmentPath: data.attachmentPath.present
          ? data.attachmentPath.value
          : this.attachmentPath,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedItem(')
          ..write('id: $id, ')
          ..write('body: $body, ')
          ..write('kind: $kind, ')
          ..write('attachmentName: $attachmentName, ')
          ..write('attachmentPath: $attachmentPath, ')
          ..write('durationMs: $durationMs, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    body,
    kind,
    attachmentName,
    attachmentPath,
    durationMs,
    createdAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedItem &&
          other.id == this.id &&
          other.body == this.body &&
          other.kind == this.kind &&
          other.attachmentName == this.attachmentName &&
          other.attachmentPath == this.attachmentPath &&
          other.durationMs == this.durationMs &&
          other.createdAtMs == this.createdAtMs);
}

class SavedItemsCompanion extends UpdateCompanion<SavedItem> {
  final Value<String> id;
  final Value<String> body;
  final Value<String> kind;
  final Value<String?> attachmentName;
  final Value<String?> attachmentPath;
  final Value<int?> durationMs;
  final Value<int> createdAtMs;
  final Value<int> rowid;
  const SavedItemsCompanion({
    this.id = const Value.absent(),
    this.body = const Value.absent(),
    this.kind = const Value.absent(),
    this.attachmentName = const Value.absent(),
    this.attachmentPath = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavedItemsCompanion.insert({
    required String id,
    this.body = const Value.absent(),
    this.kind = const Value.absent(),
    this.attachmentName = const Value.absent(),
    this.attachmentPath = const Value.absent(),
    this.durationMs = const Value.absent(),
    required int createdAtMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAtMs = Value(createdAtMs);
  static Insertable<SavedItem> custom({
    Expression<String>? id,
    Expression<String>? body,
    Expression<String>? kind,
    Expression<String>? attachmentName,
    Expression<String>? attachmentPath,
    Expression<int>? durationMs,
    Expression<int>? createdAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (body != null) 'body': body,
      if (kind != null) 'kind': kind,
      if (attachmentName != null) 'attachment_name': attachmentName,
      if (attachmentPath != null) 'attachment_path': attachmentPath,
      if (durationMs != null) 'duration_ms': durationMs,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavedItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? body,
    Value<String>? kind,
    Value<String?>? attachmentName,
    Value<String?>? attachmentPath,
    Value<int?>? durationMs,
    Value<int>? createdAtMs,
    Value<int>? rowid,
  }) {
    return SavedItemsCompanion(
      id: id ?? this.id,
      body: body ?? this.body,
      kind: kind ?? this.kind,
      attachmentName: attachmentName ?? this.attachmentName,
      attachmentPath: attachmentPath ?? this.attachmentPath,
      durationMs: durationMs ?? this.durationMs,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (attachmentName.present) {
      map['attachment_name'] = Variable<String>(attachmentName.value);
    }
    if (attachmentPath.present) {
      map['attachment_path'] = Variable<String>(attachmentPath.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedItemsCompanion(')
          ..write('id: $id, ')
          ..write('body: $body, ')
          ..write('kind: $kind, ')
          ..write('attachmentName: $attachmentName, ')
          ..write('attachmentPath: $attachmentPath, ')
          ..write('durationMs: $durationMs, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SavedItemTagsTable extends SavedItemTags
    with TableInfo<$SavedItemTagsTable, SavedItemTag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedItemTagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES saved_items (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _tagMeta = const VerificationMeta('tag');
  @override
  late final GeneratedColumn<String> tag = GeneratedColumn<String>(
    'tag',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [itemId, tag];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_item_tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedItemTag> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('tag')) {
      context.handle(
        _tagMeta,
        tag.isAcceptableOrUnknown(data['tag']!, _tagMeta),
      );
    } else if (isInserting) {
      context.missing(_tagMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemId, tag};
  @override
  SavedItemTag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedItemTag(
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      tag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag'],
      )!,
    );
  }

  @override
  $SavedItemTagsTable createAlias(String alias) {
    return $SavedItemTagsTable(attachedDatabase, alias);
  }
}

class SavedItemTag extends DataClass implements Insertable<SavedItemTag> {
  final String itemId;
  final String tag;
  const SavedItemTag({required this.itemId, required this.tag});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_id'] = Variable<String>(itemId);
    map['tag'] = Variable<String>(tag);
    return map;
  }

  SavedItemTagsCompanion toCompanion(bool nullToAbsent) {
    return SavedItemTagsCompanion(itemId: Value(itemId), tag: Value(tag));
  }

  factory SavedItemTag.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedItemTag(
      itemId: serializer.fromJson<String>(json['itemId']),
      tag: serializer.fromJson<String>(json['tag']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'itemId': serializer.toJson<String>(itemId),
      'tag': serializer.toJson<String>(tag),
    };
  }

  SavedItemTag copyWith({String? itemId, String? tag}) =>
      SavedItemTag(itemId: itemId ?? this.itemId, tag: tag ?? this.tag);
  SavedItemTag copyWithCompanion(SavedItemTagsCompanion data) {
    return SavedItemTag(
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      tag: data.tag.present ? data.tag.value : this.tag,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedItemTag(')
          ..write('itemId: $itemId, ')
          ..write('tag: $tag')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(itemId, tag);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedItemTag &&
          other.itemId == this.itemId &&
          other.tag == this.tag);
}

class SavedItemTagsCompanion extends UpdateCompanion<SavedItemTag> {
  final Value<String> itemId;
  final Value<String> tag;
  final Value<int> rowid;
  const SavedItemTagsCompanion({
    this.itemId = const Value.absent(),
    this.tag = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavedItemTagsCompanion.insert({
    required String itemId,
    required String tag,
    this.rowid = const Value.absent(),
  }) : itemId = Value(itemId),
       tag = Value(tag);
  static Insertable<SavedItemTag> custom({
    Expression<String>? itemId,
    Expression<String>? tag,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (itemId != null) 'item_id': itemId,
      if (tag != null) 'tag': tag,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavedItemTagsCompanion copyWith({
    Value<String>? itemId,
    Value<String>? tag,
    Value<int>? rowid,
  }) {
    return SavedItemTagsCompanion(
      itemId: itemId ?? this.itemId,
      tag: tag ?? this.tag,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (tag.present) {
      map['tag'] = Variable<String>(tag.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedItemTagsCompanion(')
          ..write('itemId: $itemId, ')
          ..write('tag: $tag, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MediaAttachmentsTable extends MediaAttachments
    with TableInfo<$MediaAttachmentsTable, MediaAttachment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaAttachmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chatIdMeta = const VerificationMeta('chatId');
  @override
  late final GeneratedColumn<String> chatId = GeneratedColumn<String>(
    'chat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    chatId,
    messageId,
    kind,
    name,
    path,
    sizeBytes,
    durationMs,
    createdAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_attachments';
  @override
  VerificationContext validateIntegrity(
    Insertable<MediaAttachment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('chat_id')) {
      context.handle(
        _chatIdMeta,
        chatId.isAcceptableOrUnknown(data['chat_id']!, _chatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chatIdMeta);
    }
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MediaAttachment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaAttachment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      chatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chat_id'],
      )!,
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      ),
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      ),
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
    );
  }

  @override
  $MediaAttachmentsTable createAlias(String alias) {
    return $MediaAttachmentsTable(attachedDatabase, alias);
  }
}

class MediaAttachment extends DataClass implements Insertable<MediaAttachment> {
  final String id;
  final String chatId;
  final String? messageId;
  final String kind;
  final String name;
  final String? path;
  final int sizeBytes;
  final int? durationMs;
  final int createdAtMs;
  const MediaAttachment({
    required this.id,
    required this.chatId,
    this.messageId,
    required this.kind,
    required this.name,
    this.path,
    required this.sizeBytes,
    this.durationMs,
    required this.createdAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['chat_id'] = Variable<String>(chatId);
    if (!nullToAbsent || messageId != null) {
      map['message_id'] = Variable<String>(messageId);
    }
    map['kind'] = Variable<String>(kind);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || path != null) {
      map['path'] = Variable<String>(path);
    }
    map['size_bytes'] = Variable<int>(sizeBytes);
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  MediaAttachmentsCompanion toCompanion(bool nullToAbsent) {
    return MediaAttachmentsCompanion(
      id: Value(id),
      chatId: Value(chatId),
      messageId: messageId == null && nullToAbsent
          ? const Value.absent()
          : Value(messageId),
      kind: Value(kind),
      name: Value(name),
      path: path == null && nullToAbsent ? const Value.absent() : Value(path),
      sizeBytes: Value(sizeBytes),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory MediaAttachment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaAttachment(
      id: serializer.fromJson<String>(json['id']),
      chatId: serializer.fromJson<String>(json['chatId']),
      messageId: serializer.fromJson<String?>(json['messageId']),
      kind: serializer.fromJson<String>(json['kind']),
      name: serializer.fromJson<String>(json['name']),
      path: serializer.fromJson<String?>(json['path']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'chatId': serializer.toJson<String>(chatId),
      'messageId': serializer.toJson<String?>(messageId),
      'kind': serializer.toJson<String>(kind),
      'name': serializer.toJson<String>(name),
      'path': serializer.toJson<String?>(path),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'durationMs': serializer.toJson<int?>(durationMs),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
    };
  }

  MediaAttachment copyWith({
    String? id,
    String? chatId,
    Value<String?> messageId = const Value.absent(),
    String? kind,
    String? name,
    Value<String?> path = const Value.absent(),
    int? sizeBytes,
    Value<int?> durationMs = const Value.absent(),
    int? createdAtMs,
  }) => MediaAttachment(
    id: id ?? this.id,
    chatId: chatId ?? this.chatId,
    messageId: messageId.present ? messageId.value : this.messageId,
    kind: kind ?? this.kind,
    name: name ?? this.name,
    path: path.present ? path.value : this.path,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
    createdAtMs: createdAtMs ?? this.createdAtMs,
  );
  MediaAttachment copyWithCompanion(MediaAttachmentsCompanion data) {
    return MediaAttachment(
      id: data.id.present ? data.id.value : this.id,
      chatId: data.chatId.present ? data.chatId.value : this.chatId,
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      kind: data.kind.present ? data.kind.value : this.kind,
      name: data.name.present ? data.name.value : this.name,
      path: data.path.present ? data.path.value : this.path,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaAttachment(')
          ..write('id: $id, ')
          ..write('chatId: $chatId, ')
          ..write('messageId: $messageId, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('path: $path, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('durationMs: $durationMs, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    chatId,
    messageId,
    kind,
    name,
    path,
    sizeBytes,
    durationMs,
    createdAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaAttachment &&
          other.id == this.id &&
          other.chatId == this.chatId &&
          other.messageId == this.messageId &&
          other.kind == this.kind &&
          other.name == this.name &&
          other.path == this.path &&
          other.sizeBytes == this.sizeBytes &&
          other.durationMs == this.durationMs &&
          other.createdAtMs == this.createdAtMs);
}

class MediaAttachmentsCompanion extends UpdateCompanion<MediaAttachment> {
  final Value<String> id;
  final Value<String> chatId;
  final Value<String?> messageId;
  final Value<String> kind;
  final Value<String> name;
  final Value<String?> path;
  final Value<int> sizeBytes;
  final Value<int?> durationMs;
  final Value<int> createdAtMs;
  final Value<int> rowid;
  const MediaAttachmentsCompanion({
    this.id = const Value.absent(),
    this.chatId = const Value.absent(),
    this.messageId = const Value.absent(),
    this.kind = const Value.absent(),
    this.name = const Value.absent(),
    this.path = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MediaAttachmentsCompanion.insert({
    required String id,
    required String chatId,
    this.messageId = const Value.absent(),
    required String kind,
    required String name,
    this.path = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.durationMs = const Value.absent(),
    required int createdAtMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       chatId = Value(chatId),
       kind = Value(kind),
       name = Value(name),
       createdAtMs = Value(createdAtMs);
  static Insertable<MediaAttachment> custom({
    Expression<String>? id,
    Expression<String>? chatId,
    Expression<String>? messageId,
    Expression<String>? kind,
    Expression<String>? name,
    Expression<String>? path,
    Expression<int>? sizeBytes,
    Expression<int>? durationMs,
    Expression<int>? createdAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (chatId != null) 'chat_id': chatId,
      if (messageId != null) 'message_id': messageId,
      if (kind != null) 'kind': kind,
      if (name != null) 'name': name,
      if (path != null) 'path': path,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (durationMs != null) 'duration_ms': durationMs,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MediaAttachmentsCompanion copyWith({
    Value<String>? id,
    Value<String>? chatId,
    Value<String?>? messageId,
    Value<String>? kind,
    Value<String>? name,
    Value<String?>? path,
    Value<int>? sizeBytes,
    Value<int?>? durationMs,
    Value<int>? createdAtMs,
    Value<int>? rowid,
  }) {
    return MediaAttachmentsCompanion(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      messageId: messageId ?? this.messageId,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      path: path ?? this.path,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      durationMs: durationMs ?? this.durationMs,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (chatId.present) {
      map['chat_id'] = Variable<String>(chatId.value);
    }
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaAttachmentsCompanion(')
          ..write('id: $id, ')
          ..write('chatId: $chatId, ')
          ..write('messageId: $messageId, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('path: $path, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('durationMs: $durationMs, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MessageRulesTable extends MessageRules
    with TableInfo<$MessageRulesTable, MessageRule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessageRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chatIdMeta = const VerificationMeta('chatId');
  @override
  late final GeneratedColumn<String> chatId = GeneratedColumn<String>(
    'chat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _allowForwardMeta = const VerificationMeta(
    'allowForward',
  );
  @override
  late final GeneratedColumn<bool> allowForward = GeneratedColumn<bool>(
    'allow_forward',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("allow_forward" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _allowCopyMeta = const VerificationMeta(
    'allowCopy',
  );
  @override
  late final GeneratedColumn<bool> allowCopy = GeneratedColumn<bool>(
    'allow_copy',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("allow_copy" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _hideFromSearchMeta = const VerificationMeta(
    'hideFromSearch',
  );
  @override
  late final GeneratedColumn<bool> hideFromSearch = GeneratedColumn<bool>(
    'hide_from_search',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hide_from_search" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hideFromAiMeta = const VerificationMeta(
    'hideFromAi',
  );
  @override
  late final GeneratedColumn<bool> hideFromAi = GeneratedColumn<bool>(
    'hide_from_ai',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hide_from_ai" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _expireAfterSecondsMeta =
      const VerificationMeta('expireAfterSeconds');
  @override
  late final GeneratedColumn<int> expireAfterSeconds = GeneratedColumn<int>(
    'expire_after_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deleteAfterReadMeta = const VerificationMeta(
    'deleteAfterRead',
  );
  @override
  late final GeneratedColumn<bool> deleteAfterRead = GeneratedColumn<bool>(
    'delete_after_read',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("delete_after_read" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _requireUnlockMeta = const VerificationMeta(
    'requireUnlock',
  );
  @override
  late final GeneratedColumn<bool> requireUnlock = GeneratedColumn<bool>(
    'require_unlock',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("require_unlock" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _badgeSeenMeta = const VerificationMeta(
    'badgeSeen',
  );
  @override
  late final GeneratedColumn<bool> badgeSeen = GeneratedColumn<bool>(
    'badge_seen',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("badge_seen" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    messageId,
    chatId,
    allowForward,
    allowCopy,
    hideFromSearch,
    hideFromAi,
    expireAfterSeconds,
    deleteAfterRead,
    requireUnlock,
    templateId,
    badgeSeen,
    createdAtMs,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'message_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<MessageRule> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_messageIdMeta);
    }
    if (data.containsKey('chat_id')) {
      context.handle(
        _chatIdMeta,
        chatId.isAcceptableOrUnknown(data['chat_id']!, _chatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chatIdMeta);
    }
    if (data.containsKey('allow_forward')) {
      context.handle(
        _allowForwardMeta,
        allowForward.isAcceptableOrUnknown(
          data['allow_forward']!,
          _allowForwardMeta,
        ),
      );
    }
    if (data.containsKey('allow_copy')) {
      context.handle(
        _allowCopyMeta,
        allowCopy.isAcceptableOrUnknown(data['allow_copy']!, _allowCopyMeta),
      );
    }
    if (data.containsKey('hide_from_search')) {
      context.handle(
        _hideFromSearchMeta,
        hideFromSearch.isAcceptableOrUnknown(
          data['hide_from_search']!,
          _hideFromSearchMeta,
        ),
      );
    }
    if (data.containsKey('hide_from_ai')) {
      context.handle(
        _hideFromAiMeta,
        hideFromAi.isAcceptableOrUnknown(
          data['hide_from_ai']!,
          _hideFromAiMeta,
        ),
      );
    }
    if (data.containsKey('expire_after_seconds')) {
      context.handle(
        _expireAfterSecondsMeta,
        expireAfterSeconds.isAcceptableOrUnknown(
          data['expire_after_seconds']!,
          _expireAfterSecondsMeta,
        ),
      );
    }
    if (data.containsKey('delete_after_read')) {
      context.handle(
        _deleteAfterReadMeta,
        deleteAfterRead.isAcceptableOrUnknown(
          data['delete_after_read']!,
          _deleteAfterReadMeta,
        ),
      );
    }
    if (data.containsKey('require_unlock')) {
      context.handle(
        _requireUnlockMeta,
        requireUnlock.isAcceptableOrUnknown(
          data['require_unlock']!,
          _requireUnlockMeta,
        ),
      );
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    }
    if (data.containsKey('badge_seen')) {
      context.handle(
        _badgeSeenMeta,
        badgeSeen.isAcceptableOrUnknown(data['badge_seen']!, _badgeSeenMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {messageId};
  @override
  MessageRule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MessageRule(
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      )!,
      chatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chat_id'],
      )!,
      allowForward: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}allow_forward'],
      )!,
      allowCopy: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}allow_copy'],
      )!,
      hideFromSearch: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hide_from_search'],
      )!,
      hideFromAi: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hide_from_ai'],
      )!,
      expireAfterSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expire_after_seconds'],
      ),
      deleteAfterRead: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}delete_after_read'],
      )!,
      requireUnlock: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}require_unlock'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      ),
      badgeSeen: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}badge_seen'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  $MessageRulesTable createAlias(String alias) {
    return $MessageRulesTable(attachedDatabase, alias);
  }
}

class MessageRule extends DataClass implements Insertable<MessageRule> {
  final String messageId;
  final String chatId;
  final bool allowForward;
  final bool allowCopy;
  final bool hideFromSearch;
  final bool hideFromAi;
  final int? expireAfterSeconds;
  final bool deleteAfterRead;
  final bool requireUnlock;
  final String? templateId;
  final bool badgeSeen;
  final int createdAtMs;
  final int updatedAtMs;
  const MessageRule({
    required this.messageId,
    required this.chatId,
    required this.allowForward,
    required this.allowCopy,
    required this.hideFromSearch,
    required this.hideFromAi,
    this.expireAfterSeconds,
    required this.deleteAfterRead,
    required this.requireUnlock,
    this.templateId,
    required this.badgeSeen,
    required this.createdAtMs,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['message_id'] = Variable<String>(messageId);
    map['chat_id'] = Variable<String>(chatId);
    map['allow_forward'] = Variable<bool>(allowForward);
    map['allow_copy'] = Variable<bool>(allowCopy);
    map['hide_from_search'] = Variable<bool>(hideFromSearch);
    map['hide_from_ai'] = Variable<bool>(hideFromAi);
    if (!nullToAbsent || expireAfterSeconds != null) {
      map['expire_after_seconds'] = Variable<int>(expireAfterSeconds);
    }
    map['delete_after_read'] = Variable<bool>(deleteAfterRead);
    map['require_unlock'] = Variable<bool>(requireUnlock);
    if (!nullToAbsent || templateId != null) {
      map['template_id'] = Variable<String>(templateId);
    }
    map['badge_seen'] = Variable<bool>(badgeSeen);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  MessageRulesCompanion toCompanion(bool nullToAbsent) {
    return MessageRulesCompanion(
      messageId: Value(messageId),
      chatId: Value(chatId),
      allowForward: Value(allowForward),
      allowCopy: Value(allowCopy),
      hideFromSearch: Value(hideFromSearch),
      hideFromAi: Value(hideFromAi),
      expireAfterSeconds: expireAfterSeconds == null && nullToAbsent
          ? const Value.absent()
          : Value(expireAfterSeconds),
      deleteAfterRead: Value(deleteAfterRead),
      requireUnlock: Value(requireUnlock),
      templateId: templateId == null && nullToAbsent
          ? const Value.absent()
          : Value(templateId),
      badgeSeen: Value(badgeSeen),
      createdAtMs: Value(createdAtMs),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory MessageRule.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MessageRule(
      messageId: serializer.fromJson<String>(json['messageId']),
      chatId: serializer.fromJson<String>(json['chatId']),
      allowForward: serializer.fromJson<bool>(json['allowForward']),
      allowCopy: serializer.fromJson<bool>(json['allowCopy']),
      hideFromSearch: serializer.fromJson<bool>(json['hideFromSearch']),
      hideFromAi: serializer.fromJson<bool>(json['hideFromAi']),
      expireAfterSeconds: serializer.fromJson<int?>(json['expireAfterSeconds']),
      deleteAfterRead: serializer.fromJson<bool>(json['deleteAfterRead']),
      requireUnlock: serializer.fromJson<bool>(json['requireUnlock']),
      templateId: serializer.fromJson<String?>(json['templateId']),
      badgeSeen: serializer.fromJson<bool>(json['badgeSeen']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'messageId': serializer.toJson<String>(messageId),
      'chatId': serializer.toJson<String>(chatId),
      'allowForward': serializer.toJson<bool>(allowForward),
      'allowCopy': serializer.toJson<bool>(allowCopy),
      'hideFromSearch': serializer.toJson<bool>(hideFromSearch),
      'hideFromAi': serializer.toJson<bool>(hideFromAi),
      'expireAfterSeconds': serializer.toJson<int?>(expireAfterSeconds),
      'deleteAfterRead': serializer.toJson<bool>(deleteAfterRead),
      'requireUnlock': serializer.toJson<bool>(requireUnlock),
      'templateId': serializer.toJson<String?>(templateId),
      'badgeSeen': serializer.toJson<bool>(badgeSeen),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  MessageRule copyWith({
    String? messageId,
    String? chatId,
    bool? allowForward,
    bool? allowCopy,
    bool? hideFromSearch,
    bool? hideFromAi,
    Value<int?> expireAfterSeconds = const Value.absent(),
    bool? deleteAfterRead,
    bool? requireUnlock,
    Value<String?> templateId = const Value.absent(),
    bool? badgeSeen,
    int? createdAtMs,
    int? updatedAtMs,
  }) => MessageRule(
    messageId: messageId ?? this.messageId,
    chatId: chatId ?? this.chatId,
    allowForward: allowForward ?? this.allowForward,
    allowCopy: allowCopy ?? this.allowCopy,
    hideFromSearch: hideFromSearch ?? this.hideFromSearch,
    hideFromAi: hideFromAi ?? this.hideFromAi,
    expireAfterSeconds: expireAfterSeconds.present
        ? expireAfterSeconds.value
        : this.expireAfterSeconds,
    deleteAfterRead: deleteAfterRead ?? this.deleteAfterRead,
    requireUnlock: requireUnlock ?? this.requireUnlock,
    templateId: templateId.present ? templateId.value : this.templateId,
    badgeSeen: badgeSeen ?? this.badgeSeen,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  MessageRule copyWithCompanion(MessageRulesCompanion data) {
    return MessageRule(
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      chatId: data.chatId.present ? data.chatId.value : this.chatId,
      allowForward: data.allowForward.present
          ? data.allowForward.value
          : this.allowForward,
      allowCopy: data.allowCopy.present ? data.allowCopy.value : this.allowCopy,
      hideFromSearch: data.hideFromSearch.present
          ? data.hideFromSearch.value
          : this.hideFromSearch,
      hideFromAi: data.hideFromAi.present
          ? data.hideFromAi.value
          : this.hideFromAi,
      expireAfterSeconds: data.expireAfterSeconds.present
          ? data.expireAfterSeconds.value
          : this.expireAfterSeconds,
      deleteAfterRead: data.deleteAfterRead.present
          ? data.deleteAfterRead.value
          : this.deleteAfterRead,
      requireUnlock: data.requireUnlock.present
          ? data.requireUnlock.value
          : this.requireUnlock,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      badgeSeen: data.badgeSeen.present ? data.badgeSeen.value : this.badgeSeen,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MessageRule(')
          ..write('messageId: $messageId, ')
          ..write('chatId: $chatId, ')
          ..write('allowForward: $allowForward, ')
          ..write('allowCopy: $allowCopy, ')
          ..write('hideFromSearch: $hideFromSearch, ')
          ..write('hideFromAi: $hideFromAi, ')
          ..write('expireAfterSeconds: $expireAfterSeconds, ')
          ..write('deleteAfterRead: $deleteAfterRead, ')
          ..write('requireUnlock: $requireUnlock, ')
          ..write('templateId: $templateId, ')
          ..write('badgeSeen: $badgeSeen, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    messageId,
    chatId,
    allowForward,
    allowCopy,
    hideFromSearch,
    hideFromAi,
    expireAfterSeconds,
    deleteAfterRead,
    requireUnlock,
    templateId,
    badgeSeen,
    createdAtMs,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MessageRule &&
          other.messageId == this.messageId &&
          other.chatId == this.chatId &&
          other.allowForward == this.allowForward &&
          other.allowCopy == this.allowCopy &&
          other.hideFromSearch == this.hideFromSearch &&
          other.hideFromAi == this.hideFromAi &&
          other.expireAfterSeconds == this.expireAfterSeconds &&
          other.deleteAfterRead == this.deleteAfterRead &&
          other.requireUnlock == this.requireUnlock &&
          other.templateId == this.templateId &&
          other.badgeSeen == this.badgeSeen &&
          other.createdAtMs == this.createdAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class MessageRulesCompanion extends UpdateCompanion<MessageRule> {
  final Value<String> messageId;
  final Value<String> chatId;
  final Value<bool> allowForward;
  final Value<bool> allowCopy;
  final Value<bool> hideFromSearch;
  final Value<bool> hideFromAi;
  final Value<int?> expireAfterSeconds;
  final Value<bool> deleteAfterRead;
  final Value<bool> requireUnlock;
  final Value<String?> templateId;
  final Value<bool> badgeSeen;
  final Value<int> createdAtMs;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const MessageRulesCompanion({
    this.messageId = const Value.absent(),
    this.chatId = const Value.absent(),
    this.allowForward = const Value.absent(),
    this.allowCopy = const Value.absent(),
    this.hideFromSearch = const Value.absent(),
    this.hideFromAi = const Value.absent(),
    this.expireAfterSeconds = const Value.absent(),
    this.deleteAfterRead = const Value.absent(),
    this.requireUnlock = const Value.absent(),
    this.templateId = const Value.absent(),
    this.badgeSeen = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MessageRulesCompanion.insert({
    required String messageId,
    required String chatId,
    this.allowForward = const Value.absent(),
    this.allowCopy = const Value.absent(),
    this.hideFromSearch = const Value.absent(),
    this.hideFromAi = const Value.absent(),
    this.expireAfterSeconds = const Value.absent(),
    this.deleteAfterRead = const Value.absent(),
    this.requireUnlock = const Value.absent(),
    this.templateId = const Value.absent(),
    this.badgeSeen = const Value.absent(),
    required int createdAtMs,
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : messageId = Value(messageId),
       chatId = Value(chatId),
       createdAtMs = Value(createdAtMs),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<MessageRule> custom({
    Expression<String>? messageId,
    Expression<String>? chatId,
    Expression<bool>? allowForward,
    Expression<bool>? allowCopy,
    Expression<bool>? hideFromSearch,
    Expression<bool>? hideFromAi,
    Expression<int>? expireAfterSeconds,
    Expression<bool>? deleteAfterRead,
    Expression<bool>? requireUnlock,
    Expression<String>? templateId,
    Expression<bool>? badgeSeen,
    Expression<int>? createdAtMs,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (messageId != null) 'message_id': messageId,
      if (chatId != null) 'chat_id': chatId,
      if (allowForward != null) 'allow_forward': allowForward,
      if (allowCopy != null) 'allow_copy': allowCopy,
      if (hideFromSearch != null) 'hide_from_search': hideFromSearch,
      if (hideFromAi != null) 'hide_from_ai': hideFromAi,
      if (expireAfterSeconds != null)
        'expire_after_seconds': expireAfterSeconds,
      if (deleteAfterRead != null) 'delete_after_read': deleteAfterRead,
      if (requireUnlock != null) 'require_unlock': requireUnlock,
      if (templateId != null) 'template_id': templateId,
      if (badgeSeen != null) 'badge_seen': badgeSeen,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MessageRulesCompanion copyWith({
    Value<String>? messageId,
    Value<String>? chatId,
    Value<bool>? allowForward,
    Value<bool>? allowCopy,
    Value<bool>? hideFromSearch,
    Value<bool>? hideFromAi,
    Value<int?>? expireAfterSeconds,
    Value<bool>? deleteAfterRead,
    Value<bool>? requireUnlock,
    Value<String?>? templateId,
    Value<bool>? badgeSeen,
    Value<int>? createdAtMs,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return MessageRulesCompanion(
      messageId: messageId ?? this.messageId,
      chatId: chatId ?? this.chatId,
      allowForward: allowForward ?? this.allowForward,
      allowCopy: allowCopy ?? this.allowCopy,
      hideFromSearch: hideFromSearch ?? this.hideFromSearch,
      hideFromAi: hideFromAi ?? this.hideFromAi,
      expireAfterSeconds: expireAfterSeconds ?? this.expireAfterSeconds,
      deleteAfterRead: deleteAfterRead ?? this.deleteAfterRead,
      requireUnlock: requireUnlock ?? this.requireUnlock,
      templateId: templateId ?? this.templateId,
      badgeSeen: badgeSeen ?? this.badgeSeen,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (chatId.present) {
      map['chat_id'] = Variable<String>(chatId.value);
    }
    if (allowForward.present) {
      map['allow_forward'] = Variable<bool>(allowForward.value);
    }
    if (allowCopy.present) {
      map['allow_copy'] = Variable<bool>(allowCopy.value);
    }
    if (hideFromSearch.present) {
      map['hide_from_search'] = Variable<bool>(hideFromSearch.value);
    }
    if (hideFromAi.present) {
      map['hide_from_ai'] = Variable<bool>(hideFromAi.value);
    }
    if (expireAfterSeconds.present) {
      map['expire_after_seconds'] = Variable<int>(expireAfterSeconds.value);
    }
    if (deleteAfterRead.present) {
      map['delete_after_read'] = Variable<bool>(deleteAfterRead.value);
    }
    if (requireUnlock.present) {
      map['require_unlock'] = Variable<bool>(requireUnlock.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (badgeSeen.present) {
      map['badge_seen'] = Variable<bool>(badgeSeen.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessageRulesCompanion(')
          ..write('messageId: $messageId, ')
          ..write('chatId: $chatId, ')
          ..write('allowForward: $allowForward, ')
          ..write('allowCopy: $allowCopy, ')
          ..write('hideFromSearch: $hideFromSearch, ')
          ..write('hideFromAi: $hideFromAi, ')
          ..write('expireAfterSeconds: $expireAfterSeconds, ')
          ..write('deleteAfterRead: $deleteAfterRead, ')
          ..write('requireUnlock: $requireUnlock, ')
          ..write('templateId: $templateId, ')
          ..write('badgeSeen: $badgeSeen, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChatRulesTable extends ChatRules
    with TableInfo<$ChatRulesTable, ChatRule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChatRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _chatIdMeta = const VerificationMeta('chatId');
  @override
  late final GeneratedColumn<String> chatId = GeneratedColumn<String>(
    'chat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _blockExportMeta = const VerificationMeta(
    'blockExport',
  );
  @override
  late final GeneratedColumn<bool> blockExport = GeneratedColumn<bool>(
    'block_export',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("block_export" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _blockAutoDownloadMeta = const VerificationMeta(
    'blockAutoDownload',
  );
  @override
  late final GeneratedColumn<bool> blockAutoDownload = GeneratedColumn<bool>(
    'block_auto_download',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("block_auto_download" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _blockAiMeta = const VerificationMeta(
    'blockAi',
  );
  @override
  late final GeneratedColumn<bool> blockAi = GeneratedColumn<bool>(
    'block_ai',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("block_ai" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _blockForwardingMeta = const VerificationMeta(
    'blockForwarding',
  );
  @override
  late final GeneratedColumn<bool> blockForwarding = GeneratedColumn<bool>(
    'block_forwarding',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("block_forwarding" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _mutualAgreementMeta = const VerificationMeta(
    'mutualAgreement',
  );
  @override
  late final GeneratedColumn<bool> mutualAgreement = GeneratedColumn<bool>(
    'mutual_agreement',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("mutual_agreement" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _agreedByOtherMeta = const VerificationMeta(
    'agreedByOther',
  );
  @override
  late final GeneratedColumn<bool> agreedByOther = GeneratedColumn<bool>(
    'agreed_by_other',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("agreed_by_other" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _badgeSeenMeta = const VerificationMeta(
    'badgeSeen',
  );
  @override
  late final GeneratedColumn<bool> badgeSeen = GeneratedColumn<bool>(
    'badge_seen',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("badge_seen" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    chatId,
    blockExport,
    blockAutoDownload,
    blockAi,
    blockForwarding,
    mutualAgreement,
    agreedByOther,
    templateId,
    badgeSeen,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'chat_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChatRule> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('chat_id')) {
      context.handle(
        _chatIdMeta,
        chatId.isAcceptableOrUnknown(data['chat_id']!, _chatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chatIdMeta);
    }
    if (data.containsKey('block_export')) {
      context.handle(
        _blockExportMeta,
        blockExport.isAcceptableOrUnknown(
          data['block_export']!,
          _blockExportMeta,
        ),
      );
    }
    if (data.containsKey('block_auto_download')) {
      context.handle(
        _blockAutoDownloadMeta,
        blockAutoDownload.isAcceptableOrUnknown(
          data['block_auto_download']!,
          _blockAutoDownloadMeta,
        ),
      );
    }
    if (data.containsKey('block_ai')) {
      context.handle(
        _blockAiMeta,
        blockAi.isAcceptableOrUnknown(data['block_ai']!, _blockAiMeta),
      );
    }
    if (data.containsKey('block_forwarding')) {
      context.handle(
        _blockForwardingMeta,
        blockForwarding.isAcceptableOrUnknown(
          data['block_forwarding']!,
          _blockForwardingMeta,
        ),
      );
    }
    if (data.containsKey('mutual_agreement')) {
      context.handle(
        _mutualAgreementMeta,
        mutualAgreement.isAcceptableOrUnknown(
          data['mutual_agreement']!,
          _mutualAgreementMeta,
        ),
      );
    }
    if (data.containsKey('agreed_by_other')) {
      context.handle(
        _agreedByOtherMeta,
        agreedByOther.isAcceptableOrUnknown(
          data['agreed_by_other']!,
          _agreedByOtherMeta,
        ),
      );
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    }
    if (data.containsKey('badge_seen')) {
      context.handle(
        _badgeSeenMeta,
        badgeSeen.isAcceptableOrUnknown(data['badge_seen']!, _badgeSeenMeta),
      );
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {chatId};
  @override
  ChatRule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChatRule(
      chatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chat_id'],
      )!,
      blockExport: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}block_export'],
      )!,
      blockAutoDownload: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}block_auto_download'],
      )!,
      blockAi: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}block_ai'],
      )!,
      blockForwarding: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}block_forwarding'],
      )!,
      mutualAgreement: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}mutual_agreement'],
      )!,
      agreedByOther: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}agreed_by_other'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      ),
      badgeSeen: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}badge_seen'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  $ChatRulesTable createAlias(String alias) {
    return $ChatRulesTable(attachedDatabase, alias);
  }
}

class ChatRule extends DataClass implements Insertable<ChatRule> {
  final String chatId;
  final bool blockExport;
  final bool blockAutoDownload;
  final bool blockAi;
  final bool blockForwarding;
  final bool mutualAgreement;
  final bool agreedByOther;
  final String? templateId;
  final bool badgeSeen;
  final int updatedAtMs;
  const ChatRule({
    required this.chatId,
    required this.blockExport,
    required this.blockAutoDownload,
    required this.blockAi,
    required this.blockForwarding,
    required this.mutualAgreement,
    required this.agreedByOther,
    this.templateId,
    required this.badgeSeen,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['chat_id'] = Variable<String>(chatId);
    map['block_export'] = Variable<bool>(blockExport);
    map['block_auto_download'] = Variable<bool>(blockAutoDownload);
    map['block_ai'] = Variable<bool>(blockAi);
    map['block_forwarding'] = Variable<bool>(blockForwarding);
    map['mutual_agreement'] = Variable<bool>(mutualAgreement);
    map['agreed_by_other'] = Variable<bool>(agreedByOther);
    if (!nullToAbsent || templateId != null) {
      map['template_id'] = Variable<String>(templateId);
    }
    map['badge_seen'] = Variable<bool>(badgeSeen);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  ChatRulesCompanion toCompanion(bool nullToAbsent) {
    return ChatRulesCompanion(
      chatId: Value(chatId),
      blockExport: Value(blockExport),
      blockAutoDownload: Value(blockAutoDownload),
      blockAi: Value(blockAi),
      blockForwarding: Value(blockForwarding),
      mutualAgreement: Value(mutualAgreement),
      agreedByOther: Value(agreedByOther),
      templateId: templateId == null && nullToAbsent
          ? const Value.absent()
          : Value(templateId),
      badgeSeen: Value(badgeSeen),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory ChatRule.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChatRule(
      chatId: serializer.fromJson<String>(json['chatId']),
      blockExport: serializer.fromJson<bool>(json['blockExport']),
      blockAutoDownload: serializer.fromJson<bool>(json['blockAutoDownload']),
      blockAi: serializer.fromJson<bool>(json['blockAi']),
      blockForwarding: serializer.fromJson<bool>(json['blockForwarding']),
      mutualAgreement: serializer.fromJson<bool>(json['mutualAgreement']),
      agreedByOther: serializer.fromJson<bool>(json['agreedByOther']),
      templateId: serializer.fromJson<String?>(json['templateId']),
      badgeSeen: serializer.fromJson<bool>(json['badgeSeen']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'chatId': serializer.toJson<String>(chatId),
      'blockExport': serializer.toJson<bool>(blockExport),
      'blockAutoDownload': serializer.toJson<bool>(blockAutoDownload),
      'blockAi': serializer.toJson<bool>(blockAi),
      'blockForwarding': serializer.toJson<bool>(blockForwarding),
      'mutualAgreement': serializer.toJson<bool>(mutualAgreement),
      'agreedByOther': serializer.toJson<bool>(agreedByOther),
      'templateId': serializer.toJson<String?>(templateId),
      'badgeSeen': serializer.toJson<bool>(badgeSeen),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  ChatRule copyWith({
    String? chatId,
    bool? blockExport,
    bool? blockAutoDownload,
    bool? blockAi,
    bool? blockForwarding,
    bool? mutualAgreement,
    bool? agreedByOther,
    Value<String?> templateId = const Value.absent(),
    bool? badgeSeen,
    int? updatedAtMs,
  }) => ChatRule(
    chatId: chatId ?? this.chatId,
    blockExport: blockExport ?? this.blockExport,
    blockAutoDownload: blockAutoDownload ?? this.blockAutoDownload,
    blockAi: blockAi ?? this.blockAi,
    blockForwarding: blockForwarding ?? this.blockForwarding,
    mutualAgreement: mutualAgreement ?? this.mutualAgreement,
    agreedByOther: agreedByOther ?? this.agreedByOther,
    templateId: templateId.present ? templateId.value : this.templateId,
    badgeSeen: badgeSeen ?? this.badgeSeen,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  ChatRule copyWithCompanion(ChatRulesCompanion data) {
    return ChatRule(
      chatId: data.chatId.present ? data.chatId.value : this.chatId,
      blockExport: data.blockExport.present
          ? data.blockExport.value
          : this.blockExport,
      blockAutoDownload: data.blockAutoDownload.present
          ? data.blockAutoDownload.value
          : this.blockAutoDownload,
      blockAi: data.blockAi.present ? data.blockAi.value : this.blockAi,
      blockForwarding: data.blockForwarding.present
          ? data.blockForwarding.value
          : this.blockForwarding,
      mutualAgreement: data.mutualAgreement.present
          ? data.mutualAgreement.value
          : this.mutualAgreement,
      agreedByOther: data.agreedByOther.present
          ? data.agreedByOther.value
          : this.agreedByOther,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      badgeSeen: data.badgeSeen.present ? data.badgeSeen.value : this.badgeSeen,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChatRule(')
          ..write('chatId: $chatId, ')
          ..write('blockExport: $blockExport, ')
          ..write('blockAutoDownload: $blockAutoDownload, ')
          ..write('blockAi: $blockAi, ')
          ..write('blockForwarding: $blockForwarding, ')
          ..write('mutualAgreement: $mutualAgreement, ')
          ..write('agreedByOther: $agreedByOther, ')
          ..write('templateId: $templateId, ')
          ..write('badgeSeen: $badgeSeen, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    chatId,
    blockExport,
    blockAutoDownload,
    blockAi,
    blockForwarding,
    mutualAgreement,
    agreedByOther,
    templateId,
    badgeSeen,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChatRule &&
          other.chatId == this.chatId &&
          other.blockExport == this.blockExport &&
          other.blockAutoDownload == this.blockAutoDownload &&
          other.blockAi == this.blockAi &&
          other.blockForwarding == this.blockForwarding &&
          other.mutualAgreement == this.mutualAgreement &&
          other.agreedByOther == this.agreedByOther &&
          other.templateId == this.templateId &&
          other.badgeSeen == this.badgeSeen &&
          other.updatedAtMs == this.updatedAtMs);
}

class ChatRulesCompanion extends UpdateCompanion<ChatRule> {
  final Value<String> chatId;
  final Value<bool> blockExport;
  final Value<bool> blockAutoDownload;
  final Value<bool> blockAi;
  final Value<bool> blockForwarding;
  final Value<bool> mutualAgreement;
  final Value<bool> agreedByOther;
  final Value<String?> templateId;
  final Value<bool> badgeSeen;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const ChatRulesCompanion({
    this.chatId = const Value.absent(),
    this.blockExport = const Value.absent(),
    this.blockAutoDownload = const Value.absent(),
    this.blockAi = const Value.absent(),
    this.blockForwarding = const Value.absent(),
    this.mutualAgreement = const Value.absent(),
    this.agreedByOther = const Value.absent(),
    this.templateId = const Value.absent(),
    this.badgeSeen = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChatRulesCompanion.insert({
    required String chatId,
    this.blockExport = const Value.absent(),
    this.blockAutoDownload = const Value.absent(),
    this.blockAi = const Value.absent(),
    this.blockForwarding = const Value.absent(),
    this.mutualAgreement = const Value.absent(),
    this.agreedByOther = const Value.absent(),
    this.templateId = const Value.absent(),
    this.badgeSeen = const Value.absent(),
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : chatId = Value(chatId),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<ChatRule> custom({
    Expression<String>? chatId,
    Expression<bool>? blockExport,
    Expression<bool>? blockAutoDownload,
    Expression<bool>? blockAi,
    Expression<bool>? blockForwarding,
    Expression<bool>? mutualAgreement,
    Expression<bool>? agreedByOther,
    Expression<String>? templateId,
    Expression<bool>? badgeSeen,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (chatId != null) 'chat_id': chatId,
      if (blockExport != null) 'block_export': blockExport,
      if (blockAutoDownload != null) 'block_auto_download': blockAutoDownload,
      if (blockAi != null) 'block_ai': blockAi,
      if (blockForwarding != null) 'block_forwarding': blockForwarding,
      if (mutualAgreement != null) 'mutual_agreement': mutualAgreement,
      if (agreedByOther != null) 'agreed_by_other': agreedByOther,
      if (templateId != null) 'template_id': templateId,
      if (badgeSeen != null) 'badge_seen': badgeSeen,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChatRulesCompanion copyWith({
    Value<String>? chatId,
    Value<bool>? blockExport,
    Value<bool>? blockAutoDownload,
    Value<bool>? blockAi,
    Value<bool>? blockForwarding,
    Value<bool>? mutualAgreement,
    Value<bool>? agreedByOther,
    Value<String?>? templateId,
    Value<bool>? badgeSeen,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return ChatRulesCompanion(
      chatId: chatId ?? this.chatId,
      blockExport: blockExport ?? this.blockExport,
      blockAutoDownload: blockAutoDownload ?? this.blockAutoDownload,
      blockAi: blockAi ?? this.blockAi,
      blockForwarding: blockForwarding ?? this.blockForwarding,
      mutualAgreement: mutualAgreement ?? this.mutualAgreement,
      agreedByOther: agreedByOther ?? this.agreedByOther,
      templateId: templateId ?? this.templateId,
      badgeSeen: badgeSeen ?? this.badgeSeen,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (chatId.present) {
      map['chat_id'] = Variable<String>(chatId.value);
    }
    if (blockExport.present) {
      map['block_export'] = Variable<bool>(blockExport.value);
    }
    if (blockAutoDownload.present) {
      map['block_auto_download'] = Variable<bool>(blockAutoDownload.value);
    }
    if (blockAi.present) {
      map['block_ai'] = Variable<bool>(blockAi.value);
    }
    if (blockForwarding.present) {
      map['block_forwarding'] = Variable<bool>(blockForwarding.value);
    }
    if (mutualAgreement.present) {
      map['mutual_agreement'] = Variable<bool>(mutualAgreement.value);
    }
    if (agreedByOther.present) {
      map['agreed_by_other'] = Variable<bool>(agreedByOther.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (badgeSeen.present) {
      map['badge_seen'] = Variable<bool>(badgeSeen.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChatRulesCompanion(')
          ..write('chatId: $chatId, ')
          ..write('blockExport: $blockExport, ')
          ..write('blockAutoDownload: $blockAutoDownload, ')
          ..write('blockAi: $blockAi, ')
          ..write('blockForwarding: $blockForwarding, ')
          ..write('mutualAgreement: $mutualAgreement, ')
          ..write('agreedByOther: $agreedByOther, ')
          ..write('templateId: $templateId, ')
          ..write('badgeSeen: $badgeSeen, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RuleTemplatesTable extends RuleTemplates
    with TableInfo<$RuleTemplatesTable, RuleTemplate> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RuleTemplatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _allowForwardMeta = const VerificationMeta(
    'allowForward',
  );
  @override
  late final GeneratedColumn<bool> allowForward = GeneratedColumn<bool>(
    'allow_forward',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("allow_forward" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _allowCopyMeta = const VerificationMeta(
    'allowCopy',
  );
  @override
  late final GeneratedColumn<bool> allowCopy = GeneratedColumn<bool>(
    'allow_copy',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("allow_copy" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _hideFromSearchMeta = const VerificationMeta(
    'hideFromSearch',
  );
  @override
  late final GeneratedColumn<bool> hideFromSearch = GeneratedColumn<bool>(
    'hide_from_search',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hide_from_search" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hideFromAiMeta = const VerificationMeta(
    'hideFromAi',
  );
  @override
  late final GeneratedColumn<bool> hideFromAi = GeneratedColumn<bool>(
    'hide_from_ai',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hide_from_ai" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _expireAfterSecondsMeta =
      const VerificationMeta('expireAfterSeconds');
  @override
  late final GeneratedColumn<int> expireAfterSeconds = GeneratedColumn<int>(
    'expire_after_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deleteAfterReadMeta = const VerificationMeta(
    'deleteAfterRead',
  );
  @override
  late final GeneratedColumn<bool> deleteAfterRead = GeneratedColumn<bool>(
    'delete_after_read',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("delete_after_read" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _requireUnlockMeta = const VerificationMeta(
    'requireUnlock',
  );
  @override
  late final GeneratedColumn<bool> requireUnlock = GeneratedColumn<bool>(
    'require_unlock',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("require_unlock" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _blockExportMeta = const VerificationMeta(
    'blockExport',
  );
  @override
  late final GeneratedColumn<bool> blockExport = GeneratedColumn<bool>(
    'block_export',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("block_export" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _blockAutoDownloadMeta = const VerificationMeta(
    'blockAutoDownload',
  );
  @override
  late final GeneratedColumn<bool> blockAutoDownload = GeneratedColumn<bool>(
    'block_auto_download',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("block_auto_download" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _blockAiMeta = const VerificationMeta(
    'blockAi',
  );
  @override
  late final GeneratedColumn<bool> blockAi = GeneratedColumn<bool>(
    'block_ai',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("block_ai" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _blockForwardingMeta = const VerificationMeta(
    'blockForwarding',
  );
  @override
  late final GeneratedColumn<bool> blockForwarding = GeneratedColumn<bool>(
    'block_forwarding',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("block_forwarding" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _builtinMeta = const VerificationMeta(
    'builtin',
  );
  @override
  late final GeneratedColumn<bool> builtin = GeneratedColumn<bool>(
    'builtin',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("builtin" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _spaceIdMeta = const VerificationMeta(
    'spaceId',
  );
  @override
  late final GeneratedColumn<String> spaceId = GeneratedColumn<String>(
    'space_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    allowForward,
    allowCopy,
    hideFromSearch,
    hideFromAi,
    expireAfterSeconds,
    deleteAfterRead,
    requireUnlock,
    blockExport,
    blockAutoDownload,
    blockAi,
    blockForwarding,
    builtin,
    spaceId,
    createdAtMs,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'rule_templates';
  @override
  VerificationContext validateIntegrity(
    Insertable<RuleTemplate> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('allow_forward')) {
      context.handle(
        _allowForwardMeta,
        allowForward.isAcceptableOrUnknown(
          data['allow_forward']!,
          _allowForwardMeta,
        ),
      );
    }
    if (data.containsKey('allow_copy')) {
      context.handle(
        _allowCopyMeta,
        allowCopy.isAcceptableOrUnknown(data['allow_copy']!, _allowCopyMeta),
      );
    }
    if (data.containsKey('hide_from_search')) {
      context.handle(
        _hideFromSearchMeta,
        hideFromSearch.isAcceptableOrUnknown(
          data['hide_from_search']!,
          _hideFromSearchMeta,
        ),
      );
    }
    if (data.containsKey('hide_from_ai')) {
      context.handle(
        _hideFromAiMeta,
        hideFromAi.isAcceptableOrUnknown(
          data['hide_from_ai']!,
          _hideFromAiMeta,
        ),
      );
    }
    if (data.containsKey('expire_after_seconds')) {
      context.handle(
        _expireAfterSecondsMeta,
        expireAfterSeconds.isAcceptableOrUnknown(
          data['expire_after_seconds']!,
          _expireAfterSecondsMeta,
        ),
      );
    }
    if (data.containsKey('delete_after_read')) {
      context.handle(
        _deleteAfterReadMeta,
        deleteAfterRead.isAcceptableOrUnknown(
          data['delete_after_read']!,
          _deleteAfterReadMeta,
        ),
      );
    }
    if (data.containsKey('require_unlock')) {
      context.handle(
        _requireUnlockMeta,
        requireUnlock.isAcceptableOrUnknown(
          data['require_unlock']!,
          _requireUnlockMeta,
        ),
      );
    }
    if (data.containsKey('block_export')) {
      context.handle(
        _blockExportMeta,
        blockExport.isAcceptableOrUnknown(
          data['block_export']!,
          _blockExportMeta,
        ),
      );
    }
    if (data.containsKey('block_auto_download')) {
      context.handle(
        _blockAutoDownloadMeta,
        blockAutoDownload.isAcceptableOrUnknown(
          data['block_auto_download']!,
          _blockAutoDownloadMeta,
        ),
      );
    }
    if (data.containsKey('block_ai')) {
      context.handle(
        _blockAiMeta,
        blockAi.isAcceptableOrUnknown(data['block_ai']!, _blockAiMeta),
      );
    }
    if (data.containsKey('block_forwarding')) {
      context.handle(
        _blockForwardingMeta,
        blockForwarding.isAcceptableOrUnknown(
          data['block_forwarding']!,
          _blockForwardingMeta,
        ),
      );
    }
    if (data.containsKey('builtin')) {
      context.handle(
        _builtinMeta,
        builtin.isAcceptableOrUnknown(data['builtin']!, _builtinMeta),
      );
    }
    if (data.containsKey('space_id')) {
      context.handle(
        _spaceIdMeta,
        spaceId.isAcceptableOrUnknown(data['space_id']!, _spaceIdMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RuleTemplate map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RuleTemplate(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      allowForward: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}allow_forward'],
      )!,
      allowCopy: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}allow_copy'],
      )!,
      hideFromSearch: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hide_from_search'],
      )!,
      hideFromAi: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hide_from_ai'],
      )!,
      expireAfterSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expire_after_seconds'],
      ),
      deleteAfterRead: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}delete_after_read'],
      )!,
      requireUnlock: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}require_unlock'],
      )!,
      blockExport: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}block_export'],
      )!,
      blockAutoDownload: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}block_auto_download'],
      )!,
      blockAi: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}block_ai'],
      )!,
      blockForwarding: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}block_forwarding'],
      )!,
      builtin: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}builtin'],
      )!,
      spaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}space_id'],
      ),
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  $RuleTemplatesTable createAlias(String alias) {
    return $RuleTemplatesTable(attachedDatabase, alias);
  }
}

class RuleTemplate extends DataClass implements Insertable<RuleTemplate> {
  final String id;
  final String name;
  final bool allowForward;
  final bool allowCopy;
  final bool hideFromSearch;
  final bool hideFromAi;
  final int? expireAfterSeconds;
  final bool deleteAfterRead;
  final bool requireUnlock;
  final bool blockExport;
  final bool blockAutoDownload;
  final bool blockAi;
  final bool blockForwarding;
  final bool builtin;
  final String? spaceId;
  final int createdAtMs;
  final int updatedAtMs;
  const RuleTemplate({
    required this.id,
    required this.name,
    required this.allowForward,
    required this.allowCopy,
    required this.hideFromSearch,
    required this.hideFromAi,
    this.expireAfterSeconds,
    required this.deleteAfterRead,
    required this.requireUnlock,
    required this.blockExport,
    required this.blockAutoDownload,
    required this.blockAi,
    required this.blockForwarding,
    required this.builtin,
    this.spaceId,
    required this.createdAtMs,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['allow_forward'] = Variable<bool>(allowForward);
    map['allow_copy'] = Variable<bool>(allowCopy);
    map['hide_from_search'] = Variable<bool>(hideFromSearch);
    map['hide_from_ai'] = Variable<bool>(hideFromAi);
    if (!nullToAbsent || expireAfterSeconds != null) {
      map['expire_after_seconds'] = Variable<int>(expireAfterSeconds);
    }
    map['delete_after_read'] = Variable<bool>(deleteAfterRead);
    map['require_unlock'] = Variable<bool>(requireUnlock);
    map['block_export'] = Variable<bool>(blockExport);
    map['block_auto_download'] = Variable<bool>(blockAutoDownload);
    map['block_ai'] = Variable<bool>(blockAi);
    map['block_forwarding'] = Variable<bool>(blockForwarding);
    map['builtin'] = Variable<bool>(builtin);
    if (!nullToAbsent || spaceId != null) {
      map['space_id'] = Variable<String>(spaceId);
    }
    map['created_at_ms'] = Variable<int>(createdAtMs);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  RuleTemplatesCompanion toCompanion(bool nullToAbsent) {
    return RuleTemplatesCompanion(
      id: Value(id),
      name: Value(name),
      allowForward: Value(allowForward),
      allowCopy: Value(allowCopy),
      hideFromSearch: Value(hideFromSearch),
      hideFromAi: Value(hideFromAi),
      expireAfterSeconds: expireAfterSeconds == null && nullToAbsent
          ? const Value.absent()
          : Value(expireAfterSeconds),
      deleteAfterRead: Value(deleteAfterRead),
      requireUnlock: Value(requireUnlock),
      blockExport: Value(blockExport),
      blockAutoDownload: Value(blockAutoDownload),
      blockAi: Value(blockAi),
      blockForwarding: Value(blockForwarding),
      builtin: Value(builtin),
      spaceId: spaceId == null && nullToAbsent
          ? const Value.absent()
          : Value(spaceId),
      createdAtMs: Value(createdAtMs),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory RuleTemplate.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RuleTemplate(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      allowForward: serializer.fromJson<bool>(json['allowForward']),
      allowCopy: serializer.fromJson<bool>(json['allowCopy']),
      hideFromSearch: serializer.fromJson<bool>(json['hideFromSearch']),
      hideFromAi: serializer.fromJson<bool>(json['hideFromAi']),
      expireAfterSeconds: serializer.fromJson<int?>(json['expireAfterSeconds']),
      deleteAfterRead: serializer.fromJson<bool>(json['deleteAfterRead']),
      requireUnlock: serializer.fromJson<bool>(json['requireUnlock']),
      blockExport: serializer.fromJson<bool>(json['blockExport']),
      blockAutoDownload: serializer.fromJson<bool>(json['blockAutoDownload']),
      blockAi: serializer.fromJson<bool>(json['blockAi']),
      blockForwarding: serializer.fromJson<bool>(json['blockForwarding']),
      builtin: serializer.fromJson<bool>(json['builtin']),
      spaceId: serializer.fromJson<String?>(json['spaceId']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'allowForward': serializer.toJson<bool>(allowForward),
      'allowCopy': serializer.toJson<bool>(allowCopy),
      'hideFromSearch': serializer.toJson<bool>(hideFromSearch),
      'hideFromAi': serializer.toJson<bool>(hideFromAi),
      'expireAfterSeconds': serializer.toJson<int?>(expireAfterSeconds),
      'deleteAfterRead': serializer.toJson<bool>(deleteAfterRead),
      'requireUnlock': serializer.toJson<bool>(requireUnlock),
      'blockExport': serializer.toJson<bool>(blockExport),
      'blockAutoDownload': serializer.toJson<bool>(blockAutoDownload),
      'blockAi': serializer.toJson<bool>(blockAi),
      'blockForwarding': serializer.toJson<bool>(blockForwarding),
      'builtin': serializer.toJson<bool>(builtin),
      'spaceId': serializer.toJson<String?>(spaceId),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  RuleTemplate copyWith({
    String? id,
    String? name,
    bool? allowForward,
    bool? allowCopy,
    bool? hideFromSearch,
    bool? hideFromAi,
    Value<int?> expireAfterSeconds = const Value.absent(),
    bool? deleteAfterRead,
    bool? requireUnlock,
    bool? blockExport,
    bool? blockAutoDownload,
    bool? blockAi,
    bool? blockForwarding,
    bool? builtin,
    Value<String?> spaceId = const Value.absent(),
    int? createdAtMs,
    int? updatedAtMs,
  }) => RuleTemplate(
    id: id ?? this.id,
    name: name ?? this.name,
    allowForward: allowForward ?? this.allowForward,
    allowCopy: allowCopy ?? this.allowCopy,
    hideFromSearch: hideFromSearch ?? this.hideFromSearch,
    hideFromAi: hideFromAi ?? this.hideFromAi,
    expireAfterSeconds: expireAfterSeconds.present
        ? expireAfterSeconds.value
        : this.expireAfterSeconds,
    deleteAfterRead: deleteAfterRead ?? this.deleteAfterRead,
    requireUnlock: requireUnlock ?? this.requireUnlock,
    blockExport: blockExport ?? this.blockExport,
    blockAutoDownload: blockAutoDownload ?? this.blockAutoDownload,
    blockAi: blockAi ?? this.blockAi,
    blockForwarding: blockForwarding ?? this.blockForwarding,
    builtin: builtin ?? this.builtin,
    spaceId: spaceId.present ? spaceId.value : this.spaceId,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  RuleTemplate copyWithCompanion(RuleTemplatesCompanion data) {
    return RuleTemplate(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      allowForward: data.allowForward.present
          ? data.allowForward.value
          : this.allowForward,
      allowCopy: data.allowCopy.present ? data.allowCopy.value : this.allowCopy,
      hideFromSearch: data.hideFromSearch.present
          ? data.hideFromSearch.value
          : this.hideFromSearch,
      hideFromAi: data.hideFromAi.present
          ? data.hideFromAi.value
          : this.hideFromAi,
      expireAfterSeconds: data.expireAfterSeconds.present
          ? data.expireAfterSeconds.value
          : this.expireAfterSeconds,
      deleteAfterRead: data.deleteAfterRead.present
          ? data.deleteAfterRead.value
          : this.deleteAfterRead,
      requireUnlock: data.requireUnlock.present
          ? data.requireUnlock.value
          : this.requireUnlock,
      blockExport: data.blockExport.present
          ? data.blockExport.value
          : this.blockExport,
      blockAutoDownload: data.blockAutoDownload.present
          ? data.blockAutoDownload.value
          : this.blockAutoDownload,
      blockAi: data.blockAi.present ? data.blockAi.value : this.blockAi,
      blockForwarding: data.blockForwarding.present
          ? data.blockForwarding.value
          : this.blockForwarding,
      builtin: data.builtin.present ? data.builtin.value : this.builtin,
      spaceId: data.spaceId.present ? data.spaceId.value : this.spaceId,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RuleTemplate(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('allowForward: $allowForward, ')
          ..write('allowCopy: $allowCopy, ')
          ..write('hideFromSearch: $hideFromSearch, ')
          ..write('hideFromAi: $hideFromAi, ')
          ..write('expireAfterSeconds: $expireAfterSeconds, ')
          ..write('deleteAfterRead: $deleteAfterRead, ')
          ..write('requireUnlock: $requireUnlock, ')
          ..write('blockExport: $blockExport, ')
          ..write('blockAutoDownload: $blockAutoDownload, ')
          ..write('blockAi: $blockAi, ')
          ..write('blockForwarding: $blockForwarding, ')
          ..write('builtin: $builtin, ')
          ..write('spaceId: $spaceId, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    allowForward,
    allowCopy,
    hideFromSearch,
    hideFromAi,
    expireAfterSeconds,
    deleteAfterRead,
    requireUnlock,
    blockExport,
    blockAutoDownload,
    blockAi,
    blockForwarding,
    builtin,
    spaceId,
    createdAtMs,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RuleTemplate &&
          other.id == this.id &&
          other.name == this.name &&
          other.allowForward == this.allowForward &&
          other.allowCopy == this.allowCopy &&
          other.hideFromSearch == this.hideFromSearch &&
          other.hideFromAi == this.hideFromAi &&
          other.expireAfterSeconds == this.expireAfterSeconds &&
          other.deleteAfterRead == this.deleteAfterRead &&
          other.requireUnlock == this.requireUnlock &&
          other.blockExport == this.blockExport &&
          other.blockAutoDownload == this.blockAutoDownload &&
          other.blockAi == this.blockAi &&
          other.blockForwarding == this.blockForwarding &&
          other.builtin == this.builtin &&
          other.spaceId == this.spaceId &&
          other.createdAtMs == this.createdAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class RuleTemplatesCompanion extends UpdateCompanion<RuleTemplate> {
  final Value<String> id;
  final Value<String> name;
  final Value<bool> allowForward;
  final Value<bool> allowCopy;
  final Value<bool> hideFromSearch;
  final Value<bool> hideFromAi;
  final Value<int?> expireAfterSeconds;
  final Value<bool> deleteAfterRead;
  final Value<bool> requireUnlock;
  final Value<bool> blockExport;
  final Value<bool> blockAutoDownload;
  final Value<bool> blockAi;
  final Value<bool> blockForwarding;
  final Value<bool> builtin;
  final Value<String?> spaceId;
  final Value<int> createdAtMs;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const RuleTemplatesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.allowForward = const Value.absent(),
    this.allowCopy = const Value.absent(),
    this.hideFromSearch = const Value.absent(),
    this.hideFromAi = const Value.absent(),
    this.expireAfterSeconds = const Value.absent(),
    this.deleteAfterRead = const Value.absent(),
    this.requireUnlock = const Value.absent(),
    this.blockExport = const Value.absent(),
    this.blockAutoDownload = const Value.absent(),
    this.blockAi = const Value.absent(),
    this.blockForwarding = const Value.absent(),
    this.builtin = const Value.absent(),
    this.spaceId = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RuleTemplatesCompanion.insert({
    required String id,
    required String name,
    this.allowForward = const Value.absent(),
    this.allowCopy = const Value.absent(),
    this.hideFromSearch = const Value.absent(),
    this.hideFromAi = const Value.absent(),
    this.expireAfterSeconds = const Value.absent(),
    this.deleteAfterRead = const Value.absent(),
    this.requireUnlock = const Value.absent(),
    this.blockExport = const Value.absent(),
    this.blockAutoDownload = const Value.absent(),
    this.blockAi = const Value.absent(),
    this.blockForwarding = const Value.absent(),
    this.builtin = const Value.absent(),
    this.spaceId = const Value.absent(),
    required int createdAtMs,
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAtMs = Value(createdAtMs),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<RuleTemplate> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<bool>? allowForward,
    Expression<bool>? allowCopy,
    Expression<bool>? hideFromSearch,
    Expression<bool>? hideFromAi,
    Expression<int>? expireAfterSeconds,
    Expression<bool>? deleteAfterRead,
    Expression<bool>? requireUnlock,
    Expression<bool>? blockExport,
    Expression<bool>? blockAutoDownload,
    Expression<bool>? blockAi,
    Expression<bool>? blockForwarding,
    Expression<bool>? builtin,
    Expression<String>? spaceId,
    Expression<int>? createdAtMs,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (allowForward != null) 'allow_forward': allowForward,
      if (allowCopy != null) 'allow_copy': allowCopy,
      if (hideFromSearch != null) 'hide_from_search': hideFromSearch,
      if (hideFromAi != null) 'hide_from_ai': hideFromAi,
      if (expireAfterSeconds != null)
        'expire_after_seconds': expireAfterSeconds,
      if (deleteAfterRead != null) 'delete_after_read': deleteAfterRead,
      if (requireUnlock != null) 'require_unlock': requireUnlock,
      if (blockExport != null) 'block_export': blockExport,
      if (blockAutoDownload != null) 'block_auto_download': blockAutoDownload,
      if (blockAi != null) 'block_ai': blockAi,
      if (blockForwarding != null) 'block_forwarding': blockForwarding,
      if (builtin != null) 'builtin': builtin,
      if (spaceId != null) 'space_id': spaceId,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RuleTemplatesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<bool>? allowForward,
    Value<bool>? allowCopy,
    Value<bool>? hideFromSearch,
    Value<bool>? hideFromAi,
    Value<int?>? expireAfterSeconds,
    Value<bool>? deleteAfterRead,
    Value<bool>? requireUnlock,
    Value<bool>? blockExport,
    Value<bool>? blockAutoDownload,
    Value<bool>? blockAi,
    Value<bool>? blockForwarding,
    Value<bool>? builtin,
    Value<String?>? spaceId,
    Value<int>? createdAtMs,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return RuleTemplatesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      allowForward: allowForward ?? this.allowForward,
      allowCopy: allowCopy ?? this.allowCopy,
      hideFromSearch: hideFromSearch ?? this.hideFromSearch,
      hideFromAi: hideFromAi ?? this.hideFromAi,
      expireAfterSeconds: expireAfterSeconds ?? this.expireAfterSeconds,
      deleteAfterRead: deleteAfterRead ?? this.deleteAfterRead,
      requireUnlock: requireUnlock ?? this.requireUnlock,
      blockExport: blockExport ?? this.blockExport,
      blockAutoDownload: blockAutoDownload ?? this.blockAutoDownload,
      blockAi: blockAi ?? this.blockAi,
      blockForwarding: blockForwarding ?? this.blockForwarding,
      builtin: builtin ?? this.builtin,
      spaceId: spaceId ?? this.spaceId,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (allowForward.present) {
      map['allow_forward'] = Variable<bool>(allowForward.value);
    }
    if (allowCopy.present) {
      map['allow_copy'] = Variable<bool>(allowCopy.value);
    }
    if (hideFromSearch.present) {
      map['hide_from_search'] = Variable<bool>(hideFromSearch.value);
    }
    if (hideFromAi.present) {
      map['hide_from_ai'] = Variable<bool>(hideFromAi.value);
    }
    if (expireAfterSeconds.present) {
      map['expire_after_seconds'] = Variable<int>(expireAfterSeconds.value);
    }
    if (deleteAfterRead.present) {
      map['delete_after_read'] = Variable<bool>(deleteAfterRead.value);
    }
    if (requireUnlock.present) {
      map['require_unlock'] = Variable<bool>(requireUnlock.value);
    }
    if (blockExport.present) {
      map['block_export'] = Variable<bool>(blockExport.value);
    }
    if (blockAutoDownload.present) {
      map['block_auto_download'] = Variable<bool>(blockAutoDownload.value);
    }
    if (blockAi.present) {
      map['block_ai'] = Variable<bool>(blockAi.value);
    }
    if (blockForwarding.present) {
      map['block_forwarding'] = Variable<bool>(blockForwarding.value);
    }
    if (builtin.present) {
      map['builtin'] = Variable<bool>(builtin.value);
    }
    if (spaceId.present) {
      map['space_id'] = Variable<String>(spaceId.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RuleTemplatesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('allowForward: $allowForward, ')
          ..write('allowCopy: $allowCopy, ')
          ..write('hideFromSearch: $hideFromSearch, ')
          ..write('hideFromAi: $hideFromAi, ')
          ..write('expireAfterSeconds: $expireAfterSeconds, ')
          ..write('deleteAfterRead: $deleteAfterRead, ')
          ..write('requireUnlock: $requireUnlock, ')
          ..write('blockExport: $blockExport, ')
          ..write('blockAutoDownload: $blockAutoDownload, ')
          ..write('blockAi: $blockAi, ')
          ..write('blockForwarding: $blockForwarding, ')
          ..write('builtin: $builtin, ')
          ..write('spaceId: $spaceId, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransliterationIndexTable extends TransliterationIndex
    with TableInfo<$TransliterationIndexTable, TransliterationIndexData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransliterationIndexTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _termMeta = const VerificationMeta('term');
  @override
  late final GeneratedColumn<String> term = GeneratedColumn<String>(
    'term',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _normalizedMeta = const VerificationMeta(
    'normalized',
  );
  @override
  late final GeneratedColumn<String> normalized = GeneratedColumn<String>(
    'normalized',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _langMeta = const VerificationMeta('lang');
  @override
  late final GeneratedColumn<String> lang = GeneratedColumn<String>(
    'lang',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupKeyMeta = const VerificationMeta(
    'groupKey',
  );
  @override
  late final GeneratedColumn<String> groupKey = GeneratedColumn<String>(
    'group_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    term,
    normalized,
    source,
    lang,
    groupKey,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transliteration_index';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransliterationIndexData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('term')) {
      context.handle(
        _termMeta,
        term.isAcceptableOrUnknown(data['term']!, _termMeta),
      );
    } else if (isInserting) {
      context.missing(_termMeta);
    }
    if (data.containsKey('normalized')) {
      context.handle(
        _normalizedMeta,
        normalized.isAcceptableOrUnknown(data['normalized']!, _normalizedMeta),
      );
    } else if (isInserting) {
      context.missing(_normalizedMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('lang')) {
      context.handle(
        _langMeta,
        lang.isAcceptableOrUnknown(data['lang']!, _langMeta),
      );
    } else if (isInserting) {
      context.missing(_langMeta);
    }
    if (data.containsKey('group_key')) {
      context.handle(
        _groupKeyMeta,
        groupKey.isAcceptableOrUnknown(data['group_key']!, _groupKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_groupKeyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {term, groupKey};
  @override
  TransliterationIndexData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransliterationIndexData(
      term: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}term'],
      )!,
      normalized: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}normalized'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      lang: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lang'],
      )!,
      groupKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_key'],
      )!,
    );
  }

  @override
  $TransliterationIndexTable createAlias(String alias) {
    return $TransliterationIndexTable(attachedDatabase, alias);
  }
}

class TransliterationIndexData extends DataClass
    implements Insertable<TransliterationIndexData> {
  final String term;
  final String normalized;
  final String source;
  final String lang;
  final String groupKey;
  const TransliterationIndexData({
    required this.term,
    required this.normalized,
    required this.source,
    required this.lang,
    required this.groupKey,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['term'] = Variable<String>(term);
    map['normalized'] = Variable<String>(normalized);
    map['source'] = Variable<String>(source);
    map['lang'] = Variable<String>(lang);
    map['group_key'] = Variable<String>(groupKey);
    return map;
  }

  TransliterationIndexCompanion toCompanion(bool nullToAbsent) {
    return TransliterationIndexCompanion(
      term: Value(term),
      normalized: Value(normalized),
      source: Value(source),
      lang: Value(lang),
      groupKey: Value(groupKey),
    );
  }

  factory TransliterationIndexData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransliterationIndexData(
      term: serializer.fromJson<String>(json['term']),
      normalized: serializer.fromJson<String>(json['normalized']),
      source: serializer.fromJson<String>(json['source']),
      lang: serializer.fromJson<String>(json['lang']),
      groupKey: serializer.fromJson<String>(json['groupKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'term': serializer.toJson<String>(term),
      'normalized': serializer.toJson<String>(normalized),
      'source': serializer.toJson<String>(source),
      'lang': serializer.toJson<String>(lang),
      'groupKey': serializer.toJson<String>(groupKey),
    };
  }

  TransliterationIndexData copyWith({
    String? term,
    String? normalized,
    String? source,
    String? lang,
    String? groupKey,
  }) => TransliterationIndexData(
    term: term ?? this.term,
    normalized: normalized ?? this.normalized,
    source: source ?? this.source,
    lang: lang ?? this.lang,
    groupKey: groupKey ?? this.groupKey,
  );
  TransliterationIndexData copyWithCompanion(
    TransliterationIndexCompanion data,
  ) {
    return TransliterationIndexData(
      term: data.term.present ? data.term.value : this.term,
      normalized: data.normalized.present
          ? data.normalized.value
          : this.normalized,
      source: data.source.present ? data.source.value : this.source,
      lang: data.lang.present ? data.lang.value : this.lang,
      groupKey: data.groupKey.present ? data.groupKey.value : this.groupKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransliterationIndexData(')
          ..write('term: $term, ')
          ..write('normalized: $normalized, ')
          ..write('source: $source, ')
          ..write('lang: $lang, ')
          ..write('groupKey: $groupKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(term, normalized, source, lang, groupKey);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransliterationIndexData &&
          other.term == this.term &&
          other.normalized == this.normalized &&
          other.source == this.source &&
          other.lang == this.lang &&
          other.groupKey == this.groupKey);
}

class TransliterationIndexCompanion
    extends UpdateCompanion<TransliterationIndexData> {
  final Value<String> term;
  final Value<String> normalized;
  final Value<String> source;
  final Value<String> lang;
  final Value<String> groupKey;
  final Value<int> rowid;
  const TransliterationIndexCompanion({
    this.term = const Value.absent(),
    this.normalized = const Value.absent(),
    this.source = const Value.absent(),
    this.lang = const Value.absent(),
    this.groupKey = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransliterationIndexCompanion.insert({
    required String term,
    required String normalized,
    required String source,
    required String lang,
    required String groupKey,
    this.rowid = const Value.absent(),
  }) : term = Value(term),
       normalized = Value(normalized),
       source = Value(source),
       lang = Value(lang),
       groupKey = Value(groupKey);
  static Insertable<TransliterationIndexData> custom({
    Expression<String>? term,
    Expression<String>? normalized,
    Expression<String>? source,
    Expression<String>? lang,
    Expression<String>? groupKey,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (term != null) 'term': term,
      if (normalized != null) 'normalized': normalized,
      if (source != null) 'source': source,
      if (lang != null) 'lang': lang,
      if (groupKey != null) 'group_key': groupKey,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransliterationIndexCompanion copyWith({
    Value<String>? term,
    Value<String>? normalized,
    Value<String>? source,
    Value<String>? lang,
    Value<String>? groupKey,
    Value<int>? rowid,
  }) {
    return TransliterationIndexCompanion(
      term: term ?? this.term,
      normalized: normalized ?? this.normalized,
      source: source ?? this.source,
      lang: lang ?? this.lang,
      groupKey: groupKey ?? this.groupKey,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (term.present) {
      map['term'] = Variable<String>(term.value);
    }
    if (normalized.present) {
      map['normalized'] = Variable<String>(normalized.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (lang.present) {
      map['lang'] = Variable<String>(lang.value);
    }
    if (groupKey.present) {
      map['group_key'] = Variable<String>(groupKey.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransliterationIndexCompanion(')
          ..write('term: $term, ')
          ..write('normalized: $normalized, ')
          ..write('source: $source, ')
          ..write('lang: $lang, ')
          ..write('groupKey: $groupKey, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SavedSearchesTable extends SavedSearches
    with TableInfo<$SavedSearchesTable, SavedSearche> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedSearchesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _queryMeta = const VerificationMeta('query');
  @override
  late final GeneratedColumn<String> query = GeneratedColumn<String>(
    'query',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filtersJsonMeta = const VerificationMeta(
    'filtersJson',
  );
  @override
  late final GeneratedColumn<String> filtersJson = GeneratedColumn<String>(
    'filters_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pinnedToTodayMeta = const VerificationMeta(
    'pinnedToToday',
  );
  @override
  late final GeneratedColumn<bool> pinnedToToday = GeneratedColumn<bool>(
    'pinned_to_today',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pinned_to_today" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    query,
    filtersJson,
    pinnedToToday,
    createdAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_searches';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedSearche> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('query')) {
      context.handle(
        _queryMeta,
        query.isAcceptableOrUnknown(data['query']!, _queryMeta),
      );
    } else if (isInserting) {
      context.missing(_queryMeta);
    }
    if (data.containsKey('filters_json')) {
      context.handle(
        _filtersJsonMeta,
        filtersJson.isAcceptableOrUnknown(
          data['filters_json']!,
          _filtersJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_filtersJsonMeta);
    }
    if (data.containsKey('pinned_to_today')) {
      context.handle(
        _pinnedToTodayMeta,
        pinnedToToday.isAcceptableOrUnknown(
          data['pinned_to_today']!,
          _pinnedToTodayMeta,
        ),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavedSearche map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedSearche(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      query: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}query'],
      )!,
      filtersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}filters_json'],
      )!,
      pinnedToToday: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pinned_to_today'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
    );
  }

  @override
  $SavedSearchesTable createAlias(String alias) {
    return $SavedSearchesTable(attachedDatabase, alias);
  }
}

class SavedSearche extends DataClass implements Insertable<SavedSearche> {
  final String id;
  final String name;
  final String query;
  final String filtersJson;
  final bool pinnedToToday;
  final int createdAtMs;
  const SavedSearche({
    required this.id,
    required this.name,
    required this.query,
    required this.filtersJson,
    required this.pinnedToToday,
    required this.createdAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['query'] = Variable<String>(query);
    map['filters_json'] = Variable<String>(filtersJson);
    map['pinned_to_today'] = Variable<bool>(pinnedToToday);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  SavedSearchesCompanion toCompanion(bool nullToAbsent) {
    return SavedSearchesCompanion(
      id: Value(id),
      name: Value(name),
      query: Value(query),
      filtersJson: Value(filtersJson),
      pinnedToToday: Value(pinnedToToday),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory SavedSearche.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedSearche(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      query: serializer.fromJson<String>(json['query']),
      filtersJson: serializer.fromJson<String>(json['filtersJson']),
      pinnedToToday: serializer.fromJson<bool>(json['pinnedToToday']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'query': serializer.toJson<String>(query),
      'filtersJson': serializer.toJson<String>(filtersJson),
      'pinnedToToday': serializer.toJson<bool>(pinnedToToday),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
    };
  }

  SavedSearche copyWith({
    String? id,
    String? name,
    String? query,
    String? filtersJson,
    bool? pinnedToToday,
    int? createdAtMs,
  }) => SavedSearche(
    id: id ?? this.id,
    name: name ?? this.name,
    query: query ?? this.query,
    filtersJson: filtersJson ?? this.filtersJson,
    pinnedToToday: pinnedToToday ?? this.pinnedToToday,
    createdAtMs: createdAtMs ?? this.createdAtMs,
  );
  SavedSearche copyWithCompanion(SavedSearchesCompanion data) {
    return SavedSearche(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      query: data.query.present ? data.query.value : this.query,
      filtersJson: data.filtersJson.present
          ? data.filtersJson.value
          : this.filtersJson,
      pinnedToToday: data.pinnedToToday.present
          ? data.pinnedToToday.value
          : this.pinnedToToday,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedSearche(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('query: $query, ')
          ..write('filtersJson: $filtersJson, ')
          ..write('pinnedToToday: $pinnedToToday, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, query, filtersJson, pinnedToToday, createdAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedSearche &&
          other.id == this.id &&
          other.name == this.name &&
          other.query == this.query &&
          other.filtersJson == this.filtersJson &&
          other.pinnedToToday == this.pinnedToToday &&
          other.createdAtMs == this.createdAtMs);
}

class SavedSearchesCompanion extends UpdateCompanion<SavedSearche> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> query;
  final Value<String> filtersJson;
  final Value<bool> pinnedToToday;
  final Value<int> createdAtMs;
  final Value<int> rowid;
  const SavedSearchesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.query = const Value.absent(),
    this.filtersJson = const Value.absent(),
    this.pinnedToToday = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavedSearchesCompanion.insert({
    required String id,
    required String name,
    required String query,
    required String filtersJson,
    this.pinnedToToday = const Value.absent(),
    required int createdAtMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       query = Value(query),
       filtersJson = Value(filtersJson),
       createdAtMs = Value(createdAtMs);
  static Insertable<SavedSearche> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? query,
    Expression<String>? filtersJson,
    Expression<bool>? pinnedToToday,
    Expression<int>? createdAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (query != null) 'query': query,
      if (filtersJson != null) 'filters_json': filtersJson,
      if (pinnedToToday != null) 'pinned_to_today': pinnedToToday,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavedSearchesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? query,
    Value<String>? filtersJson,
    Value<bool>? pinnedToToday,
    Value<int>? createdAtMs,
    Value<int>? rowid,
  }) {
    return SavedSearchesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      query: query ?? this.query,
      filtersJson: filtersJson ?? this.filtersJson,
      pinnedToToday: pinnedToToday ?? this.pinnedToToday,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (query.present) {
      map['query'] = Variable<String>(query.value);
    }
    if (filtersJson.present) {
      map['filters_json'] = Variable<String>(filtersJson.value);
    }
    if (pinnedToToday.present) {
      map['pinned_to_today'] = Variable<bool>(pinnedToToday.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedSearchesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('query: $query, ')
          ..write('filtersJson: $filtersJson, ')
          ..write('pinnedToToday: $pinnedToToday, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$SgDatabase extends GeneratedDatabase {
  _$SgDatabase(QueryExecutor e) : super(e);
  $SgDatabaseManager get managers => $SgDatabaseManager(this);
  late final $ChatsTable chats = $ChatsTable(this);
  late final $MessagesTable messages = $MessagesTable(this);
  late final $OutboxEntriesTable outboxEntries = $OutboxEntriesTable(this);
  late final $SecurityAlertsTable securityAlerts = $SecurityAlertsTable(this);
  late final $DatabaseCheckStatesTable databaseCheckStates =
      $DatabaseCheckStatesTable(this);
  late final $ComposerJournalsTable composerJournals = $ComposerJournalsTable(
    this,
  );
  late final $LocalAccountsTable localAccounts = $LocalAccountsTable(this);
  late final $AgeProfilesTable ageProfiles = $AgeProfilesTable(this);
  late final $ProfilesTable profiles = $ProfilesTable(this);
  late final $StatusesTable statuses = $StatusesTable(this);
  late final $RecoveryKeysTable recoveryKeys = $RecoveryKeysTable(this);
  late final $ContactsTable contacts = $ContactsTable(this);
  late final $MessageSessionsTable messageSessions = $MessageSessionsTable(
    this,
  );
  late final $ChatFoldersTable chatFolders = $ChatFoldersTable(this);
  late final $SpacePrefsTable spacePrefs = $SpacePrefsTable(this);
  late final $LinkPreviewsTable linkPreviews = $LinkPreviewsTable(this);
  late final $RecentSearchesTable recentSearches = $RecentSearchesTable(this);
  late final $SettingOverridesTable settingOverrides = $SettingOverridesTable(
    this,
  );
  late final $ScheduledMessagesTable scheduledMessages =
      $ScheduledMessagesTable(this);
  late final $MessageRemindersTable messageReminders = $MessageRemindersTable(
    this,
  );
  late final $MessageReceiptsTable messageReceipts = $MessageReceiptsTable(
    this,
  );
  late final $ChatLabelsTable chatLabels = $ChatLabelsTable(this);
  late final $ChatLabelLinksTable chatLabelLinks = $ChatLabelLinksTable(this);
  late final $MessageStarsTable messageStars = $MessageStarsTable(this);
  late final $PinnedMessagesTable pinnedMessages = $PinnedMessagesTable(this);
  late final $PersonasTable personas = $PersonasTable(this);
  late final $ChatPersonasTable chatPersonas = $ChatPersonasTable(this);
  late final $BurnerUsernamesTable burnerUsernames = $BurnerUsernamesTable(
    this,
  );
  late final $SavedItemsTable savedItems = $SavedItemsTable(this);
  late final $SavedItemTagsTable savedItemTags = $SavedItemTagsTable(this);
  late final $MediaAttachmentsTable mediaAttachments = $MediaAttachmentsTable(
    this,
  );
  late final $MessageRulesTable messageRules = $MessageRulesTable(this);
  late final $ChatRulesTable chatRules = $ChatRulesTable(this);
  late final $RuleTemplatesTable ruleTemplates = $RuleTemplatesTable(this);
  late final $TransliterationIndexTable transliterationIndex =
      $TransliterationIndexTable(this);
  late final $SavedSearchesTable savedSearches = $SavedSearchesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    chats,
    messages,
    outboxEntries,
    securityAlerts,
    databaseCheckStates,
    composerJournals,
    localAccounts,
    ageProfiles,
    profiles,
    statuses,
    recoveryKeys,
    contacts,
    messageSessions,
    chatFolders,
    spacePrefs,
    linkPreviews,
    recentSearches,
    settingOverrides,
    scheduledMessages,
    messageReminders,
    messageReceipts,
    chatLabels,
    chatLabelLinks,
    messageStars,
    pinnedMessages,
    personas,
    chatPersonas,
    burnerUsernames,
    savedItems,
    savedItemTags,
    mediaAttachments,
    messageRules,
    chatRules,
    ruleTemplates,
    transliterationIndex,
    savedSearches,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'chats',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('messages', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'messages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('outbox_entries', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'chat_labels',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('chat_label_links', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'chats',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('chat_label_links', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'messages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('message_stars', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'messages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('pinned_messages', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'chats',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('chat_personas', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'personas',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('chat_personas', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'saved_items',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('saved_item_tags', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$ChatsTableCreateCompanionBuilder = ChatsCompanion Function({
  required String id,
  Value<String?> title,
  required int createdAt,
  required int updatedAt,
  Value<int?> pinnedAt,
  Value<int> pinOrder,
  Value<int> muteUntilMs,
  Value<bool> muteUntilRead,
  Value<bool> archived,
  Value<bool> markedUnread,
  Value<int> unreadCount,
  Value<String?> labelColor,
  Value<String?> folderId,
  Value<String> spaceId,
  Value<String?> burnerUsername,
  Value<String> lastPreview,
  Value<int> lastMessageAtMs,
  Value<int> stateUpdatedAtMs,
  Value<bool?> showDelivered,
  Value<bool?> showRead,
  Value<bool> silentSend,
  Value<bool> forwardBlocked,
  Value<bool> shareLocalTime,
  Value<int?> theirUtcOffsetMin,
  Value<int?> theirQuietStartMin,
  Value<int?> theirQuietEndMin,
  Value<int> rowid,
});
typedef $$ChatsTableUpdateCompanionBuilder = ChatsCompanion Function({
  Value<String> id,
  Value<String?> title,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int?> pinnedAt,
  Value<int> pinOrder,
  Value<int> muteUntilMs,
  Value<bool> muteUntilRead,
  Value<bool> archived,
  Value<bool> markedUnread,
  Value<int> unreadCount,
  Value<String?> labelColor,
  Value<String?> folderId,
  Value<String> spaceId,
  Value<String?> burnerUsername,
  Value<String> lastPreview,
  Value<int> lastMessageAtMs,
  Value<int> stateUpdatedAtMs,
  Value<bool?> showDelivered,
  Value<bool?> showRead,
  Value<bool> silentSend,
  Value<bool> forwardBlocked,
  Value<bool> shareLocalTime,
  Value<int?> theirUtcOffsetMin,
  Value<int?> theirQuietStartMin,
  Value<int?> theirQuietEndMin,
  Value<int> rowid,
});

final class $$ChatsTableReferences
    extends BaseReferences<_$SgDatabase, $ChatsTable, Chat> {
  $$ChatsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$MessagesTable, List<Message>> _messagesRefsTable(
    _$SgDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.messages,
    aliasName: 'chats__id__messages__chat_id',
  );

  $$MessagesTableProcessedTableManager get messagesRefs {
    final manager = $$MessagesTableTableManager(
      $_db,
      $_db.messages,
    ).filter((f) => f.chatId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_messagesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ChatLabelLinksTable, List<ChatLabelLink>>
  _chatLabelLinksRefsTable(_$SgDatabase db) => MultiTypedResultKey.fromTable(
    db.chatLabelLinks,
    aliasName: 'chats__id__chat_label_links__chat_id',
  );

  $$ChatLabelLinksTableProcessedTableManager get chatLabelLinksRefs {
    final manager = $$ChatLabelLinksTableTableManager(
      $_db,
      $_db.chatLabelLinks,
    ).filter((f) => f.chatId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_chatLabelLinksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ChatPersonasTable, List<ChatPersona>>
  _chatPersonasRefsTable(_$SgDatabase db) => MultiTypedResultKey.fromTable(
    db.chatPersonas,
    aliasName: 'chats__id__chat_personas__chat_id',
  );

  $$ChatPersonasTableProcessedTableManager get chatPersonasRefs {
    final manager = $$ChatPersonasTableTableManager(
      $_db,
      $_db.chatPersonas,
    ).filter((f) => f.chatId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_chatPersonasRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ChatsTableFilterComposer extends Composer<_$SgDatabase, $ChatsTable> {
  $$ChatsTableFilterComposer({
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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pinnedAt => $composableBuilder(
    column: $table.pinnedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pinOrder => $composableBuilder(
    column: $table.pinOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get muteUntilMs => $composableBuilder(
    column: $table.muteUntilMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get muteUntilRead => $composableBuilder(
    column: $table.muteUntilRead,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get markedUnread => $composableBuilder(
    column: $table.markedUnread,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unreadCount => $composableBuilder(
    column: $table.unreadCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get labelColor => $composableBuilder(
    column: $table.labelColor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get folderId => $composableBuilder(
    column: $table.folderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get spaceId => $composableBuilder(
    column: $table.spaceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get burnerUsername => $composableBuilder(
    column: $table.burnerUsername,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastPreview => $composableBuilder(
    column: $table.lastPreview,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastMessageAtMs => $composableBuilder(
    column: $table.lastMessageAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get stateUpdatedAtMs => $composableBuilder(
    column: $table.stateUpdatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get showDelivered => $composableBuilder(
    column: $table.showDelivered,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get showRead => $composableBuilder(
    column: $table.showRead,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get silentSend => $composableBuilder(
    column: $table.silentSend,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get forwardBlocked => $composableBuilder(
    column: $table.forwardBlocked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get shareLocalTime => $composableBuilder(
    column: $table.shareLocalTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get theirUtcOffsetMin => $composableBuilder(
    column: $table.theirUtcOffsetMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get theirQuietStartMin => $composableBuilder(
    column: $table.theirQuietStartMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get theirQuietEndMin => $composableBuilder(
    column: $table.theirQuietEndMin,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> messagesRefs(
    Expression<bool> Function($$MessagesTableFilterComposer f) f,
  ) {
    final $$MessagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.messages,
      getReferencedColumn: (t) => t.chatId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessagesTableFilterComposer(
            $db: $db,
            $table: $db.messages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> chatLabelLinksRefs(
    Expression<bool> Function($$ChatLabelLinksTableFilterComposer f) f,
  ) {
    final $$ChatLabelLinksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chatLabelLinks,
      getReferencedColumn: (t) => t.chatId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatLabelLinksTableFilterComposer(
            $db: $db,
            $table: $db.chatLabelLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> chatPersonasRefs(
    Expression<bool> Function($$ChatPersonasTableFilterComposer f) f,
  ) {
    final $$ChatPersonasTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chatPersonas,
      getReferencedColumn: (t) => t.chatId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatPersonasTableFilterComposer(
            $db: $db,
            $table: $db.chatPersonas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ChatsTableOrderingComposer extends Composer<_$SgDatabase, $ChatsTable> {
  $$ChatsTableOrderingComposer({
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pinnedAt => $composableBuilder(
    column: $table.pinnedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pinOrder => $composableBuilder(
    column: $table.pinOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get muteUntilMs => $composableBuilder(
    column: $table.muteUntilMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get muteUntilRead => $composableBuilder(
    column: $table.muteUntilRead,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get markedUnread => $composableBuilder(
    column: $table.markedUnread,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unreadCount => $composableBuilder(
    column: $table.unreadCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get labelColor => $composableBuilder(
    column: $table.labelColor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get folderId => $composableBuilder(
    column: $table.folderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get spaceId => $composableBuilder(
    column: $table.spaceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get burnerUsername => $composableBuilder(
    column: $table.burnerUsername,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastPreview => $composableBuilder(
    column: $table.lastPreview,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastMessageAtMs => $composableBuilder(
    column: $table.lastMessageAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get stateUpdatedAtMs => $composableBuilder(
    column: $table.stateUpdatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get showDelivered => $composableBuilder(
    column: $table.showDelivered,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get showRead => $composableBuilder(
    column: $table.showRead,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get silentSend => $composableBuilder(
    column: $table.silentSend,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get forwardBlocked => $composableBuilder(
    column: $table.forwardBlocked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get shareLocalTime => $composableBuilder(
    column: $table.shareLocalTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get theirUtcOffsetMin => $composableBuilder(
    column: $table.theirUtcOffsetMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get theirQuietStartMin => $composableBuilder(
    column: $table.theirQuietStartMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get theirQuietEndMin => $composableBuilder(
    column: $table.theirQuietEndMin,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ChatsTableAnnotationComposer
    extends Composer<_$SgDatabase, $ChatsTable> {
  $$ChatsTableAnnotationComposer({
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

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get pinnedAt =>
      $composableBuilder(column: $table.pinnedAt, builder: (column) => column);

  GeneratedColumn<int> get pinOrder =>
      $composableBuilder(column: $table.pinOrder, builder: (column) => column);

  GeneratedColumn<int> get muteUntilMs => $composableBuilder(
    column: $table.muteUntilMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get muteUntilRead => $composableBuilder(
    column: $table.muteUntilRead,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<bool> get markedUnread => $composableBuilder(
    column: $table.markedUnread,
    builder: (column) => column,
  );

  GeneratedColumn<int> get unreadCount => $composableBuilder(
    column: $table.unreadCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get labelColor => $composableBuilder(
    column: $table.labelColor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get folderId =>
      $composableBuilder(column: $table.folderId, builder: (column) => column);

  GeneratedColumn<String> get spaceId =>
      $composableBuilder(column: $table.spaceId, builder: (column) => column);

  GeneratedColumn<String> get burnerUsername => $composableBuilder(
    column: $table.burnerUsername,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastPreview => $composableBuilder(
    column: $table.lastPreview,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastMessageAtMs => $composableBuilder(
    column: $table.lastMessageAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get stateUpdatedAtMs => $composableBuilder(
    column: $table.stateUpdatedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get showDelivered => $composableBuilder(
    column: $table.showDelivered,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get showRead =>
      $composableBuilder(column: $table.showRead, builder: (column) => column);

  GeneratedColumn<bool> get silentSend => $composableBuilder(
    column: $table.silentSend,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get forwardBlocked => $composableBuilder(
    column: $table.forwardBlocked,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get shareLocalTime => $composableBuilder(
    column: $table.shareLocalTime,
    builder: (column) => column,
  );

  GeneratedColumn<int> get theirUtcOffsetMin => $composableBuilder(
    column: $table.theirUtcOffsetMin,
    builder: (column) => column,
  );

  GeneratedColumn<int> get theirQuietStartMin => $composableBuilder(
    column: $table.theirQuietStartMin,
    builder: (column) => column,
  );

  GeneratedColumn<int> get theirQuietEndMin => $composableBuilder(
    column: $table.theirQuietEndMin,
    builder: (column) => column,
  );

  Expression<T> messagesRefs<T extends Object>(
    Expression<T> Function($$MessagesTableAnnotationComposer a) f,
  ) {
    final $$MessagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.messages,
      getReferencedColumn: (t) => t.chatId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessagesTableAnnotationComposer(
            $db: $db,
            $table: $db.messages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> chatLabelLinksRefs<T extends Object>(
    Expression<T> Function($$ChatLabelLinksTableAnnotationComposer a) f,
  ) {
    final $$ChatLabelLinksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chatLabelLinks,
      getReferencedColumn: (t) => t.chatId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatLabelLinksTableAnnotationComposer(
            $db: $db,
            $table: $db.chatLabelLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> chatPersonasRefs<T extends Object>(
    Expression<T> Function($$ChatPersonasTableAnnotationComposer a) f,
  ) {
    final $$ChatPersonasTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chatPersonas,
      getReferencedColumn: (t) => t.chatId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatPersonasTableAnnotationComposer(
            $db: $db,
            $table: $db.chatPersonas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ChatsTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $ChatsTable,
          Chat,
          $$ChatsTableFilterComposer,
          $$ChatsTableOrderingComposer,
          $$ChatsTableAnnotationComposer,
          $$ChatsTableCreateCompanionBuilder,
          $$ChatsTableUpdateCompanionBuilder,
          (Chat, $$ChatsTableReferences),
          Chat,
          PrefetchHooks Function({
            bool messagesRefs,
            bool chatLabelLinksRefs,
            bool chatPersonasRefs,
          })
        > {
  $$ChatsTableTableManager(_$SgDatabase db, $ChatsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChatsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChatsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChatsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> pinnedAt = const Value.absent(),
                Value<int> pinOrder = const Value.absent(),
                Value<int> muteUntilMs = const Value.absent(),
                Value<bool> muteUntilRead = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<bool> markedUnread = const Value.absent(),
                Value<int> unreadCount = const Value.absent(),
                Value<String?> labelColor = const Value.absent(),
                Value<String?> folderId = const Value.absent(),
                Value<String> spaceId = const Value.absent(),
                Value<String?> burnerUsername = const Value.absent(),
                Value<String> lastPreview = const Value.absent(),
                Value<int> lastMessageAtMs = const Value.absent(),
                Value<int> stateUpdatedAtMs = const Value.absent(),
                Value<bool?> showDelivered = const Value.absent(),
                Value<bool?> showRead = const Value.absent(),
                Value<bool> silentSend = const Value.absent(),
                Value<bool> forwardBlocked = const Value.absent(),
                Value<bool> shareLocalTime = const Value.absent(),
                Value<int?> theirUtcOffsetMin = const Value.absent(),
                Value<int?> theirQuietStartMin = const Value.absent(),
                Value<int?> theirQuietEndMin = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChatsCompanion(
                id: id,
                title: title,
                createdAt: createdAt,
                updatedAt: updatedAt,
                pinnedAt: pinnedAt,
                pinOrder: pinOrder,
                muteUntilMs: muteUntilMs,
                muteUntilRead: muteUntilRead,
                archived: archived,
                markedUnread: markedUnread,
                unreadCount: unreadCount,
                labelColor: labelColor,
                folderId: folderId,
                spaceId: spaceId,
                burnerUsername: burnerUsername,
                lastPreview: lastPreview,
                lastMessageAtMs: lastMessageAtMs,
                stateUpdatedAtMs: stateUpdatedAtMs,
                showDelivered: showDelivered,
                showRead: showRead,
                silentSend: silentSend,
                forwardBlocked: forwardBlocked,
                shareLocalTime: shareLocalTime,
                theirUtcOffsetMin: theirUtcOffsetMin,
                theirQuietStartMin: theirQuietStartMin,
                theirQuietEndMin: theirQuietEndMin,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> title = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int?> pinnedAt = const Value.absent(),
                Value<int> pinOrder = const Value.absent(),
                Value<int> muteUntilMs = const Value.absent(),
                Value<bool> muteUntilRead = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<bool> markedUnread = const Value.absent(),
                Value<int> unreadCount = const Value.absent(),
                Value<String?> labelColor = const Value.absent(),
                Value<String?> folderId = const Value.absent(),
                Value<String> spaceId = const Value.absent(),
                Value<String?> burnerUsername = const Value.absent(),
                Value<String> lastPreview = const Value.absent(),
                Value<int> lastMessageAtMs = const Value.absent(),
                Value<int> stateUpdatedAtMs = const Value.absent(),
                Value<bool?> showDelivered = const Value.absent(),
                Value<bool?> showRead = const Value.absent(),
                Value<bool> silentSend = const Value.absent(),
                Value<bool> forwardBlocked = const Value.absent(),
                Value<bool> shareLocalTime = const Value.absent(),
                Value<int?> theirUtcOffsetMin = const Value.absent(),
                Value<int?> theirQuietStartMin = const Value.absent(),
                Value<int?> theirQuietEndMin = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChatsCompanion.insert(
                id: id,
                title: title,
                createdAt: createdAt,
                updatedAt: updatedAt,
                pinnedAt: pinnedAt,
                pinOrder: pinOrder,
                muteUntilMs: muteUntilMs,
                muteUntilRead: muteUntilRead,
                archived: archived,
                markedUnread: markedUnread,
                unreadCount: unreadCount,
                labelColor: labelColor,
                folderId: folderId,
                spaceId: spaceId,
                burnerUsername: burnerUsername,
                lastPreview: lastPreview,
                lastMessageAtMs: lastMessageAtMs,
                stateUpdatedAtMs: stateUpdatedAtMs,
                showDelivered: showDelivered,
                showRead: showRead,
                silentSend: silentSend,
                forwardBlocked: forwardBlocked,
                shareLocalTime: shareLocalTime,
                theirUtcOffsetMin: theirUtcOffsetMin,
                theirQuietStartMin: theirQuietStartMin,
                theirQuietEndMin: theirQuietEndMin,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChatsTable, Chat>(table),
                  $$ChatsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                messagesRefs = false,
                chatLabelLinksRefs = false,
                chatPersonasRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (messagesRefs) db.messages,
                    if (chatLabelLinksRefs) db.chatLabelLinks,
                    if (chatPersonasRefs) db.chatPersonas,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (messagesRefs)
                        await $_getPrefetchedDataByColumns<
                          Chat,
                          $ChatsTable,
                          Message,
                          $MessagesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ChatsTableReferences
                              ._messagesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ChatsTableReferences(
                                db,
                                table,
                                p0,
                              ).messagesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'chat_id',
                          typedResults: items,
                        ),
                      if (chatLabelLinksRefs)
                        await $_getPrefetchedDataByColumns<
                          Chat,
                          $ChatsTable,
                          ChatLabelLink,
                          $ChatLabelLinksTable
                        >(
                          currentTable: table,
                          referencedTable: $$ChatsTableReferences
                              ._chatLabelLinksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ChatsTableReferences(
                                db,
                                table,
                                p0,
                              ).chatLabelLinksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'chat_id',
                          typedResults: items,
                        ),
                      if (chatPersonasRefs)
                        await $_getPrefetchedDataByColumns<
                          Chat,
                          $ChatsTable,
                          ChatPersona,
                          $ChatPersonasTable
                        >(
                          currentTable: table,
                          referencedTable: $$ChatsTableReferences
                              ._chatPersonasRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ChatsTableReferences(
                                db,
                                table,
                                p0,
                              ).chatPersonasRefs,
                          currentColumn: 'id',
                          referencedColumn: 'chat_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ChatsTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $ChatsTable,
      Chat,
      $$ChatsTableFilterComposer,
      $$ChatsTableOrderingComposer,
      $$ChatsTableAnnotationComposer,
      $$ChatsTableCreateCompanionBuilder,
      $$ChatsTableUpdateCompanionBuilder,
      (Chat, $$ChatsTableReferences),
      Chat,
      PrefetchHooks Function({
        bool messagesRefs,
        bool chatLabelLinksRefs,
        bool chatPersonasRefs,
      })
    >;
typedef $$MessagesTableCreateCompanionBuilder = MessagesCompanion Function({
  required String id,
  required String chatId,
  required Uint8List payload,
  required String state,
  required int createdAt,
  Value<String> direction,
  Value<String> kind,
  Value<String> body,
  Value<int?> editedAt,
  Value<String?> replyToId,
  Value<String?> targetId,
  Value<String> actor,
  Value<bool> hidden,
  Value<int?> deliveredAt,
  Value<int?> readAt,
  Value<String?> quoteText,
  Value<String?> quoteId,
  Value<String?> quoteChatId,
  Value<bool> silent,
  Value<int?> opensAtMs,
  Value<int> forwardCount,
  Value<bool> originHidden,
  Value<int> rowid,
});
typedef $$MessagesTableUpdateCompanionBuilder = MessagesCompanion Function({
  Value<String> id,
  Value<String> chatId,
  Value<Uint8List> payload,
  Value<String> state,
  Value<int> createdAt,
  Value<String> direction,
  Value<String> kind,
  Value<String> body,
  Value<int?> editedAt,
  Value<String?> replyToId,
  Value<String?> targetId,
  Value<String> actor,
  Value<bool> hidden,
  Value<int?> deliveredAt,
  Value<int?> readAt,
  Value<String?> quoteText,
  Value<String?> quoteId,
  Value<String?> quoteChatId,
  Value<bool> silent,
  Value<int?> opensAtMs,
  Value<int> forwardCount,
  Value<bool> originHidden,
  Value<int> rowid,
});

final class $$MessagesTableReferences
    extends BaseReferences<_$SgDatabase, $MessagesTable, Message> {
  $$MessagesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ChatsTable _chatIdTable(_$SgDatabase db) =>
      db.chats.createAlias('messages__chat_id__chats__id');

  $$ChatsTableProcessedTableManager get chatId {
    final $_column = $_itemColumn<String>('chat_id')!;

    final manager = $$ChatsTableTableManager(
      $_db,
      $_db.chats,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_chatIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$OutboxEntriesTable, List<OutboxEntry>>
  _outboxEntriesRefsTable(_$SgDatabase db) => MultiTypedResultKey.fromTable(
    db.outboxEntries,
    aliasName: 'messages__id__outbox_entries__message_id',
  );

  $$OutboxEntriesTableProcessedTableManager get outboxEntriesRefs {
    final manager = $$OutboxEntriesTableTableManager(
      $_db,
      $_db.outboxEntries,
    ).filter((f) => f.messageId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_outboxEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MessageStarsTable, List<MessageStar>>
  _messageStarsRefsTable(_$SgDatabase db) => MultiTypedResultKey.fromTable(
    db.messageStars,
    aliasName: 'messages__id__message_stars__message_id',
  );

  $$MessageStarsTableProcessedTableManager get messageStarsRefs {
    final manager = $$MessageStarsTableTableManager(
      $_db,
      $_db.messageStars,
    ).filter((f) => f.messageId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_messageStarsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PinnedMessagesTable, List<PinnedMessage>>
  _pinnedMessagesRefsTable(_$SgDatabase db) => MultiTypedResultKey.fromTable(
    db.pinnedMessages,
    aliasName: 'messages__id__pinned_messages__message_id',
  );

  $$PinnedMessagesTableProcessedTableManager get pinnedMessagesRefs {
    final manager = $$PinnedMessagesTableTableManager(
      $_db,
      $_db.pinnedMessages,
    ).filter((f) => f.messageId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_pinnedMessagesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$MessagesTableFilterComposer
    extends Composer<_$SgDatabase, $MessagesTable> {
  $$MessagesTableFilterComposer({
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

  ColumnFilters<Uint8List> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get editedAt => $composableBuilder(
    column: $table.editedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get replyToId => $composableBuilder(
    column: $table.replyToId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actor => $composableBuilder(
    column: $table.actor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deliveredAt => $composableBuilder(
    column: $table.deliveredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quoteText => $composableBuilder(
    column: $table.quoteText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quoteId => $composableBuilder(
    column: $table.quoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quoteChatId => $composableBuilder(
    column: $table.quoteChatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get silent => $composableBuilder(
    column: $table.silent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get opensAtMs => $composableBuilder(
    column: $table.opensAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get forwardCount => $composableBuilder(
    column: $table.forwardCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get originHidden => $composableBuilder(
    column: $table.originHidden,
    builder: (column) => ColumnFilters(column),
  );

  $$ChatsTableFilterComposer get chatId {
    final $$ChatsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.chatId,
      referencedTable: $db.chats,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatsTableFilterComposer(
            $db: $db,
            $table: $db.chats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> outboxEntriesRefs(
    Expression<bool> Function($$OutboxEntriesTableFilterComposer f) f,
  ) {
    final $$OutboxEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outboxEntries,
      getReferencedColumn: (t) => t.messageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutboxEntriesTableFilterComposer(
            $db: $db,
            $table: $db.outboxEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> messageStarsRefs(
    Expression<bool> Function($$MessageStarsTableFilterComposer f) f,
  ) {
    final $$MessageStarsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.messageStars,
      getReferencedColumn: (t) => t.messageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessageStarsTableFilterComposer(
            $db: $db,
            $table: $db.messageStars,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> pinnedMessagesRefs(
    Expression<bool> Function($$PinnedMessagesTableFilterComposer f) f,
  ) {
    final $$PinnedMessagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pinnedMessages,
      getReferencedColumn: (t) => t.messageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PinnedMessagesTableFilterComposer(
            $db: $db,
            $table: $db.pinnedMessages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MessagesTableOrderingComposer
    extends Composer<_$SgDatabase, $MessagesTable> {
  $$MessagesTableOrderingComposer({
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

  ColumnOrderings<Uint8List> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get editedAt => $composableBuilder(
    column: $table.editedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get replyToId => $composableBuilder(
    column: $table.replyToId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actor => $composableBuilder(
    column: $table.actor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deliveredAt => $composableBuilder(
    column: $table.deliveredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quoteText => $composableBuilder(
    column: $table.quoteText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quoteId => $composableBuilder(
    column: $table.quoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quoteChatId => $composableBuilder(
    column: $table.quoteChatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get silent => $composableBuilder(
    column: $table.silent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get opensAtMs => $composableBuilder(
    column: $table.opensAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get forwardCount => $composableBuilder(
    column: $table.forwardCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get originHidden => $composableBuilder(
    column: $table.originHidden,
    builder: (column) => ColumnOrderings(column),
  );

  $$ChatsTableOrderingComposer get chatId {
    final $$ChatsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.chatId,
      referencedTable: $db.chats,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatsTableOrderingComposer(
            $db: $db,
            $table: $db.chats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MessagesTableAnnotationComposer
    extends Composer<_$SgDatabase, $MessagesTable> {
  $$MessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<Uint8List> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<int> get editedAt =>
      $composableBuilder(column: $table.editedAt, builder: (column) => column);

  GeneratedColumn<String> get replyToId =>
      $composableBuilder(column: $table.replyToId, builder: (column) => column);

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<String> get actor =>
      $composableBuilder(column: $table.actor, builder: (column) => column);

  GeneratedColumn<bool> get hidden =>
      $composableBuilder(column: $table.hidden, builder: (column) => column);

  GeneratedColumn<int> get deliveredAt => $composableBuilder(
    column: $table.deliveredAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get readAt =>
      $composableBuilder(column: $table.readAt, builder: (column) => column);

  GeneratedColumn<String> get quoteText =>
      $composableBuilder(column: $table.quoteText, builder: (column) => column);

  GeneratedColumn<String> get quoteId =>
      $composableBuilder(column: $table.quoteId, builder: (column) => column);

  GeneratedColumn<String> get quoteChatId => $composableBuilder(
    column: $table.quoteChatId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get silent =>
      $composableBuilder(column: $table.silent, builder: (column) => column);

  GeneratedColumn<int> get opensAtMs =>
      $composableBuilder(column: $table.opensAtMs, builder: (column) => column);

  GeneratedColumn<int> get forwardCount => $composableBuilder(
    column: $table.forwardCount,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get originHidden => $composableBuilder(
    column: $table.originHidden,
    builder: (column) => column,
  );

  $$ChatsTableAnnotationComposer get chatId {
    final $$ChatsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.chatId,
      referencedTable: $db.chats,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatsTableAnnotationComposer(
            $db: $db,
            $table: $db.chats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> outboxEntriesRefs<T extends Object>(
    Expression<T> Function($$OutboxEntriesTableAnnotationComposer a) f,
  ) {
    final $$OutboxEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outboxEntries,
      getReferencedColumn: (t) => t.messageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutboxEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.outboxEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> messageStarsRefs<T extends Object>(
    Expression<T> Function($$MessageStarsTableAnnotationComposer a) f,
  ) {
    final $$MessageStarsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.messageStars,
      getReferencedColumn: (t) => t.messageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessageStarsTableAnnotationComposer(
            $db: $db,
            $table: $db.messageStars,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> pinnedMessagesRefs<T extends Object>(
    Expression<T> Function($$PinnedMessagesTableAnnotationComposer a) f,
  ) {
    final $$PinnedMessagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pinnedMessages,
      getReferencedColumn: (t) => t.messageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PinnedMessagesTableAnnotationComposer(
            $db: $db,
            $table: $db.pinnedMessages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MessagesTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $MessagesTable,
          Message,
          $$MessagesTableFilterComposer,
          $$MessagesTableOrderingComposer,
          $$MessagesTableAnnotationComposer,
          $$MessagesTableCreateCompanionBuilder,
          $$MessagesTableUpdateCompanionBuilder,
          (Message, $$MessagesTableReferences),
          Message,
          PrefetchHooks Function({
            bool chatId,
            bool outboxEntriesRefs,
            bool messageStarsRefs,
            bool pinnedMessagesRefs,
          })
        > {
  $$MessagesTableTableManager(_$SgDatabase db, $MessagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> chatId = const Value.absent(),
                Value<Uint8List> payload = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<String> direction = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<int?> editedAt = const Value.absent(),
                Value<String?> replyToId = const Value.absent(),
                Value<String?> targetId = const Value.absent(),
                Value<String> actor = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<int?> deliveredAt = const Value.absent(),
                Value<int?> readAt = const Value.absent(),
                Value<String?> quoteText = const Value.absent(),
                Value<String?> quoteId = const Value.absent(),
                Value<String?> quoteChatId = const Value.absent(),
                Value<bool> silent = const Value.absent(),
                Value<int?> opensAtMs = const Value.absent(),
                Value<int> forwardCount = const Value.absent(),
                Value<bool> originHidden = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessagesCompanion(
                id: id,
                chatId: chatId,
                payload: payload,
                state: state,
                createdAt: createdAt,
                direction: direction,
                kind: kind,
                body: body,
                editedAt: editedAt,
                replyToId: replyToId,
                targetId: targetId,
                actor: actor,
                hidden: hidden,
                deliveredAt: deliveredAt,
                readAt: readAt,
                quoteText: quoteText,
                quoteId: quoteId,
                quoteChatId: quoteChatId,
                silent: silent,
                opensAtMs: opensAtMs,
                forwardCount: forwardCount,
                originHidden: originHidden,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String chatId,
                required Uint8List payload,
                required String state,
                required int createdAt,
                Value<String> direction = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<int?> editedAt = const Value.absent(),
                Value<String?> replyToId = const Value.absent(),
                Value<String?> targetId = const Value.absent(),
                Value<String> actor = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<int?> deliveredAt = const Value.absent(),
                Value<int?> readAt = const Value.absent(),
                Value<String?> quoteText = const Value.absent(),
                Value<String?> quoteId = const Value.absent(),
                Value<String?> quoteChatId = const Value.absent(),
                Value<bool> silent = const Value.absent(),
                Value<int?> opensAtMs = const Value.absent(),
                Value<int> forwardCount = const Value.absent(),
                Value<bool> originHidden = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessagesCompanion.insert(
                id: id,
                chatId: chatId,
                payload: payload,
                state: state,
                createdAt: createdAt,
                direction: direction,
                kind: kind,
                body: body,
                editedAt: editedAt,
                replyToId: replyToId,
                targetId: targetId,
                actor: actor,
                hidden: hidden,
                deliveredAt: deliveredAt,
                readAt: readAt,
                quoteText: quoteText,
                quoteId: quoteId,
                quoteChatId: quoteChatId,
                silent: silent,
                opensAtMs: opensAtMs,
                forwardCount: forwardCount,
                originHidden: originHidden,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MessagesTable, Message>(table),
                  $$MessagesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                chatId = false,
                outboxEntriesRefs = false,
                messageStarsRefs = false,
                pinnedMessagesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (outboxEntriesRefs) db.outboxEntries,
                    if (messageStarsRefs) db.messageStars,
                    if (pinnedMessagesRefs) db.pinnedMessages,
                  ],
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
                        if (chatId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.chatId,
                            referencedTable: $$MessagesTableReferences
                                ._chatIdTable(db),
                            referencedColumn: $$MessagesTableReferences
                                ._chatIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (outboxEntriesRefs)
                        await $_getPrefetchedDataByColumns<
                          Message,
                          $MessagesTable,
                          OutboxEntry,
                          $OutboxEntriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$MessagesTableReferences
                              ._outboxEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MessagesTableReferences(
                                db,
                                table,
                                p0,
                              ).outboxEntriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'message_id',
                          typedResults: items,
                        ),
                      if (messageStarsRefs)
                        await $_getPrefetchedDataByColumns<
                          Message,
                          $MessagesTable,
                          MessageStar,
                          $MessageStarsTable
                        >(
                          currentTable: table,
                          referencedTable: $$MessagesTableReferences
                              ._messageStarsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MessagesTableReferences(
                                db,
                                table,
                                p0,
                              ).messageStarsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'message_id',
                          typedResults: items,
                        ),
                      if (pinnedMessagesRefs)
                        await $_getPrefetchedDataByColumns<
                          Message,
                          $MessagesTable,
                          PinnedMessage,
                          $PinnedMessagesTable
                        >(
                          currentTable: table,
                          referencedTable: $$MessagesTableReferences
                              ._pinnedMessagesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MessagesTableReferences(
                                db,
                                table,
                                p0,
                              ).pinnedMessagesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'message_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$MessagesTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $MessagesTable,
      Message,
      $$MessagesTableFilterComposer,
      $$MessagesTableOrderingComposer,
      $$MessagesTableAnnotationComposer,
      $$MessagesTableCreateCompanionBuilder,
      $$MessagesTableUpdateCompanionBuilder,
      (Message, $$MessagesTableReferences),
      Message,
      PrefetchHooks Function({
        bool chatId,
        bool outboxEntriesRefs,
        bool messageStarsRefs,
        bool pinnedMessagesRefs,
      })
    >;
typedef $$OutboxEntriesTableCreateCompanionBuilder =
    OutboxEntriesCompanion Function({
      required String messageId,
      required String chatId,
      required Uint8List payload,
      Value<int> attempts,
      required int nextAttemptAt,
      required int createdAt,
      Value<int> sortOrder,
      Value<bool> wifiOnly,
      Value<bool> isLarge,
      Value<int> rowid,
    });
typedef $$OutboxEntriesTableUpdateCompanionBuilder =
    OutboxEntriesCompanion Function({
      Value<String> messageId,
      Value<String> chatId,
      Value<Uint8List> payload,
      Value<int> attempts,
      Value<int> nextAttemptAt,
      Value<int> createdAt,
      Value<int> sortOrder,
      Value<bool> wifiOnly,
      Value<bool> isLarge,
      Value<int> rowid,
    });

final class $$OutboxEntriesTableReferences
    extends BaseReferences<_$SgDatabase, $OutboxEntriesTable, OutboxEntry> {
  $$OutboxEntriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $MessagesTable _messageIdTable(_$SgDatabase db) =>
      db.messages.createAlias('outbox_entries__message_id__messages__id');

  $$MessagesTableProcessedTableManager get messageId {
    final $_column = $_itemColumn<String>('message_id')!;

    final manager = $$MessagesTableTableManager(
      $_db,
      $_db.messages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_messageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$OutboxEntriesTableFilterComposer
    extends Composer<_$SgDatabase, $OutboxEntriesTable> {
  $$OutboxEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get wifiOnly => $composableBuilder(
    column: $table.wifiOnly,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isLarge => $composableBuilder(
    column: $table.isLarge,
    builder: (column) => ColumnFilters(column),
  );

  $$MessagesTableFilterComposer get messageId {
    final $$MessagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.messageId,
      referencedTable: $db.messages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessagesTableFilterComposer(
            $db: $db,
            $table: $db.messages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutboxEntriesTableOrderingComposer
    extends Composer<_$SgDatabase, $OutboxEntriesTable> {
  $$OutboxEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get wifiOnly => $composableBuilder(
    column: $table.wifiOnly,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isLarge => $composableBuilder(
    column: $table.isLarge,
    builder: (column) => ColumnOrderings(column),
  );

  $$MessagesTableOrderingComposer get messageId {
    final $$MessagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.messageId,
      referencedTable: $db.messages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessagesTableOrderingComposer(
            $db: $db,
            $table: $db.messages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutboxEntriesTableAnnotationComposer
    extends Composer<_$SgDatabase, $OutboxEntriesTable> {
  $$OutboxEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get chatId =>
      $composableBuilder(column: $table.chatId, builder: (column) => column);

  GeneratedColumn<Uint8List> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get wifiOnly =>
      $composableBuilder(column: $table.wifiOnly, builder: (column) => column);

  GeneratedColumn<bool> get isLarge =>
      $composableBuilder(column: $table.isLarge, builder: (column) => column);

  $$MessagesTableAnnotationComposer get messageId {
    final $$MessagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.messageId,
      referencedTable: $db.messages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessagesTableAnnotationComposer(
            $db: $db,
            $table: $db.messages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutboxEntriesTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $OutboxEntriesTable,
          OutboxEntry,
          $$OutboxEntriesTableFilterComposer,
          $$OutboxEntriesTableOrderingComposer,
          $$OutboxEntriesTableAnnotationComposer,
          $$OutboxEntriesTableCreateCompanionBuilder,
          $$OutboxEntriesTableUpdateCompanionBuilder,
          (OutboxEntry, $$OutboxEntriesTableReferences),
          OutboxEntry,
          PrefetchHooks Function({bool messageId})
        > {
  $$OutboxEntriesTableTableManager(_$SgDatabase db, $OutboxEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> messageId = const Value.absent(),
                Value<String> chatId = const Value.absent(),
                Value<Uint8List> payload = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<int> nextAttemptAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> wifiOnly = const Value.absent(),
                Value<bool> isLarge = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxEntriesCompanion(
                messageId: messageId,
                chatId: chatId,
                payload: payload,
                attempts: attempts,
                nextAttemptAt: nextAttemptAt,
                createdAt: createdAt,
                sortOrder: sortOrder,
                wifiOnly: wifiOnly,
                isLarge: isLarge,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String messageId,
                required String chatId,
                required Uint8List payload,
                Value<int> attempts = const Value.absent(),
                required int nextAttemptAt,
                required int createdAt,
                Value<int> sortOrder = const Value.absent(),
                Value<bool> wifiOnly = const Value.absent(),
                Value<bool> isLarge = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxEntriesCompanion.insert(
                messageId: messageId,
                chatId: chatId,
                payload: payload,
                attempts: attempts,
                nextAttemptAt: nextAttemptAt,
                createdAt: createdAt,
                sortOrder: sortOrder,
                wifiOnly: wifiOnly,
                isLarge: isLarge,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxEntriesTable, OutboxEntry>(table),
                  $$OutboxEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({messageId = false}) {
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
                    if (messageId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.messageId,
                        referencedTable: $$OutboxEntriesTableReferences
                            ._messageIdTable(db),
                        referencedColumn: $$OutboxEntriesTableReferences
                            ._messageIdTable(db)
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

typedef $$OutboxEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $OutboxEntriesTable,
      OutboxEntry,
      $$OutboxEntriesTableFilterComposer,
      $$OutboxEntriesTableOrderingComposer,
      $$OutboxEntriesTableAnnotationComposer,
      $$OutboxEntriesTableCreateCompanionBuilder,
      $$OutboxEntriesTableUpdateCompanionBuilder,
      (OutboxEntry, $$OutboxEntriesTableReferences),
      OutboxEntry,
      PrefetchHooks Function({bool messageId})
    >;
typedef $$SecurityAlertsTableCreateCompanionBuilder =
    SecurityAlertsCompanion Function({
      Value<int> id,
      required String alertId,
      required String severity,
      required String titleKey,
      required String bodyKey,
      Value<String?> detailJson,
      required int createdAt,
      Value<int?> acknowledgedAt,
    });
typedef $$SecurityAlertsTableUpdateCompanionBuilder =
    SecurityAlertsCompanion Function({
      Value<int> id,
      Value<String> alertId,
      Value<String> severity,
      Value<String> titleKey,
      Value<String> bodyKey,
      Value<String?> detailJson,
      Value<int> createdAt,
      Value<int?> acknowledgedAt,
    });

class $$SecurityAlertsTableFilterComposer
    extends Composer<_$SgDatabase, $SecurityAlertsTable> {
  $$SecurityAlertsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get alertId => $composableBuilder(
    column: $table.alertId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleKey => $composableBuilder(
    column: $table.titleKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bodyKey => $composableBuilder(
    column: $table.bodyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detailJson => $composableBuilder(
    column: $table.detailJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get acknowledgedAt => $composableBuilder(
    column: $table.acknowledgedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SecurityAlertsTableOrderingComposer
    extends Composer<_$SgDatabase, $SecurityAlertsTable> {
  $$SecurityAlertsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get alertId => $composableBuilder(
    column: $table.alertId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleKey => $composableBuilder(
    column: $table.titleKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bodyKey => $composableBuilder(
    column: $table.bodyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detailJson => $composableBuilder(
    column: $table.detailJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get acknowledgedAt => $composableBuilder(
    column: $table.acknowledgedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SecurityAlertsTableAnnotationComposer
    extends Composer<_$SgDatabase, $SecurityAlertsTable> {
  $$SecurityAlertsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get alertId =>
      $composableBuilder(column: $table.alertId, builder: (column) => column);

  GeneratedColumn<String> get severity =>
      $composableBuilder(column: $table.severity, builder: (column) => column);

  GeneratedColumn<String> get titleKey =>
      $composableBuilder(column: $table.titleKey, builder: (column) => column);

  GeneratedColumn<String> get bodyKey =>
      $composableBuilder(column: $table.bodyKey, builder: (column) => column);

  GeneratedColumn<String> get detailJson => $composableBuilder(
    column: $table.detailJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get acknowledgedAt => $composableBuilder(
    column: $table.acknowledgedAt,
    builder: (column) => column,
  );
}

class $$SecurityAlertsTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $SecurityAlertsTable,
          SecurityAlert,
          $$SecurityAlertsTableFilterComposer,
          $$SecurityAlertsTableOrderingComposer,
          $$SecurityAlertsTableAnnotationComposer,
          $$SecurityAlertsTableCreateCompanionBuilder,
          $$SecurityAlertsTableUpdateCompanionBuilder,
          (
            SecurityAlert,
            BaseReferences<_$SgDatabase, $SecurityAlertsTable, SecurityAlert>,
          ),
          SecurityAlert,
          PrefetchHooks Function()
        > {
  $$SecurityAlertsTableTableManager(_$SgDatabase db, $SecurityAlertsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SecurityAlertsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SecurityAlertsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SecurityAlertsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> alertId = const Value.absent(),
                Value<String> severity = const Value.absent(),
                Value<String> titleKey = const Value.absent(),
                Value<String> bodyKey = const Value.absent(),
                Value<String?> detailJson = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int?> acknowledgedAt = const Value.absent(),
              }) => SecurityAlertsCompanion(
                id: id,
                alertId: alertId,
                severity: severity,
                titleKey: titleKey,
                bodyKey: bodyKey,
                detailJson: detailJson,
                createdAt: createdAt,
                acknowledgedAt: acknowledgedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String alertId,
                required String severity,
                required String titleKey,
                required String bodyKey,
                Value<String?> detailJson = const Value.absent(),
                required int createdAt,
                Value<int?> acknowledgedAt = const Value.absent(),
              }) => SecurityAlertsCompanion.insert(
                id: id,
                alertId: alertId,
                severity: severity,
                titleKey: titleKey,
                bodyKey: bodyKey,
                detailJson: detailJson,
                createdAt: createdAt,
                acknowledgedAt: acknowledgedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SecurityAlertsTable, SecurityAlert>(table),
                  BaseReferences<
                    _$SgDatabase,
                    $SecurityAlertsTable,
                    SecurityAlert
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SecurityAlertsTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $SecurityAlertsTable,
      SecurityAlert,
      $$SecurityAlertsTableFilterComposer,
      $$SecurityAlertsTableOrderingComposer,
      $$SecurityAlertsTableAnnotationComposer,
      $$SecurityAlertsTableCreateCompanionBuilder,
      $$SecurityAlertsTableUpdateCompanionBuilder,
      (
        SecurityAlert,
        BaseReferences<_$SgDatabase, $SecurityAlertsTable, SecurityAlert>,
      ),
      SecurityAlert,
      PrefetchHooks Function()
    >;
typedef $$DatabaseCheckStatesTableCreateCompanionBuilder =
    DatabaseCheckStatesCompanion Function({
      Value<int> id,
      required String mode,
      Value<int?> lastCheckAt,
      Value<String?> lastResult,
      Value<int?> lastRepairAt,
      Value<String?> lastRepairSource,
      Value<String?> lastRepairSummary,
      Value<int?> lastSnapshotAt,
    });
typedef $$DatabaseCheckStatesTableUpdateCompanionBuilder =
    DatabaseCheckStatesCompanion Function({
      Value<int> id,
      Value<String> mode,
      Value<int?> lastCheckAt,
      Value<String?> lastResult,
      Value<int?> lastRepairAt,
      Value<String?> lastRepairSource,
      Value<String?> lastRepairSummary,
      Value<int?> lastSnapshotAt,
    });

class $$DatabaseCheckStatesTableFilterComposer
    extends Composer<_$SgDatabase, $DatabaseCheckStatesTable> {
  $$DatabaseCheckStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastCheckAt => $composableBuilder(
    column: $table.lastCheckAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastResult => $composableBuilder(
    column: $table.lastResult,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastRepairAt => $composableBuilder(
    column: $table.lastRepairAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastRepairSource => $composableBuilder(
    column: $table.lastRepairSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastRepairSummary => $composableBuilder(
    column: $table.lastRepairSummary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastSnapshotAt => $composableBuilder(
    column: $table.lastSnapshotAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DatabaseCheckStatesTableOrderingComposer
    extends Composer<_$SgDatabase, $DatabaseCheckStatesTable> {
  $$DatabaseCheckStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastCheckAt => $composableBuilder(
    column: $table.lastCheckAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastResult => $composableBuilder(
    column: $table.lastResult,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastRepairAt => $composableBuilder(
    column: $table.lastRepairAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastRepairSource => $composableBuilder(
    column: $table.lastRepairSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastRepairSummary => $composableBuilder(
    column: $table.lastRepairSummary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastSnapshotAt => $composableBuilder(
    column: $table.lastSnapshotAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DatabaseCheckStatesTableAnnotationComposer
    extends Composer<_$SgDatabase, $DatabaseCheckStatesTable> {
  $$DatabaseCheckStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<int> get lastCheckAt => $composableBuilder(
    column: $table.lastCheckAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastResult => $composableBuilder(
    column: $table.lastResult,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastRepairAt => $composableBuilder(
    column: $table.lastRepairAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastRepairSource => $composableBuilder(
    column: $table.lastRepairSource,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastRepairSummary => $composableBuilder(
    column: $table.lastRepairSummary,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastSnapshotAt => $composableBuilder(
    column: $table.lastSnapshotAt,
    builder: (column) => column,
  );
}

class $$DatabaseCheckStatesTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $DatabaseCheckStatesTable,
          DatabaseCheckState,
          $$DatabaseCheckStatesTableFilterComposer,
          $$DatabaseCheckStatesTableOrderingComposer,
          $$DatabaseCheckStatesTableAnnotationComposer,
          $$DatabaseCheckStatesTableCreateCompanionBuilder,
          $$DatabaseCheckStatesTableUpdateCompanionBuilder,
          (
            DatabaseCheckState,
            BaseReferences<
              _$SgDatabase,
              $DatabaseCheckStatesTable,
              DatabaseCheckState
            >,
          ),
          DatabaseCheckState,
          PrefetchHooks Function()
        > {
  $$DatabaseCheckStatesTableTableManager(
    _$SgDatabase db,
    $DatabaseCheckStatesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DatabaseCheckStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DatabaseCheckStatesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$DatabaseCheckStatesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<int?> lastCheckAt = const Value.absent(),
                Value<String?> lastResult = const Value.absent(),
                Value<int?> lastRepairAt = const Value.absent(),
                Value<String?> lastRepairSource = const Value.absent(),
                Value<String?> lastRepairSummary = const Value.absent(),
                Value<int?> lastSnapshotAt = const Value.absent(),
              }) => DatabaseCheckStatesCompanion(
                id: id,
                mode: mode,
                lastCheckAt: lastCheckAt,
                lastResult: lastResult,
                lastRepairAt: lastRepairAt,
                lastRepairSource: lastRepairSource,
                lastRepairSummary: lastRepairSummary,
                lastSnapshotAt: lastSnapshotAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String mode,
                Value<int?> lastCheckAt = const Value.absent(),
                Value<String?> lastResult = const Value.absent(),
                Value<int?> lastRepairAt = const Value.absent(),
                Value<String?> lastRepairSource = const Value.absent(),
                Value<String?> lastRepairSummary = const Value.absent(),
                Value<int?> lastSnapshotAt = const Value.absent(),
              }) => DatabaseCheckStatesCompanion.insert(
                id: id,
                mode: mode,
                lastCheckAt: lastCheckAt,
                lastResult: lastResult,
                lastRepairAt: lastRepairAt,
                lastRepairSource: lastRepairSource,
                lastRepairSummary: lastRepairSummary,
                lastSnapshotAt: lastSnapshotAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DatabaseCheckStatesTable, DatabaseCheckState>(
                    table,
                  ),
                  BaseReferences<
                    _$SgDatabase,
                    $DatabaseCheckStatesTable,
                    DatabaseCheckState
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DatabaseCheckStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $DatabaseCheckStatesTable,
      DatabaseCheckState,
      $$DatabaseCheckStatesTableFilterComposer,
      $$DatabaseCheckStatesTableOrderingComposer,
      $$DatabaseCheckStatesTableAnnotationComposer,
      $$DatabaseCheckStatesTableCreateCompanionBuilder,
      $$DatabaseCheckStatesTableUpdateCompanionBuilder,
      (
        DatabaseCheckState,
        BaseReferences<
          _$SgDatabase,
          $DatabaseCheckStatesTable,
          DatabaseCheckState
        >,
      ),
      DatabaseCheckState,
      PrefetchHooks Function()
    >;
typedef $$ComposerJournalsTableCreateCompanionBuilder =
    ComposerJournalsCompanion Function({
      required String chatId,
      required String body,
      Value<String?> replyToId,
      required String attachmentsJson,
      required int updatedAt,
      Value<int> selectionStart,
      Value<int> selectionEnd,
      Value<int> rowid,
    });
typedef $$ComposerJournalsTableUpdateCompanionBuilder =
    ComposerJournalsCompanion Function({
      Value<String> chatId,
      Value<String> body,
      Value<String?> replyToId,
      Value<String> attachmentsJson,
      Value<int> updatedAt,
      Value<int> selectionStart,
      Value<int> selectionEnd,
      Value<int> rowid,
    });

class $$ComposerJournalsTableFilterComposer
    extends Composer<_$SgDatabase, $ComposerJournalsTable> {
  $$ComposerJournalsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get replyToId => $composableBuilder(
    column: $table.replyToId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attachmentsJson => $composableBuilder(
    column: $table.attachmentsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get selectionStart => $composableBuilder(
    column: $table.selectionStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get selectionEnd => $composableBuilder(
    column: $table.selectionEnd,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ComposerJournalsTableOrderingComposer
    extends Composer<_$SgDatabase, $ComposerJournalsTable> {
  $$ComposerJournalsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get replyToId => $composableBuilder(
    column: $table.replyToId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attachmentsJson => $composableBuilder(
    column: $table.attachmentsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get selectionStart => $composableBuilder(
    column: $table.selectionStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get selectionEnd => $composableBuilder(
    column: $table.selectionEnd,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ComposerJournalsTableAnnotationComposer
    extends Composer<_$SgDatabase, $ComposerJournalsTable> {
  $$ComposerJournalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get chatId =>
      $composableBuilder(column: $table.chatId, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get replyToId =>
      $composableBuilder(column: $table.replyToId, builder: (column) => column);

  GeneratedColumn<String> get attachmentsJson => $composableBuilder(
    column: $table.attachmentsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get selectionStart => $composableBuilder(
    column: $table.selectionStart,
    builder: (column) => column,
  );

  GeneratedColumn<int> get selectionEnd => $composableBuilder(
    column: $table.selectionEnd,
    builder: (column) => column,
  );
}

class $$ComposerJournalsTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $ComposerJournalsTable,
          ComposerJournal,
          $$ComposerJournalsTableFilterComposer,
          $$ComposerJournalsTableOrderingComposer,
          $$ComposerJournalsTableAnnotationComposer,
          $$ComposerJournalsTableCreateCompanionBuilder,
          $$ComposerJournalsTableUpdateCompanionBuilder,
          (
            ComposerJournal,
            BaseReferences<
              _$SgDatabase,
              $ComposerJournalsTable,
              ComposerJournal
            >,
          ),
          ComposerJournal,
          PrefetchHooks Function()
        > {
  $$ComposerJournalsTableTableManager(
    _$SgDatabase db,
    $ComposerJournalsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ComposerJournalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ComposerJournalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ComposerJournalsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> chatId = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String?> replyToId = const Value.absent(),
                Value<String> attachmentsJson = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> selectionStart = const Value.absent(),
                Value<int> selectionEnd = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ComposerJournalsCompanion(
                chatId: chatId,
                body: body,
                replyToId: replyToId,
                attachmentsJson: attachmentsJson,
                updatedAt: updatedAt,
                selectionStart: selectionStart,
                selectionEnd: selectionEnd,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String chatId,
                required String body,
                Value<String?> replyToId = const Value.absent(),
                required String attachmentsJson,
                required int updatedAt,
                Value<int> selectionStart = const Value.absent(),
                Value<int> selectionEnd = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ComposerJournalsCompanion.insert(
                chatId: chatId,
                body: body,
                replyToId: replyToId,
                attachmentsJson: attachmentsJson,
                updatedAt: updatedAt,
                selectionStart: selectionStart,
                selectionEnd: selectionEnd,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ComposerJournalsTable, ComposerJournal>(table),
                  BaseReferences<
                    _$SgDatabase,
                    $ComposerJournalsTable,
                    ComposerJournal
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ComposerJournalsTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $ComposerJournalsTable,
      ComposerJournal,
      $$ComposerJournalsTableFilterComposer,
      $$ComposerJournalsTableOrderingComposer,
      $$ComposerJournalsTableAnnotationComposer,
      $$ComposerJournalsTableCreateCompanionBuilder,
      $$ComposerJournalsTableUpdateCompanionBuilder,
      (
        ComposerJournal,
        BaseReferences<_$SgDatabase, $ComposerJournalsTable, ComposerJournal>,
      ),
      ComposerJournal,
      PrefetchHooks Function()
    >;
typedef $$LocalAccountsTableCreateCompanionBuilder =
    LocalAccountsCompanion Function({
      Value<int> id,
      required String username,
      required String displayName,
      required String accountId,
      required String deviceId,
      required Uint8List identitySecret,
      required Uint8List prekeySecrets,
      required String accessToken,
      required String refreshToken,
      required int createdAtMs,
      Value<int?> usernameChangedAtMs,
      Value<String?> reservedUsername,
      Value<int?> reservedUntilMs,
      Value<String> colorRing,
      Value<String> lockMode,
      Value<String> lockAfter,
      Value<bool> active,
    });
typedef $$LocalAccountsTableUpdateCompanionBuilder =
    LocalAccountsCompanion Function({
      Value<int> id,
      Value<String> username,
      Value<String> displayName,
      Value<String> accountId,
      Value<String> deviceId,
      Value<Uint8List> identitySecret,
      Value<Uint8List> prekeySecrets,
      Value<String> accessToken,
      Value<String> refreshToken,
      Value<int> createdAtMs,
      Value<int?> usernameChangedAtMs,
      Value<String?> reservedUsername,
      Value<int?> reservedUntilMs,
      Value<String> colorRing,
      Value<String> lockMode,
      Value<String> lockAfter,
      Value<bool> active,
    });

class $$LocalAccountsTableFilterComposer
    extends Composer<_$SgDatabase, $LocalAccountsTable> {
  $$LocalAccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get identitySecret => $composableBuilder(
    column: $table.identitySecret,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get prekeySecrets => $composableBuilder(
    column: $table.prekeySecrets,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accessToken => $composableBuilder(
    column: $table.accessToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get refreshToken => $composableBuilder(
    column: $table.refreshToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get usernameChangedAtMs => $composableBuilder(
    column: $table.usernameChangedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reservedUsername => $composableBuilder(
    column: $table.reservedUsername,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reservedUntilMs => $composableBuilder(
    column: $table.reservedUntilMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorRing => $composableBuilder(
    column: $table.colorRing,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lockMode => $composableBuilder(
    column: $table.lockMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lockAfter => $composableBuilder(
    column: $table.lockAfter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalAccountsTableOrderingComposer
    extends Composer<_$SgDatabase, $LocalAccountsTable> {
  $$LocalAccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get identitySecret => $composableBuilder(
    column: $table.identitySecret,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get prekeySecrets => $composableBuilder(
    column: $table.prekeySecrets,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accessToken => $composableBuilder(
    column: $table.accessToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get refreshToken => $composableBuilder(
    column: $table.refreshToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get usernameChangedAtMs => $composableBuilder(
    column: $table.usernameChangedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reservedUsername => $composableBuilder(
    column: $table.reservedUsername,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reservedUntilMs => $composableBuilder(
    column: $table.reservedUntilMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorRing => $composableBuilder(
    column: $table.colorRing,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lockMode => $composableBuilder(
    column: $table.lockMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lockAfter => $composableBuilder(
    column: $table.lockAfter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalAccountsTableAnnotationComposer
    extends Composer<_$SgDatabase, $LocalAccountsTable> {
  $$LocalAccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<Uint8List> get identitySecret => $composableBuilder(
    column: $table.identitySecret,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get prekeySecrets => $composableBuilder(
    column: $table.prekeySecrets,
    builder: (column) => column,
  );

  GeneratedColumn<String> get accessToken => $composableBuilder(
    column: $table.accessToken,
    builder: (column) => column,
  );

  GeneratedColumn<String> get refreshToken => $composableBuilder(
    column: $table.refreshToken,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get usernameChangedAtMs => $composableBuilder(
    column: $table.usernameChangedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reservedUsername => $composableBuilder(
    column: $table.reservedUsername,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reservedUntilMs => $composableBuilder(
    column: $table.reservedUntilMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get colorRing =>
      $composableBuilder(column: $table.colorRing, builder: (column) => column);

  GeneratedColumn<String> get lockMode =>
      $composableBuilder(column: $table.lockMode, builder: (column) => column);

  GeneratedColumn<String> get lockAfter =>
      $composableBuilder(column: $table.lockAfter, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);
}

class $$LocalAccountsTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $LocalAccountsTable,
          LocalAccount,
          $$LocalAccountsTableFilterComposer,
          $$LocalAccountsTableOrderingComposer,
          $$LocalAccountsTableAnnotationComposer,
          $$LocalAccountsTableCreateCompanionBuilder,
          $$LocalAccountsTableUpdateCompanionBuilder,
          (
            LocalAccount,
            BaseReferences<_$SgDatabase, $LocalAccountsTable, LocalAccount>,
          ),
          LocalAccount,
          PrefetchHooks Function()
        > {
  $$LocalAccountsTableTableManager(_$SgDatabase db, $LocalAccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalAccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalAccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalAccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> username = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<Uint8List> identitySecret = const Value.absent(),
                Value<Uint8List> prekeySecrets = const Value.absent(),
                Value<String> accessToken = const Value.absent(),
                Value<String> refreshToken = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int?> usernameChangedAtMs = const Value.absent(),
                Value<String?> reservedUsername = const Value.absent(),
                Value<int?> reservedUntilMs = const Value.absent(),
                Value<String> colorRing = const Value.absent(),
                Value<String> lockMode = const Value.absent(),
                Value<String> lockAfter = const Value.absent(),
                Value<bool> active = const Value.absent(),
              }) => LocalAccountsCompanion(
                id: id,
                username: username,
                displayName: displayName,
                accountId: accountId,
                deviceId: deviceId,
                identitySecret: identitySecret,
                prekeySecrets: prekeySecrets,
                accessToken: accessToken,
                refreshToken: refreshToken,
                createdAtMs: createdAtMs,
                usernameChangedAtMs: usernameChangedAtMs,
                reservedUsername: reservedUsername,
                reservedUntilMs: reservedUntilMs,
                colorRing: colorRing,
                lockMode: lockMode,
                lockAfter: lockAfter,
                active: active,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String username,
                required String displayName,
                required String accountId,
                required String deviceId,
                required Uint8List identitySecret,
                required Uint8List prekeySecrets,
                required String accessToken,
                required String refreshToken,
                required int createdAtMs,
                Value<int?> usernameChangedAtMs = const Value.absent(),
                Value<String?> reservedUsername = const Value.absent(),
                Value<int?> reservedUntilMs = const Value.absent(),
                Value<String> colorRing = const Value.absent(),
                Value<String> lockMode = const Value.absent(),
                Value<String> lockAfter = const Value.absent(),
                Value<bool> active = const Value.absent(),
              }) => LocalAccountsCompanion.insert(
                id: id,
                username: username,
                displayName: displayName,
                accountId: accountId,
                deviceId: deviceId,
                identitySecret: identitySecret,
                prekeySecrets: prekeySecrets,
                accessToken: accessToken,
                refreshToken: refreshToken,
                createdAtMs: createdAtMs,
                usernameChangedAtMs: usernameChangedAtMs,
                reservedUsername: reservedUsername,
                reservedUntilMs: reservedUntilMs,
                colorRing: colorRing,
                lockMode: lockMode,
                lockAfter: lockAfter,
                active: active,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalAccountsTable, LocalAccount>(table),
                  BaseReferences<
                    _$SgDatabase,
                    $LocalAccountsTable,
                    LocalAccount
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalAccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $LocalAccountsTable,
      LocalAccount,
      $$LocalAccountsTableFilterComposer,
      $$LocalAccountsTableOrderingComposer,
      $$LocalAccountsTableAnnotationComposer,
      $$LocalAccountsTableCreateCompanionBuilder,
      $$LocalAccountsTableUpdateCompanionBuilder,
      (
        LocalAccount,
        BaseReferences<_$SgDatabase, $LocalAccountsTable, LocalAccount>,
      ),
      LocalAccount,
      PrefetchHooks Function()
    >;
typedef $$AgeProfilesTableCreateCompanionBuilder =
    AgeProfilesCompanion Function({
      Value<int> id,
      required String dateOfBirth,
      required String ageBand,
      required String defaultsJson,
      required int setAtMs,
    });
typedef $$AgeProfilesTableUpdateCompanionBuilder =
    AgeProfilesCompanion Function({
      Value<int> id,
      Value<String> dateOfBirth,
      Value<String> ageBand,
      Value<String> defaultsJson,
      Value<int> setAtMs,
    });

class $$AgeProfilesTableFilterComposer
    extends Composer<_$SgDatabase, $AgeProfilesTable> {
  $$AgeProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dateOfBirth => $composableBuilder(
    column: $table.dateOfBirth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ageBand => $composableBuilder(
    column: $table.ageBand,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultsJson => $composableBuilder(
    column: $table.defaultsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get setAtMs => $composableBuilder(
    column: $table.setAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AgeProfilesTableOrderingComposer
    extends Composer<_$SgDatabase, $AgeProfilesTable> {
  $$AgeProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dateOfBirth => $composableBuilder(
    column: $table.dateOfBirth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ageBand => $composableBuilder(
    column: $table.ageBand,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultsJson => $composableBuilder(
    column: $table.defaultsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get setAtMs => $composableBuilder(
    column: $table.setAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AgeProfilesTableAnnotationComposer
    extends Composer<_$SgDatabase, $AgeProfilesTable> {
  $$AgeProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get dateOfBirth => $composableBuilder(
    column: $table.dateOfBirth,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ageBand =>
      $composableBuilder(column: $table.ageBand, builder: (column) => column);

  GeneratedColumn<String> get defaultsJson => $composableBuilder(
    column: $table.defaultsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get setAtMs =>
      $composableBuilder(column: $table.setAtMs, builder: (column) => column);
}

class $$AgeProfilesTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $AgeProfilesTable,
          AgeProfile,
          $$AgeProfilesTableFilterComposer,
          $$AgeProfilesTableOrderingComposer,
          $$AgeProfilesTableAnnotationComposer,
          $$AgeProfilesTableCreateCompanionBuilder,
          $$AgeProfilesTableUpdateCompanionBuilder,
          (
            AgeProfile,
            BaseReferences<_$SgDatabase, $AgeProfilesTable, AgeProfile>,
          ),
          AgeProfile,
          PrefetchHooks Function()
        > {
  $$AgeProfilesTableTableManager(_$SgDatabase db, $AgeProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AgeProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AgeProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AgeProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> dateOfBirth = const Value.absent(),
                Value<String> ageBand = const Value.absent(),
                Value<String> defaultsJson = const Value.absent(),
                Value<int> setAtMs = const Value.absent(),
              }) => AgeProfilesCompanion(
                id: id,
                dateOfBirth: dateOfBirth,
                ageBand: ageBand,
                defaultsJson: defaultsJson,
                setAtMs: setAtMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String dateOfBirth,
                required String ageBand,
                required String defaultsJson,
                required int setAtMs,
              }) => AgeProfilesCompanion.insert(
                id: id,
                dateOfBirth: dateOfBirth,
                ageBand: ageBand,
                defaultsJson: defaultsJson,
                setAtMs: setAtMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AgeProfilesTable, AgeProfile>(table),
                  BaseReferences<_$SgDatabase, $AgeProfilesTable, AgeProfile>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AgeProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $AgeProfilesTable,
      AgeProfile,
      $$AgeProfilesTableFilterComposer,
      $$AgeProfilesTableOrderingComposer,
      $$AgeProfilesTableAnnotationComposer,
      $$AgeProfilesTableCreateCompanionBuilder,
      $$AgeProfilesTableUpdateCompanionBuilder,
      (AgeProfile, BaseReferences<_$SgDatabase, $AgeProfilesTable, AgeProfile>),
      AgeProfile,
      PrefetchHooks Function()
    >;
typedef $$ProfilesTableCreateCompanionBuilder = ProfilesCompanion Function({
  Value<int> id,
  required String displayName,
  required String bio,
  required String username,
  Value<Uint8List?> photo,
  required String nameVisibility,
  required String photoVisibility,
  required String bioVisibility,
  required String accentId,
  required String bannerId,
  required String linksJson,
  Value<String?> audioPath,
  Value<int?> audioDurationMs,
  required String audioVisibility,
  required int updatedAtMs,
});
typedef $$ProfilesTableUpdateCompanionBuilder = ProfilesCompanion Function({
  Value<int> id,
  Value<String> displayName,
  Value<String> bio,
  Value<String> username,
  Value<Uint8List?> photo,
  Value<String> nameVisibility,
  Value<String> photoVisibility,
  Value<String> bioVisibility,
  Value<String> accentId,
  Value<String> bannerId,
  Value<String> linksJson,
  Value<String?> audioPath,
  Value<int?> audioDurationMs,
  Value<String> audioVisibility,
  Value<int> updatedAtMs,
});

class $$ProfilesTableFilterComposer
    extends Composer<_$SgDatabase, $ProfilesTable> {
  $$ProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bio => $composableBuilder(
    column: $table.bio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get photo => $composableBuilder(
    column: $table.photo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameVisibility => $composableBuilder(
    column: $table.nameVisibility,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoVisibility => $composableBuilder(
    column: $table.photoVisibility,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bioVisibility => $composableBuilder(
    column: $table.bioVisibility,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accentId => $composableBuilder(
    column: $table.accentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bannerId => $composableBuilder(
    column: $table.bannerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get linksJson => $composableBuilder(
    column: $table.linksJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get audioPath => $composableBuilder(
    column: $table.audioPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get audioDurationMs => $composableBuilder(
    column: $table.audioDurationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get audioVisibility => $composableBuilder(
    column: $table.audioVisibility,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProfilesTableOrderingComposer
    extends Composer<_$SgDatabase, $ProfilesTable> {
  $$ProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bio => $composableBuilder(
    column: $table.bio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get photo => $composableBuilder(
    column: $table.photo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameVisibility => $composableBuilder(
    column: $table.nameVisibility,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoVisibility => $composableBuilder(
    column: $table.photoVisibility,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bioVisibility => $composableBuilder(
    column: $table.bioVisibility,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accentId => $composableBuilder(
    column: $table.accentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bannerId => $composableBuilder(
    column: $table.bannerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get linksJson => $composableBuilder(
    column: $table.linksJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get audioPath => $composableBuilder(
    column: $table.audioPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get audioDurationMs => $composableBuilder(
    column: $table.audioDurationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get audioVisibility => $composableBuilder(
    column: $table.audioVisibility,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProfilesTableAnnotationComposer
    extends Composer<_$SgDatabase, $ProfilesTable> {
  $$ProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bio =>
      $composableBuilder(column: $table.bio, builder: (column) => column);

  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<Uint8List> get photo =>
      $composableBuilder(column: $table.photo, builder: (column) => column);

  GeneratedColumn<String> get nameVisibility => $composableBuilder(
    column: $table.nameVisibility,
    builder: (column) => column,
  );

  GeneratedColumn<String> get photoVisibility => $composableBuilder(
    column: $table.photoVisibility,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bioVisibility => $composableBuilder(
    column: $table.bioVisibility,
    builder: (column) => column,
  );

  GeneratedColumn<String> get accentId =>
      $composableBuilder(column: $table.accentId, builder: (column) => column);

  GeneratedColumn<String> get bannerId =>
      $composableBuilder(column: $table.bannerId, builder: (column) => column);

  GeneratedColumn<String> get linksJson =>
      $composableBuilder(column: $table.linksJson, builder: (column) => column);

  GeneratedColumn<String> get audioPath =>
      $composableBuilder(column: $table.audioPath, builder: (column) => column);

  GeneratedColumn<int> get audioDurationMs => $composableBuilder(
    column: $table.audioDurationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get audioVisibility => $composableBuilder(
    column: $table.audioVisibility,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );
}

class $$ProfilesTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $ProfilesTable,
          Profile,
          $$ProfilesTableFilterComposer,
          $$ProfilesTableOrderingComposer,
          $$ProfilesTableAnnotationComposer,
          $$ProfilesTableCreateCompanionBuilder,
          $$ProfilesTableUpdateCompanionBuilder,
          (Profile, BaseReferences<_$SgDatabase, $ProfilesTable, Profile>),
          Profile,
          PrefetchHooks Function()
        > {
  $$ProfilesTableTableManager(_$SgDatabase db, $ProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> bio = const Value.absent(),
                Value<String> username = const Value.absent(),
                Value<Uint8List?> photo = const Value.absent(),
                Value<String> nameVisibility = const Value.absent(),
                Value<String> photoVisibility = const Value.absent(),
                Value<String> bioVisibility = const Value.absent(),
                Value<String> accentId = const Value.absent(),
                Value<String> bannerId = const Value.absent(),
                Value<String> linksJson = const Value.absent(),
                Value<String?> audioPath = const Value.absent(),
                Value<int?> audioDurationMs = const Value.absent(),
                Value<String> audioVisibility = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
              }) => ProfilesCompanion(
                id: id,
                displayName: displayName,
                bio: bio,
                username: username,
                photo: photo,
                nameVisibility: nameVisibility,
                photoVisibility: photoVisibility,
                bioVisibility: bioVisibility,
                accentId: accentId,
                bannerId: bannerId,
                linksJson: linksJson,
                audioPath: audioPath,
                audioDurationMs: audioDurationMs,
                audioVisibility: audioVisibility,
                updatedAtMs: updatedAtMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String displayName,
                required String bio,
                required String username,
                Value<Uint8List?> photo = const Value.absent(),
                required String nameVisibility,
                required String photoVisibility,
                required String bioVisibility,
                required String accentId,
                required String bannerId,
                required String linksJson,
                Value<String?> audioPath = const Value.absent(),
                Value<int?> audioDurationMs = const Value.absent(),
                required String audioVisibility,
                required int updatedAtMs,
              }) => ProfilesCompanion.insert(
                id: id,
                displayName: displayName,
                bio: bio,
                username: username,
                photo: photo,
                nameVisibility: nameVisibility,
                photoVisibility: photoVisibility,
                bioVisibility: bioVisibility,
                accentId: accentId,
                bannerId: bannerId,
                linksJson: linksJson,
                audioPath: audioPath,
                audioDurationMs: audioDurationMs,
                audioVisibility: audioVisibility,
                updatedAtMs: updatedAtMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProfilesTable, Profile>(table),
                  BaseReferences<_$SgDatabase, $ProfilesTable, Profile>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $ProfilesTable,
      Profile,
      $$ProfilesTableFilterComposer,
      $$ProfilesTableOrderingComposer,
      $$ProfilesTableAnnotationComposer,
      $$ProfilesTableCreateCompanionBuilder,
      $$ProfilesTableUpdateCompanionBuilder,
      (Profile, BaseReferences<_$SgDatabase, $ProfilesTable, Profile>),
      Profile,
      PrefetchHooks Function()
    >;
typedef $$StatusesTableCreateCompanionBuilder = StatusesCompanion Function({
  Value<int> id,
  required String statusText,
  required String emoji,
  Value<int?> endAtMs,
  required String audience,
  required String source,
  Value<String?> presetId,
  required int setAtMs,
  required int updatedAtMs,
});
typedef $$StatusesTableUpdateCompanionBuilder = StatusesCompanion Function({
  Value<int> id,
  Value<String> statusText,
  Value<String> emoji,
  Value<int?> endAtMs,
  Value<String> audience,
  Value<String> source,
  Value<String?> presetId,
  Value<int> setAtMs,
  Value<int> updatedAtMs,
});

class $$StatusesTableFilterComposer
    extends Composer<_$SgDatabase, $StatusesTable> {
  $$StatusesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get statusText => $composableBuilder(
    column: $table.statusText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get emoji => $composableBuilder(
    column: $table.emoji,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endAtMs => $composableBuilder(
    column: $table.endAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get audience => $composableBuilder(
    column: $table.audience,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get presetId => $composableBuilder(
    column: $table.presetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get setAtMs => $composableBuilder(
    column: $table.setAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StatusesTableOrderingComposer
    extends Composer<_$SgDatabase, $StatusesTable> {
  $$StatusesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get statusText => $composableBuilder(
    column: $table.statusText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get emoji => $composableBuilder(
    column: $table.emoji,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endAtMs => $composableBuilder(
    column: $table.endAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get audience => $composableBuilder(
    column: $table.audience,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get presetId => $composableBuilder(
    column: $table.presetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get setAtMs => $composableBuilder(
    column: $table.setAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StatusesTableAnnotationComposer
    extends Composer<_$SgDatabase, $StatusesTable> {
  $$StatusesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get statusText => $composableBuilder(
    column: $table.statusText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get emoji =>
      $composableBuilder(column: $table.emoji, builder: (column) => column);

  GeneratedColumn<int> get endAtMs =>
      $composableBuilder(column: $table.endAtMs, builder: (column) => column);

  GeneratedColumn<String> get audience =>
      $composableBuilder(column: $table.audience, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get presetId =>
      $composableBuilder(column: $table.presetId, builder: (column) => column);

  GeneratedColumn<int> get setAtMs =>
      $composableBuilder(column: $table.setAtMs, builder: (column) => column);

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );
}

class $$StatusesTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $StatusesTable,
          Statuse,
          $$StatusesTableFilterComposer,
          $$StatusesTableOrderingComposer,
          $$StatusesTableAnnotationComposer,
          $$StatusesTableCreateCompanionBuilder,
          $$StatusesTableUpdateCompanionBuilder,
          (Statuse, BaseReferences<_$SgDatabase, $StatusesTable, Statuse>),
          Statuse,
          PrefetchHooks Function()
        > {
  $$StatusesTableTableManager(_$SgDatabase db, $StatusesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StatusesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StatusesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StatusesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> statusText = const Value.absent(),
                Value<String> emoji = const Value.absent(),
                Value<int?> endAtMs = const Value.absent(),
                Value<String> audience = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> presetId = const Value.absent(),
                Value<int> setAtMs = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
              }) => StatusesCompanion(
                id: id,
                statusText: statusText,
                emoji: emoji,
                endAtMs: endAtMs,
                audience: audience,
                source: source,
                presetId: presetId,
                setAtMs: setAtMs,
                updatedAtMs: updatedAtMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String statusText,
                required String emoji,
                Value<int?> endAtMs = const Value.absent(),
                required String audience,
                required String source,
                Value<String?> presetId = const Value.absent(),
                required int setAtMs,
                required int updatedAtMs,
              }) => StatusesCompanion.insert(
                id: id,
                statusText: statusText,
                emoji: emoji,
                endAtMs: endAtMs,
                audience: audience,
                source: source,
                presetId: presetId,
                setAtMs: setAtMs,
                updatedAtMs: updatedAtMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StatusesTable, Statuse>(table),
                  BaseReferences<_$SgDatabase, $StatusesTable, Statuse>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StatusesTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $StatusesTable,
      Statuse,
      $$StatusesTableFilterComposer,
      $$StatusesTableOrderingComposer,
      $$StatusesTableAnnotationComposer,
      $$StatusesTableCreateCompanionBuilder,
      $$StatusesTableUpdateCompanionBuilder,
      (Statuse, BaseReferences<_$SgDatabase, $StatusesTable, Statuse>),
      Statuse,
      PrefetchHooks Function()
    >;
typedef $$RecoveryKeysTableCreateCompanionBuilder =
    RecoveryKeysCompanion Function({
      Value<int> id,
      required String phrase,
      required int createdAtMs,
    });
typedef $$RecoveryKeysTableUpdateCompanionBuilder =
    RecoveryKeysCompanion Function({
      Value<int> id,
      Value<String> phrase,
      Value<int> createdAtMs,
    });

class $$RecoveryKeysTableFilterComposer
    extends Composer<_$SgDatabase, $RecoveryKeysTable> {
  $$RecoveryKeysTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phrase => $composableBuilder(
    column: $table.phrase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RecoveryKeysTableOrderingComposer
    extends Composer<_$SgDatabase, $RecoveryKeysTable> {
  $$RecoveryKeysTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phrase => $composableBuilder(
    column: $table.phrase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RecoveryKeysTableAnnotationComposer
    extends Composer<_$SgDatabase, $RecoveryKeysTable> {
  $$RecoveryKeysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get phrase =>
      $composableBuilder(column: $table.phrase, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );
}

class $$RecoveryKeysTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $RecoveryKeysTable,
          RecoveryKey,
          $$RecoveryKeysTableFilterComposer,
          $$RecoveryKeysTableOrderingComposer,
          $$RecoveryKeysTableAnnotationComposer,
          $$RecoveryKeysTableCreateCompanionBuilder,
          $$RecoveryKeysTableUpdateCompanionBuilder,
          (
            RecoveryKey,
            BaseReferences<_$SgDatabase, $RecoveryKeysTable, RecoveryKey>,
          ),
          RecoveryKey,
          PrefetchHooks Function()
        > {
  $$RecoveryKeysTableTableManager(_$SgDatabase db, $RecoveryKeysTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecoveryKeysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecoveryKeysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecoveryKeysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> phrase = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
              }) => RecoveryKeysCompanion(
                id: id,
                phrase: phrase,
                createdAtMs: createdAtMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String phrase,
                required int createdAtMs,
              }) => RecoveryKeysCompanion.insert(
                id: id,
                phrase: phrase,
                createdAtMs: createdAtMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RecoveryKeysTable, RecoveryKey>(table),
                  BaseReferences<_$SgDatabase, $RecoveryKeysTable, RecoveryKey>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RecoveryKeysTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $RecoveryKeysTable,
      RecoveryKey,
      $$RecoveryKeysTableFilterComposer,
      $$RecoveryKeysTableOrderingComposer,
      $$RecoveryKeysTableAnnotationComposer,
      $$RecoveryKeysTableCreateCompanionBuilder,
      $$RecoveryKeysTableUpdateCompanionBuilder,
      (
        RecoveryKey,
        BaseReferences<_$SgDatabase, $RecoveryKeysTable, RecoveryKey>,
      ),
      RecoveryKey,
      PrefetchHooks Function()
    >;
typedef $$ContactsTableCreateCompanionBuilder = ContactsCompanion Function({
  required String username,
  required String displayName,
  required String source,
  required int addedAtMs,
  Value<String?> nickname,
  Value<String?> privateNote,
  Value<int> notesUpdatedAtMs,
  Value<bool?> showDelivered,
  Value<bool?> showRead,
  Value<int> rowid,
});
typedef $$ContactsTableUpdateCompanionBuilder = ContactsCompanion Function({
  Value<String> username,
  Value<String> displayName,
  Value<String> source,
  Value<int> addedAtMs,
  Value<String?> nickname,
  Value<String?> privateNote,
  Value<int> notesUpdatedAtMs,
  Value<bool?> showDelivered,
  Value<bool?> showRead,
  Value<int> rowid,
});

class $$ContactsTableFilterComposer
    extends Composer<_$SgDatabase, $ContactsTable> {
  $$ContactsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get addedAtMs => $composableBuilder(
    column: $table.addedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nickname => $composableBuilder(
    column: $table.nickname,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get privateNote => $composableBuilder(
    column: $table.privateNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get notesUpdatedAtMs => $composableBuilder(
    column: $table.notesUpdatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get showDelivered => $composableBuilder(
    column: $table.showDelivered,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get showRead => $composableBuilder(
    column: $table.showRead,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ContactsTableOrderingComposer
    extends Composer<_$SgDatabase, $ContactsTable> {
  $$ContactsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get addedAtMs => $composableBuilder(
    column: $table.addedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nickname => $composableBuilder(
    column: $table.nickname,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get privateNote => $composableBuilder(
    column: $table.privateNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get notesUpdatedAtMs => $composableBuilder(
    column: $table.notesUpdatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get showDelivered => $composableBuilder(
    column: $table.showDelivered,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get showRead => $composableBuilder(
    column: $table.showRead,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ContactsTableAnnotationComposer
    extends Composer<_$SgDatabase, $ContactsTable> {
  $$ContactsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get addedAtMs =>
      $composableBuilder(column: $table.addedAtMs, builder: (column) => column);

  GeneratedColumn<String> get nickname =>
      $composableBuilder(column: $table.nickname, builder: (column) => column);

  GeneratedColumn<String> get privateNote => $composableBuilder(
    column: $table.privateNote,
    builder: (column) => column,
  );

  GeneratedColumn<int> get notesUpdatedAtMs => $composableBuilder(
    column: $table.notesUpdatedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get showDelivered => $composableBuilder(
    column: $table.showDelivered,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get showRead =>
      $composableBuilder(column: $table.showRead, builder: (column) => column);
}

class $$ContactsTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $ContactsTable,
          Contact,
          $$ContactsTableFilterComposer,
          $$ContactsTableOrderingComposer,
          $$ContactsTableAnnotationComposer,
          $$ContactsTableCreateCompanionBuilder,
          $$ContactsTableUpdateCompanionBuilder,
          (Contact, BaseReferences<_$SgDatabase, $ContactsTable, Contact>),
          Contact,
          PrefetchHooks Function()
        > {
  $$ContactsTableTableManager(_$SgDatabase db, $ContactsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ContactsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ContactsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ContactsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> username = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> addedAtMs = const Value.absent(),
                Value<String?> nickname = const Value.absent(),
                Value<String?> privateNote = const Value.absent(),
                Value<int> notesUpdatedAtMs = const Value.absent(),
                Value<bool?> showDelivered = const Value.absent(),
                Value<bool?> showRead = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ContactsCompanion(
                username: username,
                displayName: displayName,
                source: source,
                addedAtMs: addedAtMs,
                nickname: nickname,
                privateNote: privateNote,
                notesUpdatedAtMs: notesUpdatedAtMs,
                showDelivered: showDelivered,
                showRead: showRead,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String username,
                required String displayName,
                required String source,
                required int addedAtMs,
                Value<String?> nickname = const Value.absent(),
                Value<String?> privateNote = const Value.absent(),
                Value<int> notesUpdatedAtMs = const Value.absent(),
                Value<bool?> showDelivered = const Value.absent(),
                Value<bool?> showRead = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ContactsCompanion.insert(
                username: username,
                displayName: displayName,
                source: source,
                addedAtMs: addedAtMs,
                nickname: nickname,
                privateNote: privateNote,
                notesUpdatedAtMs: notesUpdatedAtMs,
                showDelivered: showDelivered,
                showRead: showRead,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ContactsTable, Contact>(table),
                  BaseReferences<_$SgDatabase, $ContactsTable, Contact>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ContactsTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $ContactsTable,
      Contact,
      $$ContactsTableFilterComposer,
      $$ContactsTableOrderingComposer,
      $$ContactsTableAnnotationComposer,
      $$ContactsTableCreateCompanionBuilder,
      $$ContactsTableUpdateCompanionBuilder,
      (Contact, BaseReferences<_$SgDatabase, $ContactsTable, Contact>),
      Contact,
      PrefetchHooks Function()
    >;
typedef $$MessageSessionsTableCreateCompanionBuilder =
    MessageSessionsCompanion Function({
      required String peerUsername,
      required String peerDeviceId,
      required Uint8List sessionBlob,
      Value<Uint8List?> pendingHandshake,
      required int updatedAtMs,
      Value<int> rowid,
    });
typedef $$MessageSessionsTableUpdateCompanionBuilder =
    MessageSessionsCompanion Function({
      Value<String> peerUsername,
      Value<String> peerDeviceId,
      Value<Uint8List> sessionBlob,
      Value<Uint8List?> pendingHandshake,
      Value<int> updatedAtMs,
      Value<int> rowid,
    });

class $$MessageSessionsTableFilterComposer
    extends Composer<_$SgDatabase, $MessageSessionsTable> {
  $$MessageSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get peerUsername => $composableBuilder(
    column: $table.peerUsername,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get peerDeviceId => $composableBuilder(
    column: $table.peerDeviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get sessionBlob => $composableBuilder(
    column: $table.sessionBlob,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get pendingHandshake => $composableBuilder(
    column: $table.pendingHandshake,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MessageSessionsTableOrderingComposer
    extends Composer<_$SgDatabase, $MessageSessionsTable> {
  $$MessageSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get peerUsername => $composableBuilder(
    column: $table.peerUsername,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get peerDeviceId => $composableBuilder(
    column: $table.peerDeviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get sessionBlob => $composableBuilder(
    column: $table.sessionBlob,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get pendingHandshake => $composableBuilder(
    column: $table.pendingHandshake,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MessageSessionsTableAnnotationComposer
    extends Composer<_$SgDatabase, $MessageSessionsTable> {
  $$MessageSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get peerUsername => $composableBuilder(
    column: $table.peerUsername,
    builder: (column) => column,
  );

  GeneratedColumn<String> get peerDeviceId => $composableBuilder(
    column: $table.peerDeviceId,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get sessionBlob => $composableBuilder(
    column: $table.sessionBlob,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get pendingHandshake => $composableBuilder(
    column: $table.pendingHandshake,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );
}

class $$MessageSessionsTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $MessageSessionsTable,
          MessageSession,
          $$MessageSessionsTableFilterComposer,
          $$MessageSessionsTableOrderingComposer,
          $$MessageSessionsTableAnnotationComposer,
          $$MessageSessionsTableCreateCompanionBuilder,
          $$MessageSessionsTableUpdateCompanionBuilder,
          (
            MessageSession,
            BaseReferences<_$SgDatabase, $MessageSessionsTable, MessageSession>,
          ),
          MessageSession,
          PrefetchHooks Function()
        > {
  $$MessageSessionsTableTableManager(
    _$SgDatabase db,
    $MessageSessionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessageSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessageSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessageSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> peerUsername = const Value.absent(),
                Value<String> peerDeviceId = const Value.absent(),
                Value<Uint8List> sessionBlob = const Value.absent(),
                Value<Uint8List?> pendingHandshake = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessageSessionsCompanion(
                peerUsername: peerUsername,
                peerDeviceId: peerDeviceId,
                sessionBlob: sessionBlob,
                pendingHandshake: pendingHandshake,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String peerUsername,
                required String peerDeviceId,
                required Uint8List sessionBlob,
                Value<Uint8List?> pendingHandshake = const Value.absent(),
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => MessageSessionsCompanion.insert(
                peerUsername: peerUsername,
                peerDeviceId: peerDeviceId,
                sessionBlob: sessionBlob,
                pendingHandshake: pendingHandshake,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MessageSessionsTable, MessageSession>(table),
                  BaseReferences<
                    _$SgDatabase,
                    $MessageSessionsTable,
                    MessageSession
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MessageSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $MessageSessionsTable,
      MessageSession,
      $$MessageSessionsTableFilterComposer,
      $$MessageSessionsTableOrderingComposer,
      $$MessageSessionsTableAnnotationComposer,
      $$MessageSessionsTableCreateCompanionBuilder,
      $$MessageSessionsTableUpdateCompanionBuilder,
      (
        MessageSession,
        BaseReferences<_$SgDatabase, $MessageSessionsTable, MessageSession>,
      ),
      MessageSession,
      PrefetchHooks Function()
    >;
typedef $$ChatFoldersTableCreateCompanionBuilder =
    ChatFoldersCompanion Function({
      required String id,
      required String name,
      required String icon,
      required String color,
      Value<int> sortOrder,
      Value<String> autoRule,
      Value<String?> labelId,
      Value<String> spaceId,
      required int createdAtMs,
      required int updatedAtMs,
      Value<int> rowid,
    });
typedef $$ChatFoldersTableUpdateCompanionBuilder =
    ChatFoldersCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> icon,
      Value<String> color,
      Value<int> sortOrder,
      Value<String> autoRule,
      Value<String?> labelId,
      Value<String> spaceId,
      Value<int> createdAtMs,
      Value<int> updatedAtMs,
      Value<int> rowid,
    });

class $$ChatFoldersTableFilterComposer
    extends Composer<_$SgDatabase, $ChatFoldersTable> {
  $$ChatFoldersTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get autoRule => $composableBuilder(
    column: $table.autoRule,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get labelId => $composableBuilder(
    column: $table.labelId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get spaceId => $composableBuilder(
    column: $table.spaceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ChatFoldersTableOrderingComposer
    extends Composer<_$SgDatabase, $ChatFoldersTable> {
  $$ChatFoldersTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get autoRule => $composableBuilder(
    column: $table.autoRule,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get labelId => $composableBuilder(
    column: $table.labelId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get spaceId => $composableBuilder(
    column: $table.spaceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ChatFoldersTableAnnotationComposer
    extends Composer<_$SgDatabase, $ChatFoldersTable> {
  $$ChatFoldersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get autoRule =>
      $composableBuilder(column: $table.autoRule, builder: (column) => column);

  GeneratedColumn<String> get labelId =>
      $composableBuilder(column: $table.labelId, builder: (column) => column);

  GeneratedColumn<String> get spaceId =>
      $composableBuilder(column: $table.spaceId, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );
}

class $$ChatFoldersTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $ChatFoldersTable,
          ChatFolder,
          $$ChatFoldersTableFilterComposer,
          $$ChatFoldersTableOrderingComposer,
          $$ChatFoldersTableAnnotationComposer,
          $$ChatFoldersTableCreateCompanionBuilder,
          $$ChatFoldersTableUpdateCompanionBuilder,
          (
            ChatFolder,
            BaseReferences<_$SgDatabase, $ChatFoldersTable, ChatFolder>,
          ),
          ChatFolder,
          PrefetchHooks Function()
        > {
  $$ChatFoldersTableTableManager(_$SgDatabase db, $ChatFoldersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChatFoldersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChatFoldersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChatFoldersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> icon = const Value.absent(),
                Value<String> color = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String> autoRule = const Value.absent(),
                Value<String?> labelId = const Value.absent(),
                Value<String> spaceId = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChatFoldersCompanion(
                id: id,
                name: name,
                icon: icon,
                color: color,
                sortOrder: sortOrder,
                autoRule: autoRule,
                labelId: labelId,
                spaceId: spaceId,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String icon,
                required String color,
                Value<int> sortOrder = const Value.absent(),
                Value<String> autoRule = const Value.absent(),
                Value<String?> labelId = const Value.absent(),
                Value<String> spaceId = const Value.absent(),
                required int createdAtMs,
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => ChatFoldersCompanion.insert(
                id: id,
                name: name,
                icon: icon,
                color: color,
                sortOrder: sortOrder,
                autoRule: autoRule,
                labelId: labelId,
                spaceId: spaceId,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChatFoldersTable, ChatFolder>(table),
                  BaseReferences<_$SgDatabase, $ChatFoldersTable, ChatFolder>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ChatFoldersTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $ChatFoldersTable,
      ChatFolder,
      $$ChatFoldersTableFilterComposer,
      $$ChatFoldersTableOrderingComposer,
      $$ChatFoldersTableAnnotationComposer,
      $$ChatFoldersTableCreateCompanionBuilder,
      $$ChatFoldersTableUpdateCompanionBuilder,
      (ChatFolder, BaseReferences<_$SgDatabase, $ChatFoldersTable, ChatFolder>),
      ChatFolder,
      PrefetchHooks Function()
    >;
typedef $$SpacePrefsTableCreateCompanionBuilder = SpacePrefsCompanion Function({
  required String spaceId,
  required String density,
  required int updatedAtMs,
  Value<int> rowid,
});
typedef $$SpacePrefsTableUpdateCompanionBuilder = SpacePrefsCompanion Function({
  Value<String> spaceId,
  Value<String> density,
  Value<int> updatedAtMs,
  Value<int> rowid,
});

class $$SpacePrefsTableFilterComposer
    extends Composer<_$SgDatabase, $SpacePrefsTable> {
  $$SpacePrefsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get spaceId => $composableBuilder(
    column: $table.spaceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get density => $composableBuilder(
    column: $table.density,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SpacePrefsTableOrderingComposer
    extends Composer<_$SgDatabase, $SpacePrefsTable> {
  $$SpacePrefsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get spaceId => $composableBuilder(
    column: $table.spaceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get density => $composableBuilder(
    column: $table.density,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SpacePrefsTableAnnotationComposer
    extends Composer<_$SgDatabase, $SpacePrefsTable> {
  $$SpacePrefsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get spaceId =>
      $composableBuilder(column: $table.spaceId, builder: (column) => column);

  GeneratedColumn<String> get density =>
      $composableBuilder(column: $table.density, builder: (column) => column);

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );
}

class $$SpacePrefsTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $SpacePrefsTable,
          SpacePref,
          $$SpacePrefsTableFilterComposer,
          $$SpacePrefsTableOrderingComposer,
          $$SpacePrefsTableAnnotationComposer,
          $$SpacePrefsTableCreateCompanionBuilder,
          $$SpacePrefsTableUpdateCompanionBuilder,
          (
            SpacePref,
            BaseReferences<_$SgDatabase, $SpacePrefsTable, SpacePref>,
          ),
          SpacePref,
          PrefetchHooks Function()
        > {
  $$SpacePrefsTableTableManager(_$SgDatabase db, $SpacePrefsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SpacePrefsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SpacePrefsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SpacePrefsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> spaceId = const Value.absent(),
                Value<String> density = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SpacePrefsCompanion(
                spaceId: spaceId,
                density: density,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String spaceId,
                required String density,
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => SpacePrefsCompanion.insert(
                spaceId: spaceId,
                density: density,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SpacePrefsTable, SpacePref>(table),
                  BaseReferences<_$SgDatabase, $SpacePrefsTable, SpacePref>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SpacePrefsTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $SpacePrefsTable,
      SpacePref,
      $$SpacePrefsTableFilterComposer,
      $$SpacePrefsTableOrderingComposer,
      $$SpacePrefsTableAnnotationComposer,
      $$SpacePrefsTableCreateCompanionBuilder,
      $$SpacePrefsTableUpdateCompanionBuilder,
      (SpacePref, BaseReferences<_$SgDatabase, $SpacePrefsTable, SpacePref>),
      SpacePref,
      PrefetchHooks Function()
    >;
typedef $$LinkPreviewsTableCreateCompanionBuilder =
    LinkPreviewsCompanion Function({
      required String url,
      required String title,
      required String description,
      required String site,
      Value<bool> unsafe,
      required int fetchedAtMs,
      Value<int> rowid,
    });
typedef $$LinkPreviewsTableUpdateCompanionBuilder =
    LinkPreviewsCompanion Function({
      Value<String> url,
      Value<String> title,
      Value<String> description,
      Value<String> site,
      Value<bool> unsafe,
      Value<int> fetchedAtMs,
      Value<int> rowid,
    });

class $$LinkPreviewsTableFilterComposer
    extends Composer<_$SgDatabase, $LinkPreviewsTable> {
  $$LinkPreviewsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get site => $composableBuilder(
    column: $table.site,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get unsafe => $composableBuilder(
    column: $table.unsafe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fetchedAtMs => $composableBuilder(
    column: $table.fetchedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LinkPreviewsTableOrderingComposer
    extends Composer<_$SgDatabase, $LinkPreviewsTable> {
  $$LinkPreviewsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get site => $composableBuilder(
    column: $table.site,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get unsafe => $composableBuilder(
    column: $table.unsafe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fetchedAtMs => $composableBuilder(
    column: $table.fetchedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LinkPreviewsTableAnnotationComposer
    extends Composer<_$SgDatabase, $LinkPreviewsTable> {
  $$LinkPreviewsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get site =>
      $composableBuilder(column: $table.site, builder: (column) => column);

  GeneratedColumn<bool> get unsafe =>
      $composableBuilder(column: $table.unsafe, builder: (column) => column);

  GeneratedColumn<int> get fetchedAtMs => $composableBuilder(
    column: $table.fetchedAtMs,
    builder: (column) => column,
  );
}

class $$LinkPreviewsTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $LinkPreviewsTable,
          LinkPreview,
          $$LinkPreviewsTableFilterComposer,
          $$LinkPreviewsTableOrderingComposer,
          $$LinkPreviewsTableAnnotationComposer,
          $$LinkPreviewsTableCreateCompanionBuilder,
          $$LinkPreviewsTableUpdateCompanionBuilder,
          (
            LinkPreview,
            BaseReferences<_$SgDatabase, $LinkPreviewsTable, LinkPreview>,
          ),
          LinkPreview,
          PrefetchHooks Function()
        > {
  $$LinkPreviewsTableTableManager(_$SgDatabase db, $LinkPreviewsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LinkPreviewsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LinkPreviewsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LinkPreviewsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> url = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> site = const Value.absent(),
                Value<bool> unsafe = const Value.absent(),
                Value<int> fetchedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LinkPreviewsCompanion(
                url: url,
                title: title,
                description: description,
                site: site,
                unsafe: unsafe,
                fetchedAtMs: fetchedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String url,
                required String title,
                required String description,
                required String site,
                Value<bool> unsafe = const Value.absent(),
                required int fetchedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => LinkPreviewsCompanion.insert(
                url: url,
                title: title,
                description: description,
                site: site,
                unsafe: unsafe,
                fetchedAtMs: fetchedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LinkPreviewsTable, LinkPreview>(table),
                  BaseReferences<_$SgDatabase, $LinkPreviewsTable, LinkPreview>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LinkPreviewsTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $LinkPreviewsTable,
      LinkPreview,
      $$LinkPreviewsTableFilterComposer,
      $$LinkPreviewsTableOrderingComposer,
      $$LinkPreviewsTableAnnotationComposer,
      $$LinkPreviewsTableCreateCompanionBuilder,
      $$LinkPreviewsTableUpdateCompanionBuilder,
      (
        LinkPreview,
        BaseReferences<_$SgDatabase, $LinkPreviewsTable, LinkPreview>,
      ),
      LinkPreview,
      PrefetchHooks Function()
    >;
typedef $$RecentSearchesTableCreateCompanionBuilder =
    RecentSearchesCompanion Function({
      required String query,
      required int searchedAtMs,
      Value<int> rowid,
    });
typedef $$RecentSearchesTableUpdateCompanionBuilder =
    RecentSearchesCompanion Function({
      Value<String> query,
      Value<int> searchedAtMs,
      Value<int> rowid,
    });

class $$RecentSearchesTableFilterComposer
    extends Composer<_$SgDatabase, $RecentSearchesTable> {
  $$RecentSearchesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get query => $composableBuilder(
    column: $table.query,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get searchedAtMs => $composableBuilder(
    column: $table.searchedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RecentSearchesTableOrderingComposer
    extends Composer<_$SgDatabase, $RecentSearchesTable> {
  $$RecentSearchesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get query => $composableBuilder(
    column: $table.query,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get searchedAtMs => $composableBuilder(
    column: $table.searchedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RecentSearchesTableAnnotationComposer
    extends Composer<_$SgDatabase, $RecentSearchesTable> {
  $$RecentSearchesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get query =>
      $composableBuilder(column: $table.query, builder: (column) => column);

  GeneratedColumn<int> get searchedAtMs => $composableBuilder(
    column: $table.searchedAtMs,
    builder: (column) => column,
  );
}

class $$RecentSearchesTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $RecentSearchesTable,
          RecentSearche,
          $$RecentSearchesTableFilterComposer,
          $$RecentSearchesTableOrderingComposer,
          $$RecentSearchesTableAnnotationComposer,
          $$RecentSearchesTableCreateCompanionBuilder,
          $$RecentSearchesTableUpdateCompanionBuilder,
          (
            RecentSearche,
            BaseReferences<_$SgDatabase, $RecentSearchesTable, RecentSearche>,
          ),
          RecentSearche,
          PrefetchHooks Function()
        > {
  $$RecentSearchesTableTableManager(_$SgDatabase db, $RecentSearchesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecentSearchesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecentSearchesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecentSearchesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> query = const Value.absent(),
                Value<int> searchedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecentSearchesCompanion(
                query: query,
                searchedAtMs: searchedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String query,
                required int searchedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => RecentSearchesCompanion.insert(
                query: query,
                searchedAtMs: searchedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RecentSearchesTable, RecentSearche>(table),
                  BaseReferences<
                    _$SgDatabase,
                    $RecentSearchesTable,
                    RecentSearche
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RecentSearchesTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $RecentSearchesTable,
      RecentSearche,
      $$RecentSearchesTableFilterComposer,
      $$RecentSearchesTableOrderingComposer,
      $$RecentSearchesTableAnnotationComposer,
      $$RecentSearchesTableCreateCompanionBuilder,
      $$RecentSearchesTableUpdateCompanionBuilder,
      (
        RecentSearche,
        BaseReferences<_$SgDatabase, $RecentSearchesTable, RecentSearche>,
      ),
      RecentSearche,
      PrefetchHooks Function()
    >;
typedef $$SettingOverridesTableCreateCompanionBuilder =
    SettingOverridesCompanion Function({
      required String scope,
      required String targetId,
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$SettingOverridesTableUpdateCompanionBuilder =
    SettingOverridesCompanion Function({
      Value<String> scope,
      Value<String> targetId,
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$SettingOverridesTableFilterComposer
    extends Composer<_$SgDatabase, $SettingOverridesTable> {
  $$SettingOverridesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingOverridesTableOrderingComposer
    extends Composer<_$SgDatabase, $SettingOverridesTable> {
  $$SettingOverridesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingOverridesTableAnnotationComposer
    extends Composer<_$SgDatabase, $SettingOverridesTable> {
  $$SettingOverridesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingOverridesTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $SettingOverridesTable,
          SettingOverride,
          $$SettingOverridesTableFilterComposer,
          $$SettingOverridesTableOrderingComposer,
          $$SettingOverridesTableAnnotationComposer,
          $$SettingOverridesTableCreateCompanionBuilder,
          $$SettingOverridesTableUpdateCompanionBuilder,
          (
            SettingOverride,
            BaseReferences<
              _$SgDatabase,
              $SettingOverridesTable,
              SettingOverride
            >,
          ),
          SettingOverride,
          PrefetchHooks Function()
        > {
  $$SettingOverridesTableTableManager(
    _$SgDatabase db,
    $SettingOverridesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingOverridesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingOverridesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingOverridesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> scope = const Value.absent(),
                Value<String> targetId = const Value.absent(),
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettingOverridesCompanion(
                scope: scope,
                targetId: targetId,
                key: key,
                value: value,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scope,
                required String targetId,
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => SettingOverridesCompanion.insert(
                scope: scope,
                targetId: targetId,
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingOverridesTable, SettingOverride>(table),
                  BaseReferences<
                    _$SgDatabase,
                    $SettingOverridesTable,
                    SettingOverride
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingOverridesTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $SettingOverridesTable,
      SettingOverride,
      $$SettingOverridesTableFilterComposer,
      $$SettingOverridesTableOrderingComposer,
      $$SettingOverridesTableAnnotationComposer,
      $$SettingOverridesTableCreateCompanionBuilder,
      $$SettingOverridesTableUpdateCompanionBuilder,
      (
        SettingOverride,
        BaseReferences<_$SgDatabase, $SettingOverridesTable, SettingOverride>,
      ),
      SettingOverride,
      PrefetchHooks Function()
    >;
typedef $$ScheduledMessagesTableCreateCompanionBuilder =
    ScheduledMessagesCompanion Function({
      required String id,
      required String chatId,
      required String body,
      required Uint8List payload,
      required int releaseAtMs,
      Value<int> tzOffsetMin,
      Value<bool> capsule,
      Value<int?> opensAtMs,
      Value<String?> serverId,
      required String state,
      required int createdAtMs,
      Value<int> rowid,
    });
typedef $$ScheduledMessagesTableUpdateCompanionBuilder =
    ScheduledMessagesCompanion Function({
      Value<String> id,
      Value<String> chatId,
      Value<String> body,
      Value<Uint8List> payload,
      Value<int> releaseAtMs,
      Value<int> tzOffsetMin,
      Value<bool> capsule,
      Value<int?> opensAtMs,
      Value<String?> serverId,
      Value<String> state,
      Value<int> createdAtMs,
      Value<int> rowid,
    });

class $$ScheduledMessagesTableFilterComposer
    extends Composer<_$SgDatabase, $ScheduledMessagesTable> {
  $$ScheduledMessagesTableFilterComposer({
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

  ColumnFilters<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get releaseAtMs => $composableBuilder(
    column: $table.releaseAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tzOffsetMin => $composableBuilder(
    column: $table.tzOffsetMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get capsule => $composableBuilder(
    column: $table.capsule,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get opensAtMs => $composableBuilder(
    column: $table.opensAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ScheduledMessagesTableOrderingComposer
    extends Composer<_$SgDatabase, $ScheduledMessagesTable> {
  $$ScheduledMessagesTableOrderingComposer({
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

  ColumnOrderings<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get releaseAtMs => $composableBuilder(
    column: $table.releaseAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tzOffsetMin => $composableBuilder(
    column: $table.tzOffsetMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get capsule => $composableBuilder(
    column: $table.capsule,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get opensAtMs => $composableBuilder(
    column: $table.opensAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ScheduledMessagesTableAnnotationComposer
    extends Composer<_$SgDatabase, $ScheduledMessagesTable> {
  $$ScheduledMessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get chatId =>
      $composableBuilder(column: $table.chatId, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<Uint8List> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<int> get releaseAtMs => $composableBuilder(
    column: $table.releaseAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get tzOffsetMin => $composableBuilder(
    column: $table.tzOffsetMin,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get capsule =>
      $composableBuilder(column: $table.capsule, builder: (column) => column);

  GeneratedColumn<int> get opensAtMs =>
      $composableBuilder(column: $table.opensAtMs, builder: (column) => column);

  GeneratedColumn<String> get serverId =>
      $composableBuilder(column: $table.serverId, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );
}

class $$ScheduledMessagesTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $ScheduledMessagesTable,
          ScheduledMessage,
          $$ScheduledMessagesTableFilterComposer,
          $$ScheduledMessagesTableOrderingComposer,
          $$ScheduledMessagesTableAnnotationComposer,
          $$ScheduledMessagesTableCreateCompanionBuilder,
          $$ScheduledMessagesTableUpdateCompanionBuilder,
          (
            ScheduledMessage,
            BaseReferences<
              _$SgDatabase,
              $ScheduledMessagesTable,
              ScheduledMessage
            >,
          ),
          ScheduledMessage,
          PrefetchHooks Function()
        > {
  $$ScheduledMessagesTableTableManager(
    _$SgDatabase db,
    $ScheduledMessagesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScheduledMessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScheduledMessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScheduledMessagesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> chatId = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<Uint8List> payload = const Value.absent(),
                Value<int> releaseAtMs = const Value.absent(),
                Value<int> tzOffsetMin = const Value.absent(),
                Value<bool> capsule = const Value.absent(),
                Value<int?> opensAtMs = const Value.absent(),
                Value<String?> serverId = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduledMessagesCompanion(
                id: id,
                chatId: chatId,
                body: body,
                payload: payload,
                releaseAtMs: releaseAtMs,
                tzOffsetMin: tzOffsetMin,
                capsule: capsule,
                opensAtMs: opensAtMs,
                serverId: serverId,
                state: state,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String chatId,
                required String body,
                required Uint8List payload,
                required int releaseAtMs,
                Value<int> tzOffsetMin = const Value.absent(),
                Value<bool> capsule = const Value.absent(),
                Value<int?> opensAtMs = const Value.absent(),
                Value<String?> serverId = const Value.absent(),
                required String state,
                required int createdAtMs,
                Value<int> rowid = const Value.absent(),
              }) => ScheduledMessagesCompanion.insert(
                id: id,
                chatId: chatId,
                body: body,
                payload: payload,
                releaseAtMs: releaseAtMs,
                tzOffsetMin: tzOffsetMin,
                capsule: capsule,
                opensAtMs: opensAtMs,
                serverId: serverId,
                state: state,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ScheduledMessagesTable, ScheduledMessage>(table),
                  BaseReferences<
                    _$SgDatabase,
                    $ScheduledMessagesTable,
                    ScheduledMessage
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ScheduledMessagesTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $ScheduledMessagesTable,
      ScheduledMessage,
      $$ScheduledMessagesTableFilterComposer,
      $$ScheduledMessagesTableOrderingComposer,
      $$ScheduledMessagesTableAnnotationComposer,
      $$ScheduledMessagesTableCreateCompanionBuilder,
      $$ScheduledMessagesTableUpdateCompanionBuilder,
      (
        ScheduledMessage,
        BaseReferences<_$SgDatabase, $ScheduledMessagesTable, ScheduledMessage>,
      ),
      ScheduledMessage,
      PrefetchHooks Function()
    >;
typedef $$MessageRemindersTableCreateCompanionBuilder =
    MessageRemindersCompanion Function({
      required String id,
      required String messageId,
      required String chatId,
      Value<String> preview,
      required int remindAtMs,
      required String state,
      required int createdAtMs,
      required int updatedAtMs,
      Value<int> rowid,
    });
typedef $$MessageRemindersTableUpdateCompanionBuilder =
    MessageRemindersCompanion Function({
      Value<String> id,
      Value<String> messageId,
      Value<String> chatId,
      Value<String> preview,
      Value<int> remindAtMs,
      Value<String> state,
      Value<int> createdAtMs,
      Value<int> updatedAtMs,
      Value<int> rowid,
    });

class $$MessageRemindersTableFilterComposer
    extends Composer<_$SgDatabase, $MessageRemindersTable> {
  $$MessageRemindersTableFilterComposer({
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

  ColumnFilters<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get preview => $composableBuilder(
    column: $table.preview,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remindAtMs => $composableBuilder(
    column: $table.remindAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MessageRemindersTableOrderingComposer
    extends Composer<_$SgDatabase, $MessageRemindersTable> {
  $$MessageRemindersTableOrderingComposer({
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

  ColumnOrderings<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get preview => $composableBuilder(
    column: $table.preview,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remindAtMs => $composableBuilder(
    column: $table.remindAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MessageRemindersTableAnnotationComposer
    extends Composer<_$SgDatabase, $MessageRemindersTable> {
  $$MessageRemindersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get messageId =>
      $composableBuilder(column: $table.messageId, builder: (column) => column);

  GeneratedColumn<String> get chatId =>
      $composableBuilder(column: $table.chatId, builder: (column) => column);

  GeneratedColumn<String> get preview =>
      $composableBuilder(column: $table.preview, builder: (column) => column);

  GeneratedColumn<int> get remindAtMs => $composableBuilder(
    column: $table.remindAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );
}

class $$MessageRemindersTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $MessageRemindersTable,
          MessageReminder,
          $$MessageRemindersTableFilterComposer,
          $$MessageRemindersTableOrderingComposer,
          $$MessageRemindersTableAnnotationComposer,
          $$MessageRemindersTableCreateCompanionBuilder,
          $$MessageRemindersTableUpdateCompanionBuilder,
          (
            MessageReminder,
            BaseReferences<
              _$SgDatabase,
              $MessageRemindersTable,
              MessageReminder
            >,
          ),
          MessageReminder,
          PrefetchHooks Function()
        > {
  $$MessageRemindersTableTableManager(
    _$SgDatabase db,
    $MessageRemindersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessageRemindersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessageRemindersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessageRemindersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> messageId = const Value.absent(),
                Value<String> chatId = const Value.absent(),
                Value<String> preview = const Value.absent(),
                Value<int> remindAtMs = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessageRemindersCompanion(
                id: id,
                messageId: messageId,
                chatId: chatId,
                preview: preview,
                remindAtMs: remindAtMs,
                state: state,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String messageId,
                required String chatId,
                Value<String> preview = const Value.absent(),
                required int remindAtMs,
                required String state,
                required int createdAtMs,
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => MessageRemindersCompanion.insert(
                id: id,
                messageId: messageId,
                chatId: chatId,
                preview: preview,
                remindAtMs: remindAtMs,
                state: state,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MessageRemindersTable, MessageReminder>(table),
                  BaseReferences<
                    _$SgDatabase,
                    $MessageRemindersTable,
                    MessageReminder
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MessageRemindersTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $MessageRemindersTable,
      MessageReminder,
      $$MessageRemindersTableFilterComposer,
      $$MessageRemindersTableOrderingComposer,
      $$MessageRemindersTableAnnotationComposer,
      $$MessageRemindersTableCreateCompanionBuilder,
      $$MessageRemindersTableUpdateCompanionBuilder,
      (
        MessageReminder,
        BaseReferences<_$SgDatabase, $MessageRemindersTable, MessageReminder>,
      ),
      MessageReminder,
      PrefetchHooks Function()
    >;
typedef $$MessageReceiptsTableCreateCompanionBuilder =
    MessageReceiptsCompanion Function({
      required String messageId,
      required String memberId,
      Value<int?> deliveredAtMs,
      Value<int?> readAtMs,
      Value<int> rowid,
    });
typedef $$MessageReceiptsTableUpdateCompanionBuilder =
    MessageReceiptsCompanion Function({
      Value<String> messageId,
      Value<String> memberId,
      Value<int?> deliveredAtMs,
      Value<int?> readAtMs,
      Value<int> rowid,
    });

class $$MessageReceiptsTableFilterComposer
    extends Composer<_$SgDatabase, $MessageReceiptsTable> {
  $$MessageReceiptsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deliveredAtMs => $composableBuilder(
    column: $table.deliveredAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get readAtMs => $composableBuilder(
    column: $table.readAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MessageReceiptsTableOrderingComposer
    extends Composer<_$SgDatabase, $MessageReceiptsTable> {
  $$MessageReceiptsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deliveredAtMs => $composableBuilder(
    column: $table.deliveredAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get readAtMs => $composableBuilder(
    column: $table.readAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MessageReceiptsTableAnnotationComposer
    extends Composer<_$SgDatabase, $MessageReceiptsTable> {
  $$MessageReceiptsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get messageId =>
      $composableBuilder(column: $table.messageId, builder: (column) => column);

  GeneratedColumn<String> get memberId =>
      $composableBuilder(column: $table.memberId, builder: (column) => column);

  GeneratedColumn<int> get deliveredAtMs => $composableBuilder(
    column: $table.deliveredAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get readAtMs =>
      $composableBuilder(column: $table.readAtMs, builder: (column) => column);
}

class $$MessageReceiptsTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $MessageReceiptsTable,
          MessageReceipt,
          $$MessageReceiptsTableFilterComposer,
          $$MessageReceiptsTableOrderingComposer,
          $$MessageReceiptsTableAnnotationComposer,
          $$MessageReceiptsTableCreateCompanionBuilder,
          $$MessageReceiptsTableUpdateCompanionBuilder,
          (
            MessageReceipt,
            BaseReferences<_$SgDatabase, $MessageReceiptsTable, MessageReceipt>,
          ),
          MessageReceipt,
          PrefetchHooks Function()
        > {
  $$MessageReceiptsTableTableManager(
    _$SgDatabase db,
    $MessageReceiptsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessageReceiptsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessageReceiptsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessageReceiptsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> messageId = const Value.absent(),
                Value<String> memberId = const Value.absent(),
                Value<int?> deliveredAtMs = const Value.absent(),
                Value<int?> readAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessageReceiptsCompanion(
                messageId: messageId,
                memberId: memberId,
                deliveredAtMs: deliveredAtMs,
                readAtMs: readAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String messageId,
                required String memberId,
                Value<int?> deliveredAtMs = const Value.absent(),
                Value<int?> readAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessageReceiptsCompanion.insert(
                messageId: messageId,
                memberId: memberId,
                deliveredAtMs: deliveredAtMs,
                readAtMs: readAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MessageReceiptsTable, MessageReceipt>(table),
                  BaseReferences<
                    _$SgDatabase,
                    $MessageReceiptsTable,
                    MessageReceipt
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MessageReceiptsTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $MessageReceiptsTable,
      MessageReceipt,
      $$MessageReceiptsTableFilterComposer,
      $$MessageReceiptsTableOrderingComposer,
      $$MessageReceiptsTableAnnotationComposer,
      $$MessageReceiptsTableCreateCompanionBuilder,
      $$MessageReceiptsTableUpdateCompanionBuilder,
      (
        MessageReceipt,
        BaseReferences<_$SgDatabase, $MessageReceiptsTable, MessageReceipt>,
      ),
      MessageReceipt,
      PrefetchHooks Function()
    >;
typedef $$ChatLabelsTableCreateCompanionBuilder = ChatLabelsCompanion Function({
  required String id,
  required String name,
  required String color,
  required int createdAtMs,
  Value<int> rowid,
});
typedef $$ChatLabelsTableUpdateCompanionBuilder = ChatLabelsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> color,
  Value<int> createdAtMs,
  Value<int> rowid,
});

final class $$ChatLabelsTableReferences
    extends BaseReferences<_$SgDatabase, $ChatLabelsTable, ChatLabel> {
  $$ChatLabelsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ChatLabelLinksTable, List<ChatLabelLink>>
  _chatLabelLinksRefsTable(_$SgDatabase db) => MultiTypedResultKey.fromTable(
    db.chatLabelLinks,
    aliasName: 'chat_labels__id__chat_label_links__label_id',
  );

  $$ChatLabelLinksTableProcessedTableManager get chatLabelLinksRefs {
    final manager = $$ChatLabelLinksTableTableManager(
      $_db,
      $_db.chatLabelLinks,
    ).filter((f) => f.labelId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_chatLabelLinksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ChatLabelsTableFilterComposer
    extends Composer<_$SgDatabase, $ChatLabelsTable> {
  $$ChatLabelsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> chatLabelLinksRefs(
    Expression<bool> Function($$ChatLabelLinksTableFilterComposer f) f,
  ) {
    final $$ChatLabelLinksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chatLabelLinks,
      getReferencedColumn: (t) => t.labelId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatLabelLinksTableFilterComposer(
            $db: $db,
            $table: $db.chatLabelLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ChatLabelsTableOrderingComposer
    extends Composer<_$SgDatabase, $ChatLabelsTable> {
  $$ChatLabelsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ChatLabelsTableAnnotationComposer
    extends Composer<_$SgDatabase, $ChatLabelsTable> {
  $$ChatLabelsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  Expression<T> chatLabelLinksRefs<T extends Object>(
    Expression<T> Function($$ChatLabelLinksTableAnnotationComposer a) f,
  ) {
    final $$ChatLabelLinksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chatLabelLinks,
      getReferencedColumn: (t) => t.labelId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatLabelLinksTableAnnotationComposer(
            $db: $db,
            $table: $db.chatLabelLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ChatLabelsTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $ChatLabelsTable,
          ChatLabel,
          $$ChatLabelsTableFilterComposer,
          $$ChatLabelsTableOrderingComposer,
          $$ChatLabelsTableAnnotationComposer,
          $$ChatLabelsTableCreateCompanionBuilder,
          $$ChatLabelsTableUpdateCompanionBuilder,
          (ChatLabel, $$ChatLabelsTableReferences),
          ChatLabel,
          PrefetchHooks Function({bool chatLabelLinksRefs})
        > {
  $$ChatLabelsTableTableManager(_$SgDatabase db, $ChatLabelsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChatLabelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChatLabelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChatLabelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> color = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChatLabelsCompanion(
                id: id,
                name: name,
                color: color,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String color,
                required int createdAtMs,
                Value<int> rowid = const Value.absent(),
              }) => ChatLabelsCompanion.insert(
                id: id,
                name: name,
                color: color,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChatLabelsTable, ChatLabel>(table),
                  $$ChatLabelsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({chatLabelLinksRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (chatLabelLinksRefs) db.chatLabelLinks,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (chatLabelLinksRefs)
                    await $_getPrefetchedDataByColumns<
                      ChatLabel,
                      $ChatLabelsTable,
                      ChatLabelLink,
                      $ChatLabelLinksTable
                    >(
                      currentTable: table,
                      referencedTable: $$ChatLabelsTableReferences
                          ._chatLabelLinksRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ChatLabelsTableReferences(
                            db,
                            table,
                            p0,
                          ).chatLabelLinksRefs,
                      currentColumn: 'id',
                      referencedColumn: 'label_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ChatLabelsTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $ChatLabelsTable,
      ChatLabel,
      $$ChatLabelsTableFilterComposer,
      $$ChatLabelsTableOrderingComposer,
      $$ChatLabelsTableAnnotationComposer,
      $$ChatLabelsTableCreateCompanionBuilder,
      $$ChatLabelsTableUpdateCompanionBuilder,
      (ChatLabel, $$ChatLabelsTableReferences),
      ChatLabel,
      PrefetchHooks Function({bool chatLabelLinksRefs})
    >;
typedef $$ChatLabelLinksTableCreateCompanionBuilder =
    ChatLabelLinksCompanion Function({
      required String labelId,
      required String chatId,
      Value<int> rowid,
    });
typedef $$ChatLabelLinksTableUpdateCompanionBuilder =
    ChatLabelLinksCompanion Function({
      Value<String> labelId,
      Value<String> chatId,
      Value<int> rowid,
    });

final class $$ChatLabelLinksTableReferences
    extends BaseReferences<_$SgDatabase, $ChatLabelLinksTable, ChatLabelLink> {
  $$ChatLabelLinksTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ChatLabelsTable _labelIdTable(_$SgDatabase db) =>
      db.chatLabels.createAlias('chat_label_links__label_id__chat_labels__id');

  $$ChatLabelsTableProcessedTableManager get labelId {
    final $_column = $_itemColumn<String>('label_id')!;

    final manager = $$ChatLabelsTableTableManager(
      $_db,
      $_db.chatLabels,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_labelIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ChatsTable _chatIdTable(_$SgDatabase db) =>
      db.chats.createAlias('chat_label_links__chat_id__chats__id');

  $$ChatsTableProcessedTableManager get chatId {
    final $_column = $_itemColumn<String>('chat_id')!;

    final manager = $$ChatsTableTableManager(
      $_db,
      $_db.chats,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_chatIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ChatLabelLinksTableFilterComposer
    extends Composer<_$SgDatabase, $ChatLabelLinksTable> {
  $$ChatLabelLinksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ChatLabelsTableFilterComposer get labelId {
    final $$ChatLabelsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.labelId,
      referencedTable: $db.chatLabels,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatLabelsTableFilterComposer(
            $db: $db,
            $table: $db.chatLabels,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ChatsTableFilterComposer get chatId {
    final $$ChatsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.chatId,
      referencedTable: $db.chats,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatsTableFilterComposer(
            $db: $db,
            $table: $db.chats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChatLabelLinksTableOrderingComposer
    extends Composer<_$SgDatabase, $ChatLabelLinksTable> {
  $$ChatLabelLinksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ChatLabelsTableOrderingComposer get labelId {
    final $$ChatLabelsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.labelId,
      referencedTable: $db.chatLabels,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatLabelsTableOrderingComposer(
            $db: $db,
            $table: $db.chatLabels,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ChatsTableOrderingComposer get chatId {
    final $$ChatsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.chatId,
      referencedTable: $db.chats,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatsTableOrderingComposer(
            $db: $db,
            $table: $db.chats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChatLabelLinksTableAnnotationComposer
    extends Composer<_$SgDatabase, $ChatLabelLinksTable> {
  $$ChatLabelLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ChatLabelsTableAnnotationComposer get labelId {
    final $$ChatLabelsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.labelId,
      referencedTable: $db.chatLabels,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatLabelsTableAnnotationComposer(
            $db: $db,
            $table: $db.chatLabels,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ChatsTableAnnotationComposer get chatId {
    final $$ChatsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.chatId,
      referencedTable: $db.chats,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatsTableAnnotationComposer(
            $db: $db,
            $table: $db.chats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChatLabelLinksTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $ChatLabelLinksTable,
          ChatLabelLink,
          $$ChatLabelLinksTableFilterComposer,
          $$ChatLabelLinksTableOrderingComposer,
          $$ChatLabelLinksTableAnnotationComposer,
          $$ChatLabelLinksTableCreateCompanionBuilder,
          $$ChatLabelLinksTableUpdateCompanionBuilder,
          (ChatLabelLink, $$ChatLabelLinksTableReferences),
          ChatLabelLink,
          PrefetchHooks Function({bool labelId, bool chatId})
        > {
  $$ChatLabelLinksTableTableManager(_$SgDatabase db, $ChatLabelLinksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChatLabelLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChatLabelLinksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChatLabelLinksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> labelId = const Value.absent(),
                Value<String> chatId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChatLabelLinksCompanion(
                labelId: labelId,
                chatId: chatId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String labelId,
                required String chatId,
                Value<int> rowid = const Value.absent(),
              }) => ChatLabelLinksCompanion.insert(
                labelId: labelId,
                chatId: chatId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChatLabelLinksTable, ChatLabelLink>(table),
                  $$ChatLabelLinksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({labelId = false, chatId = false}) {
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
                    if (labelId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.labelId,
                        referencedTable: $$ChatLabelLinksTableReferences
                            ._labelIdTable(db),
                        referencedColumn: $$ChatLabelLinksTableReferences
                            ._labelIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (chatId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.chatId,
                        referencedTable: $$ChatLabelLinksTableReferences
                            ._chatIdTable(db),
                        referencedColumn: $$ChatLabelLinksTableReferences
                            ._chatIdTable(db)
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

typedef $$ChatLabelLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $ChatLabelLinksTable,
      ChatLabelLink,
      $$ChatLabelLinksTableFilterComposer,
      $$ChatLabelLinksTableOrderingComposer,
      $$ChatLabelLinksTableAnnotationComposer,
      $$ChatLabelLinksTableCreateCompanionBuilder,
      $$ChatLabelLinksTableUpdateCompanionBuilder,
      (ChatLabelLink, $$ChatLabelLinksTableReferences),
      ChatLabelLink,
      PrefetchHooks Function({bool labelId, bool chatId})
    >;
typedef $$MessageStarsTableCreateCompanionBuilder =
    MessageStarsCompanion Function({
      required String messageId,
      required String chatId,
      required int starredAtMs,
      Value<int> rowid,
    });
typedef $$MessageStarsTableUpdateCompanionBuilder =
    MessageStarsCompanion Function({
      Value<String> messageId,
      Value<String> chatId,
      Value<int> starredAtMs,
      Value<int> rowid,
    });

final class $$MessageStarsTableReferences
    extends BaseReferences<_$SgDatabase, $MessageStarsTable, MessageStar> {
  $$MessageStarsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MessagesTable _messageIdTable(_$SgDatabase db) =>
      db.messages.createAlias('message_stars__message_id__messages__id');

  $$MessagesTableProcessedTableManager get messageId {
    final $_column = $_itemColumn<String>('message_id')!;

    final manager = $$MessagesTableTableManager(
      $_db,
      $_db.messages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_messageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MessageStarsTableFilterComposer
    extends Composer<_$SgDatabase, $MessageStarsTable> {
  $$MessageStarsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get starredAtMs => $composableBuilder(
    column: $table.starredAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $$MessagesTableFilterComposer get messageId {
    final $$MessagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.messageId,
      referencedTable: $db.messages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessagesTableFilterComposer(
            $db: $db,
            $table: $db.messages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MessageStarsTableOrderingComposer
    extends Composer<_$SgDatabase, $MessageStarsTable> {
  $$MessageStarsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get starredAtMs => $composableBuilder(
    column: $table.starredAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$MessagesTableOrderingComposer get messageId {
    final $$MessagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.messageId,
      referencedTable: $db.messages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessagesTableOrderingComposer(
            $db: $db,
            $table: $db.messages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MessageStarsTableAnnotationComposer
    extends Composer<_$SgDatabase, $MessageStarsTable> {
  $$MessageStarsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get chatId =>
      $composableBuilder(column: $table.chatId, builder: (column) => column);

  GeneratedColumn<int> get starredAtMs => $composableBuilder(
    column: $table.starredAtMs,
    builder: (column) => column,
  );

  $$MessagesTableAnnotationComposer get messageId {
    final $$MessagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.messageId,
      referencedTable: $db.messages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessagesTableAnnotationComposer(
            $db: $db,
            $table: $db.messages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MessageStarsTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $MessageStarsTable,
          MessageStar,
          $$MessageStarsTableFilterComposer,
          $$MessageStarsTableOrderingComposer,
          $$MessageStarsTableAnnotationComposer,
          $$MessageStarsTableCreateCompanionBuilder,
          $$MessageStarsTableUpdateCompanionBuilder,
          (MessageStar, $$MessageStarsTableReferences),
          MessageStar,
          PrefetchHooks Function({bool messageId})
        > {
  $$MessageStarsTableTableManager(_$SgDatabase db, $MessageStarsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessageStarsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessageStarsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessageStarsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> messageId = const Value.absent(),
                Value<String> chatId = const Value.absent(),
                Value<int> starredAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessageStarsCompanion(
                messageId: messageId,
                chatId: chatId,
                starredAtMs: starredAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String messageId,
                required String chatId,
                required int starredAtMs,
                Value<int> rowid = const Value.absent(),
              }) => MessageStarsCompanion.insert(
                messageId: messageId,
                chatId: chatId,
                starredAtMs: starredAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MessageStarsTable, MessageStar>(table),
                  $$MessageStarsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({messageId = false}) {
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
                    if (messageId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.messageId,
                        referencedTable: $$MessageStarsTableReferences
                            ._messageIdTable(db),
                        referencedColumn: $$MessageStarsTableReferences
                            ._messageIdTable(db)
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

typedef $$MessageStarsTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $MessageStarsTable,
      MessageStar,
      $$MessageStarsTableFilterComposer,
      $$MessageStarsTableOrderingComposer,
      $$MessageStarsTableAnnotationComposer,
      $$MessageStarsTableCreateCompanionBuilder,
      $$MessageStarsTableUpdateCompanionBuilder,
      (MessageStar, $$MessageStarsTableReferences),
      MessageStar,
      PrefetchHooks Function({bool messageId})
    >;
typedef $$PinnedMessagesTableCreateCompanionBuilder =
    PinnedMessagesCompanion Function({
      required String messageId,
      required String chatId,
      required int pinnedAtMs,
      Value<int> rowid,
    });
typedef $$PinnedMessagesTableUpdateCompanionBuilder =
    PinnedMessagesCompanion Function({
      Value<String> messageId,
      Value<String> chatId,
      Value<int> pinnedAtMs,
      Value<int> rowid,
    });

final class $$PinnedMessagesTableReferences
    extends BaseReferences<_$SgDatabase, $PinnedMessagesTable, PinnedMessage> {
  $$PinnedMessagesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $MessagesTable _messageIdTable(_$SgDatabase db) =>
      db.messages.createAlias('pinned_messages__message_id__messages__id');

  $$MessagesTableProcessedTableManager get messageId {
    final $_column = $_itemColumn<String>('message_id')!;

    final manager = $$MessagesTableTableManager(
      $_db,
      $_db.messages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_messageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PinnedMessagesTableFilterComposer
    extends Composer<_$SgDatabase, $PinnedMessagesTable> {
  $$PinnedMessagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pinnedAtMs => $composableBuilder(
    column: $table.pinnedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $$MessagesTableFilterComposer get messageId {
    final $$MessagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.messageId,
      referencedTable: $db.messages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessagesTableFilterComposer(
            $db: $db,
            $table: $db.messages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PinnedMessagesTableOrderingComposer
    extends Composer<_$SgDatabase, $PinnedMessagesTable> {
  $$PinnedMessagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pinnedAtMs => $composableBuilder(
    column: $table.pinnedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$MessagesTableOrderingComposer get messageId {
    final $$MessagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.messageId,
      referencedTable: $db.messages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessagesTableOrderingComposer(
            $db: $db,
            $table: $db.messages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PinnedMessagesTableAnnotationComposer
    extends Composer<_$SgDatabase, $PinnedMessagesTable> {
  $$PinnedMessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get chatId =>
      $composableBuilder(column: $table.chatId, builder: (column) => column);

  GeneratedColumn<int> get pinnedAtMs => $composableBuilder(
    column: $table.pinnedAtMs,
    builder: (column) => column,
  );

  $$MessagesTableAnnotationComposer get messageId {
    final $$MessagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.messageId,
      referencedTable: $db.messages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessagesTableAnnotationComposer(
            $db: $db,
            $table: $db.messages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PinnedMessagesTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $PinnedMessagesTable,
          PinnedMessage,
          $$PinnedMessagesTableFilterComposer,
          $$PinnedMessagesTableOrderingComposer,
          $$PinnedMessagesTableAnnotationComposer,
          $$PinnedMessagesTableCreateCompanionBuilder,
          $$PinnedMessagesTableUpdateCompanionBuilder,
          (PinnedMessage, $$PinnedMessagesTableReferences),
          PinnedMessage,
          PrefetchHooks Function({bool messageId})
        > {
  $$PinnedMessagesTableTableManager(_$SgDatabase db, $PinnedMessagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PinnedMessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PinnedMessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PinnedMessagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> messageId = const Value.absent(),
                Value<String> chatId = const Value.absent(),
                Value<int> pinnedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PinnedMessagesCompanion(
                messageId: messageId,
                chatId: chatId,
                pinnedAtMs: pinnedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String messageId,
                required String chatId,
                required int pinnedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => PinnedMessagesCompanion.insert(
                messageId: messageId,
                chatId: chatId,
                pinnedAtMs: pinnedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PinnedMessagesTable, PinnedMessage>(table),
                  $$PinnedMessagesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({messageId = false}) {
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
                    if (messageId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.messageId,
                        referencedTable: $$PinnedMessagesTableReferences
                            ._messageIdTable(db),
                        referencedColumn: $$PinnedMessagesTableReferences
                            ._messageIdTable(db)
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

typedef $$PinnedMessagesTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $PinnedMessagesTable,
      PinnedMessage,
      $$PinnedMessagesTableFilterComposer,
      $$PinnedMessagesTableOrderingComposer,
      $$PinnedMessagesTableAnnotationComposer,
      $$PinnedMessagesTableCreateCompanionBuilder,
      $$PinnedMessagesTableUpdateCompanionBuilder,
      (PinnedMessage, $$PinnedMessagesTableReferences),
      PinnedMessage,
      PrefetchHooks Function({bool messageId})
    >;
typedef $$PersonasTableCreateCompanionBuilder = PersonasCompanion Function({
  required String id,
  required String name,
  required String bio,
  required String colorRing,
  Value<Uint8List?> photo,
  required int createdAtMs,
  required int updatedAtMs,
  Value<int> rowid,
});
typedef $$PersonasTableUpdateCompanionBuilder = PersonasCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> bio,
  Value<String> colorRing,
  Value<Uint8List?> photo,
  Value<int> createdAtMs,
  Value<int> updatedAtMs,
  Value<int> rowid,
});

final class $$PersonasTableReferences
    extends BaseReferences<_$SgDatabase, $PersonasTable, Persona> {
  $$PersonasTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ChatPersonasTable, List<ChatPersona>>
  _chatPersonasRefsTable(_$SgDatabase db) => MultiTypedResultKey.fromTable(
    db.chatPersonas,
    aliasName: 'personas__id__chat_personas__persona_id',
  );

  $$ChatPersonasTableProcessedTableManager get chatPersonasRefs {
    final manager = $$ChatPersonasTableTableManager(
      $_db,
      $_db.chatPersonas,
    ).filter((f) => f.personaId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_chatPersonasRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PersonasTableFilterComposer
    extends Composer<_$SgDatabase, $PersonasTable> {
  $$PersonasTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bio => $composableBuilder(
    column: $table.bio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorRing => $composableBuilder(
    column: $table.colorRing,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get photo => $composableBuilder(
    column: $table.photo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> chatPersonasRefs(
    Expression<bool> Function($$ChatPersonasTableFilterComposer f) f,
  ) {
    final $$ChatPersonasTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chatPersonas,
      getReferencedColumn: (t) => t.personaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatPersonasTableFilterComposer(
            $db: $db,
            $table: $db.chatPersonas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PersonasTableOrderingComposer
    extends Composer<_$SgDatabase, $PersonasTable> {
  $$PersonasTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bio => $composableBuilder(
    column: $table.bio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorRing => $composableBuilder(
    column: $table.colorRing,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get photo => $composableBuilder(
    column: $table.photo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PersonasTableAnnotationComposer
    extends Composer<_$SgDatabase, $PersonasTable> {
  $$PersonasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get bio =>
      $composableBuilder(column: $table.bio, builder: (column) => column);

  GeneratedColumn<String> get colorRing =>
      $composableBuilder(column: $table.colorRing, builder: (column) => column);

  GeneratedColumn<Uint8List> get photo =>
      $composableBuilder(column: $table.photo, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  Expression<T> chatPersonasRefs<T extends Object>(
    Expression<T> Function($$ChatPersonasTableAnnotationComposer a) f,
  ) {
    final $$ChatPersonasTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chatPersonas,
      getReferencedColumn: (t) => t.personaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatPersonasTableAnnotationComposer(
            $db: $db,
            $table: $db.chatPersonas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PersonasTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $PersonasTable,
          Persona,
          $$PersonasTableFilterComposer,
          $$PersonasTableOrderingComposer,
          $$PersonasTableAnnotationComposer,
          $$PersonasTableCreateCompanionBuilder,
          $$PersonasTableUpdateCompanionBuilder,
          (Persona, $$PersonasTableReferences),
          Persona,
          PrefetchHooks Function({bool chatPersonasRefs})
        > {
  $$PersonasTableTableManager(_$SgDatabase db, $PersonasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PersonasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PersonasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PersonasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> bio = const Value.absent(),
                Value<String> colorRing = const Value.absent(),
                Value<Uint8List?> photo = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PersonasCompanion(
                id: id,
                name: name,
                bio: bio,
                colorRing: colorRing,
                photo: photo,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String bio,
                required String colorRing,
                Value<Uint8List?> photo = const Value.absent(),
                required int createdAtMs,
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => PersonasCompanion.insert(
                id: id,
                name: name,
                bio: bio,
                colorRing: colorRing,
                photo: photo,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PersonasTable, Persona>(table),
                  $$PersonasTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({chatPersonasRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (chatPersonasRefs) db.chatPersonas],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (chatPersonasRefs)
                    await $_getPrefetchedDataByColumns<
                      Persona,
                      $PersonasTable,
                      ChatPersona,
                      $ChatPersonasTable
                    >(
                      currentTable: table,
                      referencedTable: $$PersonasTableReferences
                          ._chatPersonasRefsTable(db),
                      managerFromTypedResult: (p0) => $$PersonasTableReferences(
                        db,
                        table,
                        p0,
                      ).chatPersonasRefs,
                      currentColumn: 'id',
                      referencedColumn: 'persona_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$PersonasTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $PersonasTable,
      Persona,
      $$PersonasTableFilterComposer,
      $$PersonasTableOrderingComposer,
      $$PersonasTableAnnotationComposer,
      $$PersonasTableCreateCompanionBuilder,
      $$PersonasTableUpdateCompanionBuilder,
      (Persona, $$PersonasTableReferences),
      Persona,
      PrefetchHooks Function({bool chatPersonasRefs})
    >;
typedef $$ChatPersonasTableCreateCompanionBuilder =
    ChatPersonasCompanion Function({
      required String chatId,
      required String personaId,
      required int assignedAtMs,
      Value<int> rowid,
    });
typedef $$ChatPersonasTableUpdateCompanionBuilder =
    ChatPersonasCompanion Function({
      Value<String> chatId,
      Value<String> personaId,
      Value<int> assignedAtMs,
      Value<int> rowid,
    });

final class $$ChatPersonasTableReferences
    extends BaseReferences<_$SgDatabase, $ChatPersonasTable, ChatPersona> {
  $$ChatPersonasTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ChatsTable _chatIdTable(_$SgDatabase db) =>
      db.chats.createAlias('chat_personas__chat_id__chats__id');

  $$ChatsTableProcessedTableManager get chatId {
    final $_column = $_itemColumn<String>('chat_id')!;

    final manager = $$ChatsTableTableManager(
      $_db,
      $_db.chats,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_chatIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PersonasTable _personaIdTable(_$SgDatabase db) =>
      db.personas.createAlias('chat_personas__persona_id__personas__id');

  $$PersonasTableProcessedTableManager get personaId {
    final $_column = $_itemColumn<String>('persona_id')!;

    final manager = $$PersonasTableTableManager(
      $_db,
      $_db.personas,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_personaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ChatPersonasTableFilterComposer
    extends Composer<_$SgDatabase, $ChatPersonasTable> {
  $$ChatPersonasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get assignedAtMs => $composableBuilder(
    column: $table.assignedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $$ChatsTableFilterComposer get chatId {
    final $$ChatsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.chatId,
      referencedTable: $db.chats,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatsTableFilterComposer(
            $db: $db,
            $table: $db.chats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PersonasTableFilterComposer get personaId {
    final $$PersonasTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personaId,
      referencedTable: $db.personas,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PersonasTableFilterComposer(
            $db: $db,
            $table: $db.personas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChatPersonasTableOrderingComposer
    extends Composer<_$SgDatabase, $ChatPersonasTable> {
  $$ChatPersonasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get assignedAtMs => $composableBuilder(
    column: $table.assignedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$ChatsTableOrderingComposer get chatId {
    final $$ChatsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.chatId,
      referencedTable: $db.chats,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatsTableOrderingComposer(
            $db: $db,
            $table: $db.chats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PersonasTableOrderingComposer get personaId {
    final $$PersonasTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personaId,
      referencedTable: $db.personas,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PersonasTableOrderingComposer(
            $db: $db,
            $table: $db.personas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChatPersonasTableAnnotationComposer
    extends Composer<_$SgDatabase, $ChatPersonasTable> {
  $$ChatPersonasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get assignedAtMs => $composableBuilder(
    column: $table.assignedAtMs,
    builder: (column) => column,
  );

  $$ChatsTableAnnotationComposer get chatId {
    final $$ChatsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.chatId,
      referencedTable: $db.chats,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChatsTableAnnotationComposer(
            $db: $db,
            $table: $db.chats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PersonasTableAnnotationComposer get personaId {
    final $$PersonasTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personaId,
      referencedTable: $db.personas,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PersonasTableAnnotationComposer(
            $db: $db,
            $table: $db.personas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChatPersonasTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $ChatPersonasTable,
          ChatPersona,
          $$ChatPersonasTableFilterComposer,
          $$ChatPersonasTableOrderingComposer,
          $$ChatPersonasTableAnnotationComposer,
          $$ChatPersonasTableCreateCompanionBuilder,
          $$ChatPersonasTableUpdateCompanionBuilder,
          (ChatPersona, $$ChatPersonasTableReferences),
          ChatPersona,
          PrefetchHooks Function({bool chatId, bool personaId})
        > {
  $$ChatPersonasTableTableManager(_$SgDatabase db, $ChatPersonasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChatPersonasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChatPersonasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChatPersonasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> chatId = const Value.absent(),
                Value<String> personaId = const Value.absent(),
                Value<int> assignedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChatPersonasCompanion(
                chatId: chatId,
                personaId: personaId,
                assignedAtMs: assignedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String chatId,
                required String personaId,
                required int assignedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => ChatPersonasCompanion.insert(
                chatId: chatId,
                personaId: personaId,
                assignedAtMs: assignedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChatPersonasTable, ChatPersona>(table),
                  $$ChatPersonasTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({chatId = false, personaId = false}) {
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
                    if (chatId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.chatId,
                        referencedTable: $$ChatPersonasTableReferences
                            ._chatIdTable(db),
                        referencedColumn: $$ChatPersonasTableReferences
                            ._chatIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (personaId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.personaId,
                        referencedTable: $$ChatPersonasTableReferences
                            ._personaIdTable(db),
                        referencedColumn: $$ChatPersonasTableReferences
                            ._personaIdTable(db)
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

typedef $$ChatPersonasTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $ChatPersonasTable,
      ChatPersona,
      $$ChatPersonasTableFilterComposer,
      $$ChatPersonasTableOrderingComposer,
      $$ChatPersonasTableAnnotationComposer,
      $$ChatPersonasTableCreateCompanionBuilder,
      $$ChatPersonasTableUpdateCompanionBuilder,
      (ChatPersona, $$ChatPersonasTableReferences),
      ChatPersona,
      PrefetchHooks Function({bool chatId, bool personaId})
    >;
typedef $$BurnerUsernamesTableCreateCompanionBuilder =
    BurnerUsernamesCompanion Function({
      required String username,
      required int createdAtMs,
      required int expiresAtMs,
      Value<bool> extendedOnce,
      Value<int?> revokedAtMs,
      Value<bool> chatsArchived,
      Value<int> rowid,
    });
typedef $$BurnerUsernamesTableUpdateCompanionBuilder =
    BurnerUsernamesCompanion Function({
      Value<String> username,
      Value<int> createdAtMs,
      Value<int> expiresAtMs,
      Value<bool> extendedOnce,
      Value<int?> revokedAtMs,
      Value<bool> chatsArchived,
      Value<int> rowid,
    });

class $$BurnerUsernamesTableFilterComposer
    extends Composer<_$SgDatabase, $BurnerUsernamesTable> {
  $$BurnerUsernamesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expiresAtMs => $composableBuilder(
    column: $table.expiresAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get extendedOnce => $composableBuilder(
    column: $table.extendedOnce,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revokedAtMs => $composableBuilder(
    column: $table.revokedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get chatsArchived => $composableBuilder(
    column: $table.chatsArchived,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BurnerUsernamesTableOrderingComposer
    extends Composer<_$SgDatabase, $BurnerUsernamesTable> {
  $$BurnerUsernamesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expiresAtMs => $composableBuilder(
    column: $table.expiresAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get extendedOnce => $composableBuilder(
    column: $table.extendedOnce,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revokedAtMs => $composableBuilder(
    column: $table.revokedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get chatsArchived => $composableBuilder(
    column: $table.chatsArchived,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BurnerUsernamesTableAnnotationComposer
    extends Composer<_$SgDatabase, $BurnerUsernamesTable> {
  $$BurnerUsernamesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expiresAtMs => $composableBuilder(
    column: $table.expiresAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get extendedOnce => $composableBuilder(
    column: $table.extendedOnce,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revokedAtMs => $composableBuilder(
    column: $table.revokedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get chatsArchived => $composableBuilder(
    column: $table.chatsArchived,
    builder: (column) => column,
  );
}

class $$BurnerUsernamesTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $BurnerUsernamesTable,
          BurnerUsername,
          $$BurnerUsernamesTableFilterComposer,
          $$BurnerUsernamesTableOrderingComposer,
          $$BurnerUsernamesTableAnnotationComposer,
          $$BurnerUsernamesTableCreateCompanionBuilder,
          $$BurnerUsernamesTableUpdateCompanionBuilder,
          (
            BurnerUsername,
            BaseReferences<_$SgDatabase, $BurnerUsernamesTable, BurnerUsername>,
          ),
          BurnerUsername,
          PrefetchHooks Function()
        > {
  $$BurnerUsernamesTableTableManager(
    _$SgDatabase db,
    $BurnerUsernamesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BurnerUsernamesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BurnerUsernamesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BurnerUsernamesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> username = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> expiresAtMs = const Value.absent(),
                Value<bool> extendedOnce = const Value.absent(),
                Value<int?> revokedAtMs = const Value.absent(),
                Value<bool> chatsArchived = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BurnerUsernamesCompanion(
                username: username,
                createdAtMs: createdAtMs,
                expiresAtMs: expiresAtMs,
                extendedOnce: extendedOnce,
                revokedAtMs: revokedAtMs,
                chatsArchived: chatsArchived,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String username,
                required int createdAtMs,
                required int expiresAtMs,
                Value<bool> extendedOnce = const Value.absent(),
                Value<int?> revokedAtMs = const Value.absent(),
                Value<bool> chatsArchived = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BurnerUsernamesCompanion.insert(
                username: username,
                createdAtMs: createdAtMs,
                expiresAtMs: expiresAtMs,
                extendedOnce: extendedOnce,
                revokedAtMs: revokedAtMs,
                chatsArchived: chatsArchived,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BurnerUsernamesTable, BurnerUsername>(table),
                  BaseReferences<
                    _$SgDatabase,
                    $BurnerUsernamesTable,
                    BurnerUsername
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BurnerUsernamesTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $BurnerUsernamesTable,
      BurnerUsername,
      $$BurnerUsernamesTableFilterComposer,
      $$BurnerUsernamesTableOrderingComposer,
      $$BurnerUsernamesTableAnnotationComposer,
      $$BurnerUsernamesTableCreateCompanionBuilder,
      $$BurnerUsernamesTableUpdateCompanionBuilder,
      (
        BurnerUsername,
        BaseReferences<_$SgDatabase, $BurnerUsernamesTable, BurnerUsername>,
      ),
      BurnerUsername,
      PrefetchHooks Function()
    >;
typedef $$SavedItemsTableCreateCompanionBuilder = SavedItemsCompanion Function({
  required String id,
  Value<String> body,
  Value<String> kind,
  Value<String?> attachmentName,
  Value<String?> attachmentPath,
  Value<int?> durationMs,
  required int createdAtMs,
  Value<int> rowid,
});
typedef $$SavedItemsTableUpdateCompanionBuilder = SavedItemsCompanion Function({
  Value<String> id,
  Value<String> body,
  Value<String> kind,
  Value<String?> attachmentName,
  Value<String?> attachmentPath,
  Value<int?> durationMs,
  Value<int> createdAtMs,
  Value<int> rowid,
});

final class $$SavedItemsTableReferences
    extends BaseReferences<_$SgDatabase, $SavedItemsTable, SavedItem> {
  $$SavedItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SavedItemTagsTable, List<SavedItemTag>>
  _savedItemTagsRefsTable(_$SgDatabase db) => MultiTypedResultKey.fromTable(
    db.savedItemTags,
    aliasName: 'saved_items__id__saved_item_tags__item_id',
  );

  $$SavedItemTagsTableProcessedTableManager get savedItemTagsRefs {
    final manager = $$SavedItemTagsTableTableManager(
      $_db,
      $_db.savedItemTags,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_savedItemTagsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SavedItemsTableFilterComposer
    extends Composer<_$SgDatabase, $SavedItemsTable> {
  $$SavedItemsTableFilterComposer({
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

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attachmentName => $composableBuilder(
    column: $table.attachmentName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attachmentPath => $composableBuilder(
    column: $table.attachmentPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> savedItemTagsRefs(
    Expression<bool> Function($$SavedItemTagsTableFilterComposer f) f,
  ) {
    final $$SavedItemTagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savedItemTags,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedItemTagsTableFilterComposer(
            $db: $db,
            $table: $db.savedItemTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SavedItemsTableOrderingComposer
    extends Composer<_$SgDatabase, $SavedItemsTable> {
  $$SavedItemsTableOrderingComposer({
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

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attachmentName => $composableBuilder(
    column: $table.attachmentName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attachmentPath => $composableBuilder(
    column: $table.attachmentPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SavedItemsTableAnnotationComposer
    extends Composer<_$SgDatabase, $SavedItemsTable> {
  $$SavedItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get attachmentName => $composableBuilder(
    column: $table.attachmentName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get attachmentPath => $composableBuilder(
    column: $table.attachmentPath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  Expression<T> savedItemTagsRefs<T extends Object>(
    Expression<T> Function($$SavedItemTagsTableAnnotationComposer a) f,
  ) {
    final $$SavedItemTagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savedItemTags,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedItemTagsTableAnnotationComposer(
            $db: $db,
            $table: $db.savedItemTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SavedItemsTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $SavedItemsTable,
          SavedItem,
          $$SavedItemsTableFilterComposer,
          $$SavedItemsTableOrderingComposer,
          $$SavedItemsTableAnnotationComposer,
          $$SavedItemsTableCreateCompanionBuilder,
          $$SavedItemsTableUpdateCompanionBuilder,
          (SavedItem, $$SavedItemsTableReferences),
          SavedItem,
          PrefetchHooks Function({bool savedItemTagsRefs})
        > {
  $$SavedItemsTableTableManager(_$SgDatabase db, $SavedItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> attachmentName = const Value.absent(),
                Value<String?> attachmentPath = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SavedItemsCompanion(
                id: id,
                body: body,
                kind: kind,
                attachmentName: attachmentName,
                attachmentPath: attachmentPath,
                durationMs: durationMs,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> body = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> attachmentName = const Value.absent(),
                Value<String?> attachmentPath = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                required int createdAtMs,
                Value<int> rowid = const Value.absent(),
              }) => SavedItemsCompanion.insert(
                id: id,
                body: body,
                kind: kind,
                attachmentName: attachmentName,
                attachmentPath: attachmentPath,
                durationMs: durationMs,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SavedItemsTable, SavedItem>(table),
                  $$SavedItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({savedItemTagsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (savedItemTagsRefs) db.savedItemTags,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (savedItemTagsRefs)
                    await $_getPrefetchedDataByColumns<
                      SavedItem,
                      $SavedItemsTable,
                      SavedItemTag,
                      $SavedItemTagsTable
                    >(
                      currentTable: table,
                      referencedTable: $$SavedItemsTableReferences
                          ._savedItemTagsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$SavedItemsTableReferences(
                            db,
                            table,
                            p0,
                          ).savedItemTagsRefs,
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

typedef $$SavedItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $SavedItemsTable,
      SavedItem,
      $$SavedItemsTableFilterComposer,
      $$SavedItemsTableOrderingComposer,
      $$SavedItemsTableAnnotationComposer,
      $$SavedItemsTableCreateCompanionBuilder,
      $$SavedItemsTableUpdateCompanionBuilder,
      (SavedItem, $$SavedItemsTableReferences),
      SavedItem,
      PrefetchHooks Function({bool savedItemTagsRefs})
    >;
typedef $$SavedItemTagsTableCreateCompanionBuilder =
    SavedItemTagsCompanion Function({
      required String itemId,
      required String tag,
      Value<int> rowid,
    });
typedef $$SavedItemTagsTableUpdateCompanionBuilder =
    SavedItemTagsCompanion Function({
      Value<String> itemId,
      Value<String> tag,
      Value<int> rowid,
    });

final class $$SavedItemTagsTableReferences
    extends BaseReferences<_$SgDatabase, $SavedItemTagsTable, SavedItemTag> {
  $$SavedItemTagsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SavedItemsTable _itemIdTable(_$SgDatabase db) =>
      db.savedItems.createAlias('saved_item_tags__item_id__saved_items__id');

  $$SavedItemsTableProcessedTableManager get itemId {
    final $_column = $_itemColumn<String>('item_id')!;

    final manager = $$SavedItemsTableTableManager(
      $_db,
      $_db.savedItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SavedItemTagsTableFilterComposer
    extends Composer<_$SgDatabase, $SavedItemTagsTable> {
  $$SavedItemTagsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get tag => $composableBuilder(
    column: $table.tag,
    builder: (column) => ColumnFilters(column),
  );

  $$SavedItemsTableFilterComposer get itemId {
    final $$SavedItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.savedItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedItemsTableFilterComposer(
            $db: $db,
            $table: $db.savedItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavedItemTagsTableOrderingComposer
    extends Composer<_$SgDatabase, $SavedItemTagsTable> {
  $$SavedItemTagsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get tag => $composableBuilder(
    column: $table.tag,
    builder: (column) => ColumnOrderings(column),
  );

  $$SavedItemsTableOrderingComposer get itemId {
    final $$SavedItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.savedItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedItemsTableOrderingComposer(
            $db: $db,
            $table: $db.savedItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavedItemTagsTableAnnotationComposer
    extends Composer<_$SgDatabase, $SavedItemTagsTable> {
  $$SavedItemTagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get tag =>
      $composableBuilder(column: $table.tag, builder: (column) => column);

  $$SavedItemsTableAnnotationComposer get itemId {
    final $$SavedItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.savedItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.savedItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavedItemTagsTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $SavedItemTagsTable,
          SavedItemTag,
          $$SavedItemTagsTableFilterComposer,
          $$SavedItemTagsTableOrderingComposer,
          $$SavedItemTagsTableAnnotationComposer,
          $$SavedItemTagsTableCreateCompanionBuilder,
          $$SavedItemTagsTableUpdateCompanionBuilder,
          (SavedItemTag, $$SavedItemTagsTableReferences),
          SavedItemTag,
          PrefetchHooks Function({bool itemId})
        > {
  $$SavedItemTagsTableTableManager(_$SgDatabase db, $SavedItemTagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedItemTagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedItemTagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedItemTagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> itemId = const Value.absent(),
            Value<String> tag = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SavedItemTagsCompanion(itemId: itemId, tag: tag, rowid: rowid),
          createCompanionCallback:
              ({
                required String itemId,
                required String tag,
                Value<int> rowid = const Value.absent(),
              }) => SavedItemTagsCompanion.insert(
                itemId: itemId,
                tag: tag,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SavedItemTagsTable, SavedItemTag>(table),
                  $$SavedItemTagsTableReferences(db, table, e),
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
                        referencedTable: $$SavedItemTagsTableReferences
                            ._itemIdTable(db),
                        referencedColumn: $$SavedItemTagsTableReferences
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

typedef $$SavedItemTagsTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $SavedItemTagsTable,
      SavedItemTag,
      $$SavedItemTagsTableFilterComposer,
      $$SavedItemTagsTableOrderingComposer,
      $$SavedItemTagsTableAnnotationComposer,
      $$SavedItemTagsTableCreateCompanionBuilder,
      $$SavedItemTagsTableUpdateCompanionBuilder,
      (SavedItemTag, $$SavedItemTagsTableReferences),
      SavedItemTag,
      PrefetchHooks Function({bool itemId})
    >;
typedef $$MediaAttachmentsTableCreateCompanionBuilder =
    MediaAttachmentsCompanion Function({
      required String id,
      required String chatId,
      Value<String?> messageId,
      required String kind,
      required String name,
      Value<String?> path,
      Value<int> sizeBytes,
      Value<int?> durationMs,
      required int createdAtMs,
      Value<int> rowid,
    });
typedef $$MediaAttachmentsTableUpdateCompanionBuilder =
    MediaAttachmentsCompanion Function({
      Value<String> id,
      Value<String> chatId,
      Value<String?> messageId,
      Value<String> kind,
      Value<String> name,
      Value<String?> path,
      Value<int> sizeBytes,
      Value<int?> durationMs,
      Value<int> createdAtMs,
      Value<int> rowid,
    });

class $$MediaAttachmentsTableFilterComposer
    extends Composer<_$SgDatabase, $MediaAttachmentsTable> {
  $$MediaAttachmentsTableFilterComposer({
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

  ColumnFilters<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MediaAttachmentsTableOrderingComposer
    extends Composer<_$SgDatabase, $MediaAttachmentsTable> {
  $$MediaAttachmentsTableOrderingComposer({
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

  ColumnOrderings<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MediaAttachmentsTableAnnotationComposer
    extends Composer<_$SgDatabase, $MediaAttachmentsTable> {
  $$MediaAttachmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get chatId =>
      $composableBuilder(column: $table.chatId, builder: (column) => column);

  GeneratedColumn<String> get messageId =>
      $composableBuilder(column: $table.messageId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );
}

class $$MediaAttachmentsTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $MediaAttachmentsTable,
          MediaAttachment,
          $$MediaAttachmentsTableFilterComposer,
          $$MediaAttachmentsTableOrderingComposer,
          $$MediaAttachmentsTableAnnotationComposer,
          $$MediaAttachmentsTableCreateCompanionBuilder,
          $$MediaAttachmentsTableUpdateCompanionBuilder,
          (
            MediaAttachment,
            BaseReferences<
              _$SgDatabase,
              $MediaAttachmentsTable,
              MediaAttachment
            >,
          ),
          MediaAttachment,
          PrefetchHooks Function()
        > {
  $$MediaAttachmentsTableTableManager(
    _$SgDatabase db,
    $MediaAttachmentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MediaAttachmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MediaAttachmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MediaAttachmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> chatId = const Value.absent(),
                Value<String?> messageId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> path = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaAttachmentsCompanion(
                id: id,
                chatId: chatId,
                messageId: messageId,
                kind: kind,
                name: name,
                path: path,
                sizeBytes: sizeBytes,
                durationMs: durationMs,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String chatId,
                Value<String?> messageId = const Value.absent(),
                required String kind,
                required String name,
                Value<String?> path = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                required int createdAtMs,
                Value<int> rowid = const Value.absent(),
              }) => MediaAttachmentsCompanion.insert(
                id: id,
                chatId: chatId,
                messageId: messageId,
                kind: kind,
                name: name,
                path: path,
                sizeBytes: sizeBytes,
                durationMs: durationMs,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MediaAttachmentsTable, MediaAttachment>(table),
                  BaseReferences<
                    _$SgDatabase,
                    $MediaAttachmentsTable,
                    MediaAttachment
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MediaAttachmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $MediaAttachmentsTable,
      MediaAttachment,
      $$MediaAttachmentsTableFilterComposer,
      $$MediaAttachmentsTableOrderingComposer,
      $$MediaAttachmentsTableAnnotationComposer,
      $$MediaAttachmentsTableCreateCompanionBuilder,
      $$MediaAttachmentsTableUpdateCompanionBuilder,
      (
        MediaAttachment,
        BaseReferences<_$SgDatabase, $MediaAttachmentsTable, MediaAttachment>,
      ),
      MediaAttachment,
      PrefetchHooks Function()
    >;
typedef $$MessageRulesTableCreateCompanionBuilder =
    MessageRulesCompanion Function({
      required String messageId,
      required String chatId,
      Value<bool> allowForward,
      Value<bool> allowCopy,
      Value<bool> hideFromSearch,
      Value<bool> hideFromAi,
      Value<int?> expireAfterSeconds,
      Value<bool> deleteAfterRead,
      Value<bool> requireUnlock,
      Value<String?> templateId,
      Value<bool> badgeSeen,
      required int createdAtMs,
      required int updatedAtMs,
      Value<int> rowid,
    });
typedef $$MessageRulesTableUpdateCompanionBuilder =
    MessageRulesCompanion Function({
      Value<String> messageId,
      Value<String> chatId,
      Value<bool> allowForward,
      Value<bool> allowCopy,
      Value<bool> hideFromSearch,
      Value<bool> hideFromAi,
      Value<int?> expireAfterSeconds,
      Value<bool> deleteAfterRead,
      Value<bool> requireUnlock,
      Value<String?> templateId,
      Value<bool> badgeSeen,
      Value<int> createdAtMs,
      Value<int> updatedAtMs,
      Value<int> rowid,
    });

class $$MessageRulesTableFilterComposer
    extends Composer<_$SgDatabase, $MessageRulesTable> {
  $$MessageRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get allowForward => $composableBuilder(
    column: $table.allowForward,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get allowCopy => $composableBuilder(
    column: $table.allowCopy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hideFromSearch => $composableBuilder(
    column: $table.hideFromSearch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hideFromAi => $composableBuilder(
    column: $table.hideFromAi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expireAfterSeconds => $composableBuilder(
    column: $table.expireAfterSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleteAfterRead => $composableBuilder(
    column: $table.deleteAfterRead,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get requireUnlock => $composableBuilder(
    column: $table.requireUnlock,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get badgeSeen => $composableBuilder(
    column: $table.badgeSeen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MessageRulesTableOrderingComposer
    extends Composer<_$SgDatabase, $MessageRulesTable> {
  $$MessageRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get allowForward => $composableBuilder(
    column: $table.allowForward,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get allowCopy => $composableBuilder(
    column: $table.allowCopy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hideFromSearch => $composableBuilder(
    column: $table.hideFromSearch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hideFromAi => $composableBuilder(
    column: $table.hideFromAi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expireAfterSeconds => $composableBuilder(
    column: $table.expireAfterSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleteAfterRead => $composableBuilder(
    column: $table.deleteAfterRead,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get requireUnlock => $composableBuilder(
    column: $table.requireUnlock,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get badgeSeen => $composableBuilder(
    column: $table.badgeSeen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MessageRulesTableAnnotationComposer
    extends Composer<_$SgDatabase, $MessageRulesTable> {
  $$MessageRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get messageId =>
      $composableBuilder(column: $table.messageId, builder: (column) => column);

  GeneratedColumn<String> get chatId =>
      $composableBuilder(column: $table.chatId, builder: (column) => column);

  GeneratedColumn<bool> get allowForward => $composableBuilder(
    column: $table.allowForward,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get allowCopy =>
      $composableBuilder(column: $table.allowCopy, builder: (column) => column);

  GeneratedColumn<bool> get hideFromSearch => $composableBuilder(
    column: $table.hideFromSearch,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hideFromAi => $composableBuilder(
    column: $table.hideFromAi,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expireAfterSeconds => $composableBuilder(
    column: $table.expireAfterSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get deleteAfterRead => $composableBuilder(
    column: $table.deleteAfterRead,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get requireUnlock => $composableBuilder(
    column: $table.requireUnlock,
    builder: (column) => column,
  );

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get badgeSeen =>
      $composableBuilder(column: $table.badgeSeen, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );
}

class $$MessageRulesTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $MessageRulesTable,
          MessageRule,
          $$MessageRulesTableFilterComposer,
          $$MessageRulesTableOrderingComposer,
          $$MessageRulesTableAnnotationComposer,
          $$MessageRulesTableCreateCompanionBuilder,
          $$MessageRulesTableUpdateCompanionBuilder,
          (
            MessageRule,
            BaseReferences<_$SgDatabase, $MessageRulesTable, MessageRule>,
          ),
          MessageRule,
          PrefetchHooks Function()
        > {
  $$MessageRulesTableTableManager(_$SgDatabase db, $MessageRulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessageRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessageRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessageRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> messageId = const Value.absent(),
                Value<String> chatId = const Value.absent(),
                Value<bool> allowForward = const Value.absent(),
                Value<bool> allowCopy = const Value.absent(),
                Value<bool> hideFromSearch = const Value.absent(),
                Value<bool> hideFromAi = const Value.absent(),
                Value<int?> expireAfterSeconds = const Value.absent(),
                Value<bool> deleteAfterRead = const Value.absent(),
                Value<bool> requireUnlock = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<bool> badgeSeen = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessageRulesCompanion(
                messageId: messageId,
                chatId: chatId,
                allowForward: allowForward,
                allowCopy: allowCopy,
                hideFromSearch: hideFromSearch,
                hideFromAi: hideFromAi,
                expireAfterSeconds: expireAfterSeconds,
                deleteAfterRead: deleteAfterRead,
                requireUnlock: requireUnlock,
                templateId: templateId,
                badgeSeen: badgeSeen,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String messageId,
                required String chatId,
                Value<bool> allowForward = const Value.absent(),
                Value<bool> allowCopy = const Value.absent(),
                Value<bool> hideFromSearch = const Value.absent(),
                Value<bool> hideFromAi = const Value.absent(),
                Value<int?> expireAfterSeconds = const Value.absent(),
                Value<bool> deleteAfterRead = const Value.absent(),
                Value<bool> requireUnlock = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<bool> badgeSeen = const Value.absent(),
                required int createdAtMs,
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => MessageRulesCompanion.insert(
                messageId: messageId,
                chatId: chatId,
                allowForward: allowForward,
                allowCopy: allowCopy,
                hideFromSearch: hideFromSearch,
                hideFromAi: hideFromAi,
                expireAfterSeconds: expireAfterSeconds,
                deleteAfterRead: deleteAfterRead,
                requireUnlock: requireUnlock,
                templateId: templateId,
                badgeSeen: badgeSeen,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MessageRulesTable, MessageRule>(table),
                  BaseReferences<_$SgDatabase, $MessageRulesTable, MessageRule>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MessageRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $MessageRulesTable,
      MessageRule,
      $$MessageRulesTableFilterComposer,
      $$MessageRulesTableOrderingComposer,
      $$MessageRulesTableAnnotationComposer,
      $$MessageRulesTableCreateCompanionBuilder,
      $$MessageRulesTableUpdateCompanionBuilder,
      (
        MessageRule,
        BaseReferences<_$SgDatabase, $MessageRulesTable, MessageRule>,
      ),
      MessageRule,
      PrefetchHooks Function()
    >;
typedef $$ChatRulesTableCreateCompanionBuilder = ChatRulesCompanion Function({
  required String chatId,
  Value<bool> blockExport,
  Value<bool> blockAutoDownload,
  Value<bool> blockAi,
  Value<bool> blockForwarding,
  Value<bool> mutualAgreement,
  Value<bool> agreedByOther,
  Value<String?> templateId,
  Value<bool> badgeSeen,
  required int updatedAtMs,
  Value<int> rowid,
});
typedef $$ChatRulesTableUpdateCompanionBuilder = ChatRulesCompanion Function({
  Value<String> chatId,
  Value<bool> blockExport,
  Value<bool> blockAutoDownload,
  Value<bool> blockAi,
  Value<bool> blockForwarding,
  Value<bool> mutualAgreement,
  Value<bool> agreedByOther,
  Value<String?> templateId,
  Value<bool> badgeSeen,
  Value<int> updatedAtMs,
  Value<int> rowid,
});

class $$ChatRulesTableFilterComposer
    extends Composer<_$SgDatabase, $ChatRulesTable> {
  $$ChatRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get blockExport => $composableBuilder(
    column: $table.blockExport,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get blockAutoDownload => $composableBuilder(
    column: $table.blockAutoDownload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get blockAi => $composableBuilder(
    column: $table.blockAi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get blockForwarding => $composableBuilder(
    column: $table.blockForwarding,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get mutualAgreement => $composableBuilder(
    column: $table.mutualAgreement,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get agreedByOther => $composableBuilder(
    column: $table.agreedByOther,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get badgeSeen => $composableBuilder(
    column: $table.badgeSeen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ChatRulesTableOrderingComposer
    extends Composer<_$SgDatabase, $ChatRulesTable> {
  $$ChatRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get blockExport => $composableBuilder(
    column: $table.blockExport,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get blockAutoDownload => $composableBuilder(
    column: $table.blockAutoDownload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get blockAi => $composableBuilder(
    column: $table.blockAi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get blockForwarding => $composableBuilder(
    column: $table.blockForwarding,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get mutualAgreement => $composableBuilder(
    column: $table.mutualAgreement,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get agreedByOther => $composableBuilder(
    column: $table.agreedByOther,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get badgeSeen => $composableBuilder(
    column: $table.badgeSeen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ChatRulesTableAnnotationComposer
    extends Composer<_$SgDatabase, $ChatRulesTable> {
  $$ChatRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get chatId =>
      $composableBuilder(column: $table.chatId, builder: (column) => column);

  GeneratedColumn<bool> get blockExport => $composableBuilder(
    column: $table.blockExport,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get blockAutoDownload => $composableBuilder(
    column: $table.blockAutoDownload,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get blockAi =>
      $composableBuilder(column: $table.blockAi, builder: (column) => column);

  GeneratedColumn<bool> get blockForwarding => $composableBuilder(
    column: $table.blockForwarding,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get mutualAgreement => $composableBuilder(
    column: $table.mutualAgreement,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get agreedByOther => $composableBuilder(
    column: $table.agreedByOther,
    builder: (column) => column,
  );

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get badgeSeen =>
      $composableBuilder(column: $table.badgeSeen, builder: (column) => column);

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );
}

class $$ChatRulesTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $ChatRulesTable,
          ChatRule,
          $$ChatRulesTableFilterComposer,
          $$ChatRulesTableOrderingComposer,
          $$ChatRulesTableAnnotationComposer,
          $$ChatRulesTableCreateCompanionBuilder,
          $$ChatRulesTableUpdateCompanionBuilder,
          (ChatRule, BaseReferences<_$SgDatabase, $ChatRulesTable, ChatRule>),
          ChatRule,
          PrefetchHooks Function()
        > {
  $$ChatRulesTableTableManager(_$SgDatabase db, $ChatRulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChatRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChatRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChatRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> chatId = const Value.absent(),
                Value<bool> blockExport = const Value.absent(),
                Value<bool> blockAutoDownload = const Value.absent(),
                Value<bool> blockAi = const Value.absent(),
                Value<bool> blockForwarding = const Value.absent(),
                Value<bool> mutualAgreement = const Value.absent(),
                Value<bool> agreedByOther = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<bool> badgeSeen = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChatRulesCompanion(
                chatId: chatId,
                blockExport: blockExport,
                blockAutoDownload: blockAutoDownload,
                blockAi: blockAi,
                blockForwarding: blockForwarding,
                mutualAgreement: mutualAgreement,
                agreedByOther: agreedByOther,
                templateId: templateId,
                badgeSeen: badgeSeen,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String chatId,
                Value<bool> blockExport = const Value.absent(),
                Value<bool> blockAutoDownload = const Value.absent(),
                Value<bool> blockAi = const Value.absent(),
                Value<bool> blockForwarding = const Value.absent(),
                Value<bool> mutualAgreement = const Value.absent(),
                Value<bool> agreedByOther = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<bool> badgeSeen = const Value.absent(),
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => ChatRulesCompanion.insert(
                chatId: chatId,
                blockExport: blockExport,
                blockAutoDownload: blockAutoDownload,
                blockAi: blockAi,
                blockForwarding: blockForwarding,
                mutualAgreement: mutualAgreement,
                agreedByOther: agreedByOther,
                templateId: templateId,
                badgeSeen: badgeSeen,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChatRulesTable, ChatRule>(table),
                  BaseReferences<_$SgDatabase, $ChatRulesTable, ChatRule>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ChatRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $ChatRulesTable,
      ChatRule,
      $$ChatRulesTableFilterComposer,
      $$ChatRulesTableOrderingComposer,
      $$ChatRulesTableAnnotationComposer,
      $$ChatRulesTableCreateCompanionBuilder,
      $$ChatRulesTableUpdateCompanionBuilder,
      (ChatRule, BaseReferences<_$SgDatabase, $ChatRulesTable, ChatRule>),
      ChatRule,
      PrefetchHooks Function()
    >;
typedef $$RuleTemplatesTableCreateCompanionBuilder =
    RuleTemplatesCompanion Function({
      required String id,
      required String name,
      Value<bool> allowForward,
      Value<bool> allowCopy,
      Value<bool> hideFromSearch,
      Value<bool> hideFromAi,
      Value<int?> expireAfterSeconds,
      Value<bool> deleteAfterRead,
      Value<bool> requireUnlock,
      Value<bool> blockExport,
      Value<bool> blockAutoDownload,
      Value<bool> blockAi,
      Value<bool> blockForwarding,
      Value<bool> builtin,
      Value<String?> spaceId,
      required int createdAtMs,
      required int updatedAtMs,
      Value<int> rowid,
    });
typedef $$RuleTemplatesTableUpdateCompanionBuilder =
    RuleTemplatesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<bool> allowForward,
      Value<bool> allowCopy,
      Value<bool> hideFromSearch,
      Value<bool> hideFromAi,
      Value<int?> expireAfterSeconds,
      Value<bool> deleteAfterRead,
      Value<bool> requireUnlock,
      Value<bool> blockExport,
      Value<bool> blockAutoDownload,
      Value<bool> blockAi,
      Value<bool> blockForwarding,
      Value<bool> builtin,
      Value<String?> spaceId,
      Value<int> createdAtMs,
      Value<int> updatedAtMs,
      Value<int> rowid,
    });

class $$RuleTemplatesTableFilterComposer
    extends Composer<_$SgDatabase, $RuleTemplatesTable> {
  $$RuleTemplatesTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get allowForward => $composableBuilder(
    column: $table.allowForward,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get allowCopy => $composableBuilder(
    column: $table.allowCopy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hideFromSearch => $composableBuilder(
    column: $table.hideFromSearch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hideFromAi => $composableBuilder(
    column: $table.hideFromAi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expireAfterSeconds => $composableBuilder(
    column: $table.expireAfterSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleteAfterRead => $composableBuilder(
    column: $table.deleteAfterRead,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get requireUnlock => $composableBuilder(
    column: $table.requireUnlock,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get blockExport => $composableBuilder(
    column: $table.blockExport,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get blockAutoDownload => $composableBuilder(
    column: $table.blockAutoDownload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get blockAi => $composableBuilder(
    column: $table.blockAi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get blockForwarding => $composableBuilder(
    column: $table.blockForwarding,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get builtin => $composableBuilder(
    column: $table.builtin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get spaceId => $composableBuilder(
    column: $table.spaceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RuleTemplatesTableOrderingComposer
    extends Composer<_$SgDatabase, $RuleTemplatesTable> {
  $$RuleTemplatesTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get allowForward => $composableBuilder(
    column: $table.allowForward,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get allowCopy => $composableBuilder(
    column: $table.allowCopy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hideFromSearch => $composableBuilder(
    column: $table.hideFromSearch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hideFromAi => $composableBuilder(
    column: $table.hideFromAi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expireAfterSeconds => $composableBuilder(
    column: $table.expireAfterSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleteAfterRead => $composableBuilder(
    column: $table.deleteAfterRead,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get requireUnlock => $composableBuilder(
    column: $table.requireUnlock,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get blockExport => $composableBuilder(
    column: $table.blockExport,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get blockAutoDownload => $composableBuilder(
    column: $table.blockAutoDownload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get blockAi => $composableBuilder(
    column: $table.blockAi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get blockForwarding => $composableBuilder(
    column: $table.blockForwarding,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get builtin => $composableBuilder(
    column: $table.builtin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get spaceId => $composableBuilder(
    column: $table.spaceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RuleTemplatesTableAnnotationComposer
    extends Composer<_$SgDatabase, $RuleTemplatesTable> {
  $$RuleTemplatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get allowForward => $composableBuilder(
    column: $table.allowForward,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get allowCopy =>
      $composableBuilder(column: $table.allowCopy, builder: (column) => column);

  GeneratedColumn<bool> get hideFromSearch => $composableBuilder(
    column: $table.hideFromSearch,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hideFromAi => $composableBuilder(
    column: $table.hideFromAi,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expireAfterSeconds => $composableBuilder(
    column: $table.expireAfterSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get deleteAfterRead => $composableBuilder(
    column: $table.deleteAfterRead,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get requireUnlock => $composableBuilder(
    column: $table.requireUnlock,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get blockExport => $composableBuilder(
    column: $table.blockExport,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get blockAutoDownload => $composableBuilder(
    column: $table.blockAutoDownload,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get blockAi =>
      $composableBuilder(column: $table.blockAi, builder: (column) => column);

  GeneratedColumn<bool> get blockForwarding => $composableBuilder(
    column: $table.blockForwarding,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get builtin =>
      $composableBuilder(column: $table.builtin, builder: (column) => column);

  GeneratedColumn<String> get spaceId =>
      $composableBuilder(column: $table.spaceId, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );
}

class $$RuleTemplatesTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $RuleTemplatesTable,
          RuleTemplate,
          $$RuleTemplatesTableFilterComposer,
          $$RuleTemplatesTableOrderingComposer,
          $$RuleTemplatesTableAnnotationComposer,
          $$RuleTemplatesTableCreateCompanionBuilder,
          $$RuleTemplatesTableUpdateCompanionBuilder,
          (
            RuleTemplate,
            BaseReferences<_$SgDatabase, $RuleTemplatesTable, RuleTemplate>,
          ),
          RuleTemplate,
          PrefetchHooks Function()
        > {
  $$RuleTemplatesTableTableManager(_$SgDatabase db, $RuleTemplatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RuleTemplatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RuleTemplatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RuleTemplatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<bool> allowForward = const Value.absent(),
                Value<bool> allowCopy = const Value.absent(),
                Value<bool> hideFromSearch = const Value.absent(),
                Value<bool> hideFromAi = const Value.absent(),
                Value<int?> expireAfterSeconds = const Value.absent(),
                Value<bool> deleteAfterRead = const Value.absent(),
                Value<bool> requireUnlock = const Value.absent(),
                Value<bool> blockExport = const Value.absent(),
                Value<bool> blockAutoDownload = const Value.absent(),
                Value<bool> blockAi = const Value.absent(),
                Value<bool> blockForwarding = const Value.absent(),
                Value<bool> builtin = const Value.absent(),
                Value<String?> spaceId = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RuleTemplatesCompanion(
                id: id,
                name: name,
                allowForward: allowForward,
                allowCopy: allowCopy,
                hideFromSearch: hideFromSearch,
                hideFromAi: hideFromAi,
                expireAfterSeconds: expireAfterSeconds,
                deleteAfterRead: deleteAfterRead,
                requireUnlock: requireUnlock,
                blockExport: blockExport,
                blockAutoDownload: blockAutoDownload,
                blockAi: blockAi,
                blockForwarding: blockForwarding,
                builtin: builtin,
                spaceId: spaceId,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<bool> allowForward = const Value.absent(),
                Value<bool> allowCopy = const Value.absent(),
                Value<bool> hideFromSearch = const Value.absent(),
                Value<bool> hideFromAi = const Value.absent(),
                Value<int?> expireAfterSeconds = const Value.absent(),
                Value<bool> deleteAfterRead = const Value.absent(),
                Value<bool> requireUnlock = const Value.absent(),
                Value<bool> blockExport = const Value.absent(),
                Value<bool> blockAutoDownload = const Value.absent(),
                Value<bool> blockAi = const Value.absent(),
                Value<bool> blockForwarding = const Value.absent(),
                Value<bool> builtin = const Value.absent(),
                Value<String?> spaceId = const Value.absent(),
                required int createdAtMs,
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => RuleTemplatesCompanion.insert(
                id: id,
                name: name,
                allowForward: allowForward,
                allowCopy: allowCopy,
                hideFromSearch: hideFromSearch,
                hideFromAi: hideFromAi,
                expireAfterSeconds: expireAfterSeconds,
                deleteAfterRead: deleteAfterRead,
                requireUnlock: requireUnlock,
                blockExport: blockExport,
                blockAutoDownload: blockAutoDownload,
                blockAi: blockAi,
                blockForwarding: blockForwarding,
                builtin: builtin,
                spaceId: spaceId,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RuleTemplatesTable, RuleTemplate>(table),
                  BaseReferences<
                    _$SgDatabase,
                    $RuleTemplatesTable,
                    RuleTemplate
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RuleTemplatesTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $RuleTemplatesTable,
      RuleTemplate,
      $$RuleTemplatesTableFilterComposer,
      $$RuleTemplatesTableOrderingComposer,
      $$RuleTemplatesTableAnnotationComposer,
      $$RuleTemplatesTableCreateCompanionBuilder,
      $$RuleTemplatesTableUpdateCompanionBuilder,
      (
        RuleTemplate,
        BaseReferences<_$SgDatabase, $RuleTemplatesTable, RuleTemplate>,
      ),
      RuleTemplate,
      PrefetchHooks Function()
    >;
typedef $$TransliterationIndexTableCreateCompanionBuilder =
    TransliterationIndexCompanion Function({
      required String term,
      required String normalized,
      required String source,
      required String lang,
      required String groupKey,
      Value<int> rowid,
    });
typedef $$TransliterationIndexTableUpdateCompanionBuilder =
    TransliterationIndexCompanion Function({
      Value<String> term,
      Value<String> normalized,
      Value<String> source,
      Value<String> lang,
      Value<String> groupKey,
      Value<int> rowid,
    });

class $$TransliterationIndexTableFilterComposer
    extends Composer<_$SgDatabase, $TransliterationIndexTable> {
  $$TransliterationIndexTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get term => $composableBuilder(
    column: $table.term,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get normalized => $composableBuilder(
    column: $table.normalized,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lang => $composableBuilder(
    column: $table.lang,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupKey => $composableBuilder(
    column: $table.groupKey,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TransliterationIndexTableOrderingComposer
    extends Composer<_$SgDatabase, $TransliterationIndexTable> {
  $$TransliterationIndexTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get term => $composableBuilder(
    column: $table.term,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get normalized => $composableBuilder(
    column: $table.normalized,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lang => $composableBuilder(
    column: $table.lang,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupKey => $composableBuilder(
    column: $table.groupKey,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TransliterationIndexTableAnnotationComposer
    extends Composer<_$SgDatabase, $TransliterationIndexTable> {
  $$TransliterationIndexTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get term =>
      $composableBuilder(column: $table.term, builder: (column) => column);

  GeneratedColumn<String> get normalized => $composableBuilder(
    column: $table.normalized,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get lang =>
      $composableBuilder(column: $table.lang, builder: (column) => column);

  GeneratedColumn<String> get groupKey =>
      $composableBuilder(column: $table.groupKey, builder: (column) => column);
}

class $$TransliterationIndexTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $TransliterationIndexTable,
          TransliterationIndexData,
          $$TransliterationIndexTableFilterComposer,
          $$TransliterationIndexTableOrderingComposer,
          $$TransliterationIndexTableAnnotationComposer,
          $$TransliterationIndexTableCreateCompanionBuilder,
          $$TransliterationIndexTableUpdateCompanionBuilder,
          (
            TransliterationIndexData,
            BaseReferences<
              _$SgDatabase,
              $TransliterationIndexTable,
              TransliterationIndexData
            >,
          ),
          TransliterationIndexData,
          PrefetchHooks Function()
        > {
  $$TransliterationIndexTableTableManager(
    _$SgDatabase db,
    $TransliterationIndexTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransliterationIndexTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransliterationIndexTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$TransliterationIndexTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> term = const Value.absent(),
                Value<String> normalized = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> lang = const Value.absent(),
                Value<String> groupKey = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransliterationIndexCompanion(
                term: term,
                normalized: normalized,
                source: source,
                lang: lang,
                groupKey: groupKey,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String term,
                required String normalized,
                required String source,
                required String lang,
                required String groupKey,
                Value<int> rowid = const Value.absent(),
              }) => TransliterationIndexCompanion.insert(
                term: term,
                normalized: normalized,
                source: source,
                lang: lang,
                groupKey: groupKey,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $TransliterationIndexTable,
                    TransliterationIndexData
                  >(table),
                  BaseReferences<
                    _$SgDatabase,
                    $TransliterationIndexTable,
                    TransliterationIndexData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TransliterationIndexTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $TransliterationIndexTable,
      TransliterationIndexData,
      $$TransliterationIndexTableFilterComposer,
      $$TransliterationIndexTableOrderingComposer,
      $$TransliterationIndexTableAnnotationComposer,
      $$TransliterationIndexTableCreateCompanionBuilder,
      $$TransliterationIndexTableUpdateCompanionBuilder,
      (
        TransliterationIndexData,
        BaseReferences<
          _$SgDatabase,
          $TransliterationIndexTable,
          TransliterationIndexData
        >,
      ),
      TransliterationIndexData,
      PrefetchHooks Function()
    >;
typedef $$SavedSearchesTableCreateCompanionBuilder =
    SavedSearchesCompanion Function({
      required String id,
      required String name,
      required String query,
      required String filtersJson,
      Value<bool> pinnedToToday,
      required int createdAtMs,
      Value<int> rowid,
    });
typedef $$SavedSearchesTableUpdateCompanionBuilder =
    SavedSearchesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> query,
      Value<String> filtersJson,
      Value<bool> pinnedToToday,
      Value<int> createdAtMs,
      Value<int> rowid,
    });

class $$SavedSearchesTableFilterComposer
    extends Composer<_$SgDatabase, $SavedSearchesTable> {
  $$SavedSearchesTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get query => $composableBuilder(
    column: $table.query,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filtersJson => $composableBuilder(
    column: $table.filtersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get pinnedToToday => $composableBuilder(
    column: $table.pinnedToToday,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SavedSearchesTableOrderingComposer
    extends Composer<_$SgDatabase, $SavedSearchesTable> {
  $$SavedSearchesTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get query => $composableBuilder(
    column: $table.query,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filtersJson => $composableBuilder(
    column: $table.filtersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get pinnedToToday => $composableBuilder(
    column: $table.pinnedToToday,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SavedSearchesTableAnnotationComposer
    extends Composer<_$SgDatabase, $SavedSearchesTable> {
  $$SavedSearchesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get query =>
      $composableBuilder(column: $table.query, builder: (column) => column);

  GeneratedColumn<String> get filtersJson => $composableBuilder(
    column: $table.filtersJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get pinnedToToday => $composableBuilder(
    column: $table.pinnedToToday,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );
}

class $$SavedSearchesTableTableManager
    extends
        RootTableManager<
          _$SgDatabase,
          $SavedSearchesTable,
          SavedSearche,
          $$SavedSearchesTableFilterComposer,
          $$SavedSearchesTableOrderingComposer,
          $$SavedSearchesTableAnnotationComposer,
          $$SavedSearchesTableCreateCompanionBuilder,
          $$SavedSearchesTableUpdateCompanionBuilder,
          (
            SavedSearche,
            BaseReferences<_$SgDatabase, $SavedSearchesTable, SavedSearche>,
          ),
          SavedSearche,
          PrefetchHooks Function()
        > {
  $$SavedSearchesTableTableManager(_$SgDatabase db, $SavedSearchesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedSearchesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedSearchesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedSearchesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> query = const Value.absent(),
                Value<String> filtersJson = const Value.absent(),
                Value<bool> pinnedToToday = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SavedSearchesCompanion(
                id: id,
                name: name,
                query: query,
                filtersJson: filtersJson,
                pinnedToToday: pinnedToToday,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String query,
                required String filtersJson,
                Value<bool> pinnedToToday = const Value.absent(),
                required int createdAtMs,
                Value<int> rowid = const Value.absent(),
              }) => SavedSearchesCompanion.insert(
                id: id,
                name: name,
                query: query,
                filtersJson: filtersJson,
                pinnedToToday: pinnedToToday,
                createdAtMs: createdAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SavedSearchesTable, SavedSearche>(table),
                  BaseReferences<
                    _$SgDatabase,
                    $SavedSearchesTable,
                    SavedSearche
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SavedSearchesTableProcessedTableManager =
    ProcessedTableManager<
      _$SgDatabase,
      $SavedSearchesTable,
      SavedSearche,
      $$SavedSearchesTableFilterComposer,
      $$SavedSearchesTableOrderingComposer,
      $$SavedSearchesTableAnnotationComposer,
      $$SavedSearchesTableCreateCompanionBuilder,
      $$SavedSearchesTableUpdateCompanionBuilder,
      (
        SavedSearche,
        BaseReferences<_$SgDatabase, $SavedSearchesTable, SavedSearche>,
      ),
      SavedSearche,
      PrefetchHooks Function()
    >;

class $SgDatabaseManager {
  final _$SgDatabase _db;
  $SgDatabaseManager(this._db);
  $$ChatsTableTableManager get chats =>
      $$ChatsTableTableManager(_db, _db.chats);
  $$MessagesTableTableManager get messages =>
      $$MessagesTableTableManager(_db, _db.messages);
  $$OutboxEntriesTableTableManager get outboxEntries =>
      $$OutboxEntriesTableTableManager(_db, _db.outboxEntries);
  $$SecurityAlertsTableTableManager get securityAlerts =>
      $$SecurityAlertsTableTableManager(_db, _db.securityAlerts);
  $$DatabaseCheckStatesTableTableManager get databaseCheckStates =>
      $$DatabaseCheckStatesTableTableManager(_db, _db.databaseCheckStates);
  $$ComposerJournalsTableTableManager get composerJournals =>
      $$ComposerJournalsTableTableManager(_db, _db.composerJournals);
  $$LocalAccountsTableTableManager get localAccounts =>
      $$LocalAccountsTableTableManager(_db, _db.localAccounts);
  $$AgeProfilesTableTableManager get ageProfiles =>
      $$AgeProfilesTableTableManager(_db, _db.ageProfiles);
  $$ProfilesTableTableManager get profiles =>
      $$ProfilesTableTableManager(_db, _db.profiles);
  $$StatusesTableTableManager get statuses =>
      $$StatusesTableTableManager(_db, _db.statuses);
  $$RecoveryKeysTableTableManager get recoveryKeys =>
      $$RecoveryKeysTableTableManager(_db, _db.recoveryKeys);
  $$ContactsTableTableManager get contacts =>
      $$ContactsTableTableManager(_db, _db.contacts);
  $$MessageSessionsTableTableManager get messageSessions =>
      $$MessageSessionsTableTableManager(_db, _db.messageSessions);
  $$ChatFoldersTableTableManager get chatFolders =>
      $$ChatFoldersTableTableManager(_db, _db.chatFolders);
  $$SpacePrefsTableTableManager get spacePrefs =>
      $$SpacePrefsTableTableManager(_db, _db.spacePrefs);
  $$LinkPreviewsTableTableManager get linkPreviews =>
      $$LinkPreviewsTableTableManager(_db, _db.linkPreviews);
  $$RecentSearchesTableTableManager get recentSearches =>
      $$RecentSearchesTableTableManager(_db, _db.recentSearches);
  $$SettingOverridesTableTableManager get settingOverrides =>
      $$SettingOverridesTableTableManager(_db, _db.settingOverrides);
  $$ScheduledMessagesTableTableManager get scheduledMessages =>
      $$ScheduledMessagesTableTableManager(_db, _db.scheduledMessages);
  $$MessageRemindersTableTableManager get messageReminders =>
      $$MessageRemindersTableTableManager(_db, _db.messageReminders);
  $$MessageReceiptsTableTableManager get messageReceipts =>
      $$MessageReceiptsTableTableManager(_db, _db.messageReceipts);
  $$ChatLabelsTableTableManager get chatLabels =>
      $$ChatLabelsTableTableManager(_db, _db.chatLabels);
  $$ChatLabelLinksTableTableManager get chatLabelLinks =>
      $$ChatLabelLinksTableTableManager(_db, _db.chatLabelLinks);
  $$MessageStarsTableTableManager get messageStars =>
      $$MessageStarsTableTableManager(_db, _db.messageStars);
  $$PinnedMessagesTableTableManager get pinnedMessages =>
      $$PinnedMessagesTableTableManager(_db, _db.pinnedMessages);
  $$PersonasTableTableManager get personas =>
      $$PersonasTableTableManager(_db, _db.personas);
  $$ChatPersonasTableTableManager get chatPersonas =>
      $$ChatPersonasTableTableManager(_db, _db.chatPersonas);
  $$BurnerUsernamesTableTableManager get burnerUsernames =>
      $$BurnerUsernamesTableTableManager(_db, _db.burnerUsernames);
  $$SavedItemsTableTableManager get savedItems =>
      $$SavedItemsTableTableManager(_db, _db.savedItems);
  $$SavedItemTagsTableTableManager get savedItemTags =>
      $$SavedItemTagsTableTableManager(_db, _db.savedItemTags);
  $$MediaAttachmentsTableTableManager get mediaAttachments =>
      $$MediaAttachmentsTableTableManager(_db, _db.mediaAttachments);
  $$MessageRulesTableTableManager get messageRules =>
      $$MessageRulesTableTableManager(_db, _db.messageRules);
  $$ChatRulesTableTableManager get chatRules =>
      $$ChatRulesTableTableManager(_db, _db.chatRules);
  $$RuleTemplatesTableTableManager get ruleTemplates =>
      $$RuleTemplatesTableTableManager(_db, _db.ruleTemplates);
  $$TransliterationIndexTableTableManager get transliterationIndex =>
      $$TransliterationIndexTableTableManager(_db, _db.transliterationIndex);
  $$SavedSearchesTableTableManager get savedSearches =>
      $$SavedSearchesTableTableManager(_db, _db.savedSearches);
}
