import 'entities/message_counts.dart';

abstract interface class IMessageCountsStore {
  MessageCounts get current;

  Stream<MessageCounts> get changes;

  void update({required MessageCounts counts});
}
