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
  @override
  List<GeneratedColumn> get $columns => [id, title, createdAt, updatedAt];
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
  const Chat({
    required this.id,
    this.title,
    required this.createdAt,
    required this.updatedAt,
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
    };
  }

  Chat copyWith({
    String? id,
    Value<String?> title = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => Chat(
    id: id ?? this.id,
    title: title.present ? title.value : this.title,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Chat copyWithCompanion(ChatsCompanion data) {
    return Chat(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Chat(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, title, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Chat &&
          other.id == this.id &&
          other.title == this.title &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ChatsCompanion extends UpdateCompanion<Chat> {
  final Value<String> id;
  final Value<String?> title;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const ChatsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChatsCompanion.insert({
    required String id,
    this.title = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Chat> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChatsCompanion copyWith({
    Value<String>? id,
    Value<String?>? title,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return ChatsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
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
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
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
  @override
  List<GeneratedColumn> get $columns => [id, chatId, payload, state, createdAt];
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
  const Message({
    required this.id,
    required this.chatId,
    required this.payload,
    required this.state,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['chat_id'] = Variable<String>(chatId);
    map['payload'] = Variable<Uint8List>(payload);
    map['state'] = Variable<String>(state);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  MessagesCompanion toCompanion(bool nullToAbsent) {
    return MessagesCompanion(
      id: Value(id),
      chatId: Value(chatId),
      payload: Value(payload),
      state: Value(state),
      createdAt: Value(createdAt),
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
    };
  }

  Message copyWith({
    String? id,
    String? chatId,
    Uint8List? payload,
    String? state,
    int? createdAt,
  }) => Message(
    id: id ?? this.id,
    chatId: chatId ?? this.chatId,
    payload: payload ?? this.payload,
    state: state ?? this.state,
    createdAt: createdAt ?? this.createdAt,
  );
  Message copyWithCompanion(MessagesCompanion data) {
    return Message(
      id: data.id.present ? data.id.value : this.id,
      chatId: data.chatId.present ? data.chatId.value : this.chatId,
      payload: data.payload.present ? data.payload.value : this.payload,
      state: data.state.present ? data.state.value : this.state,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Message(')
          ..write('id: $id, ')
          ..write('chatId: $chatId, ')
          ..write('payload: $payload, ')
          ..write('state: $state, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    chatId,
    $driftBlobEquality.hash(payload),
    state,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Message &&
          other.id == this.id &&
          other.chatId == this.chatId &&
          $driftBlobEquality.equals(other.payload, this.payload) &&
          other.state == this.state &&
          other.createdAt == this.createdAt);
}

class MessagesCompanion extends UpdateCompanion<Message> {
  final Value<String> id;
  final Value<String> chatId;
  final Value<Uint8List> payload;
  final Value<String> state;
  final Value<int> createdAt;
  final Value<int> rowid;
  const MessagesCompanion({
    this.id = const Value.absent(),
    this.chatId = const Value.absent(),
    this.payload = const Value.absent(),
    this.state = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MessagesCompanion.insert({
    required String id,
    required String chatId,
    required Uint8List payload,
    required String state,
    required int createdAt,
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
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (chatId != null) 'chat_id': chatId,
      if (payload != null) 'payload': payload,
      if (state != null) 'state': state,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MessagesCompanion copyWith({
    Value<String>? id,
    Value<String>? chatId,
    Value<Uint8List>? payload,
    Value<String>? state,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return MessagesCompanion(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      payload: payload ?? this.payload,
      state: state ?? this.state,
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
  @override
  List<GeneratedColumn> get $columns => [
    messageId,
    chatId,
    payload,
    attempts,
    nextAttemptAt,
    createdAt,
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
  const OutboxEntry({
    required this.messageId,
    required this.chatId,
    required this.payload,
    required this.attempts,
    required this.nextAttemptAt,
    required this.createdAt,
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
    };
  }

  OutboxEntry copyWith({
    String? messageId,
    String? chatId,
    Uint8List? payload,
    int? attempts,
    int? nextAttemptAt,
    int? createdAt,
  }) => OutboxEntry(
    messageId: messageId ?? this.messageId,
    chatId: chatId ?? this.chatId,
    payload: payload ?? this.payload,
    attempts: attempts ?? this.attempts,
    nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
    createdAt: createdAt ?? this.createdAt,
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
          ..write('createdAt: $createdAt')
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
          other.createdAt == this.createdAt);
}

class OutboxEntriesCompanion extends UpdateCompanion<OutboxEntry> {
  final Value<String> messageId;
  final Value<String> chatId;
  final Value<Uint8List> payload;
  final Value<int> attempts;
  final Value<int> nextAttemptAt;
  final Value<int> createdAt;
  final Value<int> rowid;
  const OutboxEntriesCompanion({
    this.messageId = const Value.absent(),
    this.chatId = const Value.absent(),
    this.payload = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutboxEntriesCompanion.insert({
    required String messageId,
    required String chatId,
    required Uint8List payload,
    this.attempts = const Value.absent(),
    required int nextAttemptAt,
    required int createdAt,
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
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (messageId != null) 'message_id': messageId,
      if (chatId != null) 'chat_id': chatId,
      if (payload != null) 'payload': payload,
      if (attempts != null) 'attempts': attempts,
      if (nextAttemptAt != null) 'next_attempt_at': nextAttemptAt,
      if (createdAt != null) 'created_at': createdAt,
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
    Value<int>? rowid,
  }) {
    return OutboxEntriesCompanion(
      messageId: messageId ?? this.messageId,
      chatId: chatId ?? this.chatId,
      payload: payload ?? this.payload,
      attempts: attempts ?? this.attempts,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
      createdAt: createdAt ?? this.createdAt,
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
  @override
  List<GeneratedColumn> get $columns => [
    chatId,
    body,
    replyToId,
    attachmentsJson,
    updatedAt,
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
  const ComposerJournal({
    required this.chatId,
    required this.body,
    this.replyToId,
    required this.attachmentsJson,
    required this.updatedAt,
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
    };
  }

  ComposerJournal copyWith({
    String? chatId,
    String? body,
    Value<String?> replyToId = const Value.absent(),
    String? attachmentsJson,
    int? updatedAt,
  }) => ComposerJournal(
    chatId: chatId ?? this.chatId,
    body: body ?? this.body,
    replyToId: replyToId.present ? replyToId.value : this.replyToId,
    attachmentsJson: attachmentsJson ?? this.attachmentsJson,
    updatedAt: updatedAt ?? this.updatedAt,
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
    );
  }

  @override
  String toString() {
    return (StringBuffer('ComposerJournal(')
          ..write('chatId: $chatId, ')
          ..write('body: $body, ')
          ..write('replyToId: $replyToId, ')
          ..write('attachmentsJson: $attachmentsJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(chatId, body, replyToId, attachmentsJson, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ComposerJournal &&
          other.chatId == this.chatId &&
          other.body == this.body &&
          other.replyToId == this.replyToId &&
          other.attachmentsJson == this.attachmentsJson &&
          other.updatedAt == this.updatedAt);
}

class ComposerJournalsCompanion extends UpdateCompanion<ComposerJournal> {
  final Value<String> chatId;
  final Value<String> body;
  final Value<String?> replyToId;
  final Value<String> attachmentsJson;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const ComposerJournalsCompanion({
    this.chatId = const Value.absent(),
    this.body = const Value.absent(),
    this.replyToId = const Value.absent(),
    this.attachmentsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ComposerJournalsCompanion.insert({
    required String chatId,
    required String body,
    this.replyToId = const Value.absent(),
    required String attachmentsJson,
    required int updatedAt,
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
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (chatId != null) 'chat_id': chatId,
      if (body != null) 'body': body,
      if (replyToId != null) 'reply_to_id': replyToId,
      if (attachmentsJson != null) 'attachments_json': attachmentsJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ComposerJournalsCompanion copyWith({
    Value<String>? chatId,
    Value<String>? body,
    Value<String?>? replyToId,
    Value<String>? attachmentsJson,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return ComposerJournalsCompanion(
      chatId: chatId ?? this.chatId,
      body: body ?? this.body,
      replyToId: replyToId ?? this.replyToId,
      attachmentsJson: attachmentsJson ?? this.attachmentsJson,
      updatedAt: updatedAt ?? this.updatedAt,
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
          ..write('createdAtMs: $createdAtMs')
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
          other.createdAtMs == this.createdAtMs);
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
          ..write('createdAtMs: $createdAtMs')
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
  ]);
}

typedef $$ChatsTableCreateCompanionBuilder = ChatsCompanion Function({
  required String id,
  Value<String?> title,
  required int createdAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$ChatsTableUpdateCompanionBuilder = ChatsCompanion Function({
  Value<String> id,
  Value<String?> title,
  Value<int> createdAt,
  Value<int> updatedAt,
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
          PrefetchHooks Function({bool messagesRefs})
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
                Value<int> rowid = const Value.absent(),
              }) => ChatsCompanion(
                id: id,
                title: title,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> title = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ChatsCompanion.insert(
                id: id,
                title: title,
                createdAt: createdAt,
                updatedAt: updatedAt,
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
          prefetchHooksCallback: ({messagesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (messagesRefs) db.messages],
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
                          $$ChatsTableReferences(db, table, p0).messagesRefs,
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
      PrefetchHooks Function({bool messagesRefs})
    >;
typedef $$MessagesTableCreateCompanionBuilder = MessagesCompanion Function({
  required String id,
  required String chatId,
  required Uint8List payload,
  required String state,
  required int createdAt,
  Value<int> rowid,
});
typedef $$MessagesTableUpdateCompanionBuilder = MessagesCompanion Function({
  Value<String> id,
  Value<String> chatId,
  Value<Uint8List> payload,
  Value<String> state,
  Value<int> createdAt,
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
          PrefetchHooks Function({bool chatId, bool outboxEntriesRefs})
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
                Value<int> rowid = const Value.absent(),
              }) => MessagesCompanion(
                id: id,
                chatId: chatId,
                payload: payload,
                state: state,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String chatId,
                required Uint8List payload,
                required String state,
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => MessagesCompanion.insert(
                id: id,
                chatId: chatId,
                payload: payload,
                state: state,
                createdAt: createdAt,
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
          prefetchHooksCallback: ({chatId = false, outboxEntriesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (outboxEntriesRefs) db.outboxEntries,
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
                        referencedTable: $$MessagesTableReferences._chatIdTable(
                          db,
                        ),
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
                      managerFromTypedResult: (p0) => $$MessagesTableReferences(
                        db,
                        table,
                        p0,
                      ).outboxEntriesRefs,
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
      PrefetchHooks Function({bool chatId, bool outboxEntriesRefs})
    >;
typedef $$OutboxEntriesTableCreateCompanionBuilder =
    OutboxEntriesCompanion Function({
      required String messageId,
      required String chatId,
      required Uint8List payload,
      Value<int> attempts,
      required int nextAttemptAt,
      required int createdAt,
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
                Value<int> rowid = const Value.absent(),
              }) => OutboxEntriesCompanion(
                messageId: messageId,
                chatId: chatId,
                payload: payload,
                attempts: attempts,
                nextAttemptAt: nextAttemptAt,
                createdAt: createdAt,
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
                Value<int> rowid = const Value.absent(),
              }) => OutboxEntriesCompanion.insert(
                messageId: messageId,
                chatId: chatId,
                payload: payload,
                attempts: attempts,
                nextAttemptAt: nextAttemptAt,
                createdAt: createdAt,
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
      Value<int> rowid,
    });
typedef $$ComposerJournalsTableUpdateCompanionBuilder =
    ComposerJournalsCompanion Function({
      Value<String> chatId,
      Value<String> body,
      Value<String?> replyToId,
      Value<String> attachmentsJson,
      Value<int> updatedAt,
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
                Value<int> rowid = const Value.absent(),
              }) => ComposerJournalsCompanion(
                chatId: chatId,
                body: body,
                replyToId: replyToId,
                attachmentsJson: attachmentsJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String chatId,
                required String body,
                Value<String?> replyToId = const Value.absent(),
                required String attachmentsJson,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ComposerJournalsCompanion.insert(
                chatId: chatId,
                body: body,
                replyToId: replyToId,
                attachmentsJson: attachmentsJson,
                updatedAt: updatedAt,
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
}
