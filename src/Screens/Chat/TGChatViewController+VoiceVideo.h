#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (VoiceVideo)
- (void)inputChanged;
- (void)updateComposerButtons;
- (void)recordStart;
- (void)recordCancel;
- (void)recordFinish;
- (void)stopVideoNote;
- (void)stopVideoNoteKeepingBar:(BOOL)keepBar;
- (void)startVideoNoteRing;
- (void)startVideoNoteRingResumingAtCurrentPosition;
- (void)startVideoNoteRingFromFraction:(double)fromFraction duration:(NSTimeInterval)duration;
- (void)pauseVideoNoteRing;
- (void)resumeVideoNoteRing;
- (void)videoNoteTicked;
- (void)playVideoNoteAtPlaylistIndex:(NSInteger)index;
- (void)playVideoNoteAtPath:(NSString *)path row:(NSInteger)row;
- (void)cancelPendingVideoNoteDownload;
- (void)videoNoteReachedEnd;

@end
