import 'package:equatable/equatable.dart';

final class AnalyticsIdentity extends Equatable {
  const AnalyticsIdentity({required this.anonymousId, this.userId});

  final String anonymousId;

  final String? userId;

  bool get isAnonymous => userId == null;

  AnalyticsIdentity withUser({required String? userId}) =>
      AnalyticsIdentity(anonymousId: anonymousId, userId: userId);

  @override
  List<Object?> get props => [anonymousId, userId];

  @override
  String toString() => 'AnalyticsIdentity(<redacted>)';
}
