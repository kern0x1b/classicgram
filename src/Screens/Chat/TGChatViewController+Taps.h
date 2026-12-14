#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Taps)
- (void)installAnimatedEmojiHandler;
- (void)playAnimatedEmojiSticker:(long long)stickerFileId animated:(BOOL)isAnimated;
- (void)showRecordingFailure;
- (void)runFailedMessageOption:(NSString *)chosen;
- (void)showAlertTitle:(NSString *)title message:(NSString *)message;
- (void)playAudioMessage:(TGMessagePresentation *)m fromSeconds:(NSTimeInterval)seconds;
- (void)tapFellThroughOnMessage:(TGMessagePresentation *)m;
- (BOOL)revealMediaSpoilerIfActiveForMessage:(TGMessagePresentation *)m row:(NSInteger)row;
- (void)showGalleryForMessage:(TGMessagePresentation *)m;
- (void)showGalleryForLinkPreview:(TGLinkPreviewPresentation *)preview;
- (void)openProfileForUserId:(int64_t)userId;
- (void)openForwardOriginUser:(int64_t)userId title:(NSString *)title;
- (void)openForwardOriginChat:(int64_t)chatId
						title:(NSString *)title
					  message:(int64_t)messageId;
- (void)openForwardOriginForRow:(NSInteger)row;
- (void)openCommentsForRow:(NSInteger)row;

@end
