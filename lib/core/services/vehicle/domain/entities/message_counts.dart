import 'package:freezed_annotation/freezed_annotation.dart';

import 'social_counts.dart';

part 'message_counts.freezed.dart';

@freezed
abstract class MessageCounts with _$MessageCounts {
  const factory MessageCounts({
    @Default(SocialCounts()) SocialCounts social,
    @Default(0) int unreadSms,
  }) = _MessageCounts;
}
