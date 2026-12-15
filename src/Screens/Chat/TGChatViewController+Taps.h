#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Taps)
- (void)simulateTapOnRow:(NSInteger)row;
- (void)simulateTapOnDayPlate;
- (void)openPhotoMessage:(TGMessagePresentation *)m;
- (void)playMovieMessage:(TGMessagePresentation *)m;
- (BOOL)revealMediaSpoilerIfActiveForMessage:(TGMessagePresentation *)m row:(NSInteger)row;
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)tapFellThroughOnMessage:(TGMessagePresentation *)m;
- (void)tapDocumentMessage:(TGMessagePresentation *)m indexPath:(NSIndexPath *)indexPath;
- (void)jumpToPinnedMessageBehind:(TGMessagePresentation *)m;
- (void)playAudioMessage:(TGMessagePresentation *)m fromSeconds:(NSTimeInterval)seconds;
- (void)confirmCallBackWithVideo:(BOOL)video;

@end
