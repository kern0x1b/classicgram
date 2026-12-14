#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Transcription)
- (BOOL)messageCanBeTranscribed:(TGMessagePresentation *)m;
- (NSString *)transcriptFor:(TGMessagePresentation *)m;
- (void)transcribeMessage:(int64_t)messageId;
- (void)scheduleTranscriptFallbackCheckForMessage:(int64_t)messageId;
- (BOOL)transcriptionUpsellRequiredFor:(NSString *)errorMessage;
- (void)showTranscriptionFailureAlertFor:(NSString *)errorMessage;

@end
