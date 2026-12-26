import 'dart:async';

import 'package:injectable/injectable.dart';

import '../domain/entities/message_counts.dart';
import '../domain/message_counts_store.dart';

@LazySingleton(as: IMessageCountsStore)
class InMemoryMessageCountsStore implements IMessageCountsStore {
  final _changes = StreamController<MessageCounts>.broadcast(sync: true);
  MessageCounts _current = const MessageCounts();

  @override
  MessageCounts get current => _current;

  @override
  Stream<MessageCounts> get changes => _changes.stream;

  @override
  void update({required MessageCounts counts}) {
    if (_current == counts) {
      return;
    }
    _current = counts;
    _changes.add(counts);
  }
}
