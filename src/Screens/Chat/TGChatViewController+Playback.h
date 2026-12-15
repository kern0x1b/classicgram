#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Playback) <TGExternalPlayback>
- (void)externalPlaybackNext;
- (void)musicPlayerStateChanged;
- (void)musicPlayerProgressed;
- (void)audioTagsArrived:(TGAudioMetadataChangedPayload *)payload;
- (int64_t)playingMessageId;
- (CGFloat)playedFraction;

@end
