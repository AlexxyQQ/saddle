import '../../domain/entities/social_counts.dart';
import '../../domain/enums/vehicle_model.dart';
import 'frame_builder.dart';
import 'frame_checksum.dart';
import 'frame_ids.dart';

abstract final class SocialFrames {
  static List<int>? encode({
    required VehicleModel model,
    required SocialCounts counts,
  }) {
    if (!model.capabilities.socialFrame) {
      return null;
    }
    final whatsapp = counts.whatsappMessages == 0
        ? 0
        : (counts.whatsappMessages & 0x1F) << 3 | counts.whatsappChats & 0x07;
    final facebook = counts.facebook == 0
        ? 0
        : (counts.facebook & 0x0F) << 4 | counts.facebook & 0x0F;
    return FrameChecksum.apply(
      frame: FrameBuilder.frame(
        start: FrameIds.start,
        did: FrameIds.social,
        payload: [whatsapp, facebook, counts.instagram & 0xFF],
      ),
    );
  }
}
