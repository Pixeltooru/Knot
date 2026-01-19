/// Модель данных для MHP2 сообщений
class MHP2MessageData {
  final String id;
  final String from;
  final String? to;
  final int? chatId;
  final String content;
  final DateTime timestamp;
  final int priority;
  final String messageType;
  final Map<String, dynamic>? metadata;
  final List<Map<String, dynamic>>? attachments;
  
  const MHP2MessageData({
    required this.id,
    required this.from,
    this.to,
    this.chatId,
    required this.content,
    required this.timestamp,
    this.priority = 0,
    this.messageType = 'text',
    this.metadata,
    this.attachments,
  });
  
  /// Создание из JSON данных MHP2
  factory MHP2MessageData.fromJson(Map<String, dynamic> json) {
    return MHP2MessageData(
      id: json['message_id'] ?? '',
      from: json['from'] ?? '',
      to: json['to'],
      chatId: json['chat_id'],
      content: json['payload']?['ciphertext'] ?? '', // Зашифрованное содержимое
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        json['timestamp'] ?? DateTime.now().millisecondsSinceEpoch,
      ),
      priority: json['priority'] ?? 0,
      messageType: json['message_type'] ?? 'text',
      metadata: json['metadata'],
      attachments: json['attachments']?.cast<Map<String, dynamic>>(),
    );
  }
  
  /// Преобразование в JSON для отправки
  Map<String, dynamic> toJson() {
    return {
      'message_id': id,
      'from': from,
      if (to != null) 'to': to,
      if (chatId != null) 'chat_id': chatId,
      'payload': {
        'ciphertext': content,
      },
      'timestamp': timestamp.millisecondsSinceEpoch,
      'priority': priority,
      'message_type': messageType,
      if (metadata != null) 'metadata': metadata,
      if (attachments != null) 'attachments': attachments,
    };
  }
  
  /// Проверка типов сообщений
  bool get isTextMessage => messageType == 'text';
  bool get isImageMessage => messageType == 'image';
  bool get isVideoMessage => messageType == 'video';
  bool get isAudioMessage => messageType == 'audio';
  bool get isFileMessage => messageType == 'file';
  bool get isSystemMessage => messageType == 'system';
  
  /// Проверка на личное сообщение
  bool get isDirectMessage => to != null && chatId == null;
  
  /// Проверка на групповое сообщение
  bool get isGroupMessage => chatId != null && to == null;
  
  /// Копирование с изменениями
  MHP2MessageData copyWith({
    String? id,
    String? from,
    String? to,
    int? chatId,
    String? content,
    DateTime? timestamp,
    int? priority,
    String? messageType,
    Map<String, dynamic>? metadata,
    List<Map<String, dynamic>>? attachments,
  }) {
    return MHP2MessageData(
      id: id ?? this.id,
      from: from ?? this.from,
      to: to ?? this.to,
      chatId: chatId ?? this.chatId,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      priority: priority ?? this.priority,
      messageType: messageType ?? this.messageType,
      metadata: metadata ?? this.metadata,
      attachments: attachments ?? this.attachments,
    );
  }
  
  @override
  String toString() {
    return 'MHP2MessageData(id: $id, from: $from, to: $to, chatId: $chatId, '
           'messageType: $messageType, priority: $priority, timestamp: $timestamp)';
  }
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    
    return other is MHP2MessageData &&
        other.id == id &&
        other.from == from &&
        other.to == to &&
        other.chatId == chatId &&
        other.content == content &&
        other.timestamp == timestamp &&
        other.priority == priority &&
        other.messageType == messageType;
  }
  
  @override
  int get hashCode {
    return id.hashCode ^
        from.hashCode ^
        to.hashCode ^
        chatId.hashCode ^
        content.hashCode ^
        timestamp.hashCode ^
        priority.hashCode ^
        messageType.hashCode;
  }
}

/// Модель для подготовки сообщения (Фаза 1 MHP2)
class MHP2MessagePrepare {
  final String? recipientUniqueId;
  final int? chatId;
  final int contentSize;
  final String messageType;
  final int priority;
  final String sessionTag;
  final Map<String, dynamic> metadata;
  final List<Map<String, dynamic>>? attachments;
  
  const MHP2MessagePrepare({
    this.recipientUniqueId,
    this.chatId,
    required this.contentSize,
    this.messageType = 'text',
    this.priority = 0,
    required this.sessionTag,
    this.metadata = const {'device': 'mobile'},
    this.attachments,
  });
  
  /// Преобразование в JSON для отправки
  Map<String, dynamic> toJson() {
    return {
      'type': 'message_prepare',
      'to': recipientUniqueId,
      'chat_id': chatId,
      'content_size': contentSize,
      'message_type': messageType,
      'priority': priority,
      'session_tag': sessionTag,
      'metadata': metadata,
      if (attachments != null) 'attachments': attachments,
    };
  }
}

/// Модель для отправки сообщения (Фаза 2 MHP2)
class MHP2MessageSend {
  final String messageId;
  final String encryptedPayload;
  final int timestamp;
  final bool isBackground;
  final bool fromCM;
  
  const MHP2MessageSend({
    required this.messageId,
    required this.encryptedPayload,
    required this.timestamp,
    this.isBackground = false,
    this.fromCM = false,
  });
  
  /// Преобразование в JSON для отправки
  Map<String, dynamic> toJson() {
    return {
      'type': 'message_send',
      'message_id': messageId,
      'payload': {
        'ciphertext': encryptedPayload,
      },
      'timestamp': timestamp,
      'is_background': isBackground,
      'from_cm': fromCM,
    };
  }
}

/// Модель ответа на подготовку сообщения
class MHP2MessageReady {
  final bool ready;
  final String? messageId;
  final String? error;
  
  const MHP2MessageReady({
    required this.ready,
    this.messageId,
    this.error,
  });
  
  factory MHP2MessageReady.fromJson(Map<String, dynamic> json) {
    return MHP2MessageReady(
      ready: json['ready'] ?? false,
      messageId: json['message_id'],
      error: json['error'],
    );
  }
}

/// Модель подтверждения сообщения
class MHP2MessageAck {
  final String status;
  final String? messageId;
  final String? error;
  
  const MHP2MessageAck({
    required this.status,
    this.messageId,
    this.error,
  });
  
  factory MHP2MessageAck.fromJson(Map<String, dynamic> json) {
    return MHP2MessageAck(
      status: json['status'] ?? 'unknown',
      messageId: json['message_id'],
      error: json['error'],
    );
  }
  
  bool get isAccepted => status == 'accepted';
  bool get isRejected => status == 'rejected';
}