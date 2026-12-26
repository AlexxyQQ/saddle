import 'package:freezed_annotation/freezed_annotation.dart';

part 'social_counts.freezed.dart';

@freezed
abstract class SocialCounts with _$SocialCounts {
  const factory SocialCounts({
    @Default(0) int whatsappMessages,
    @Default(0) int whatsappChats,
    @Default(0) int facebook,
    @Default(0) int instagram,
  }) = _SocialCounts;
}
