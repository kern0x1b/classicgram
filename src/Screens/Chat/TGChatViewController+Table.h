#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Table) <UITableViewDataSource, UITableViewDelegate>
- (TGRichTextLayout *)quoteLayoutFor:(TGMessagePresentation *)m text:(NSString *)text width:(CGFloat)width;
- (NSString *)audioLiveClockTextWithDuration:(NSInteger)fallback;
- (NSString *)serviceLineFor:(TGMessagePresentation *)m;
- (NSNumber *)wallpaperRevertTargetFor:(TGMessagePresentation *)m;
- (BOOL)fileCellShowsThumbnailFor:(TGMessagePresentation *)m;
- (CGFloat)fileCellTileSideFor:(TGMessagePresentation *)m;
- (NSString *)contactNameFor:(TGMessagePresentation *)m;
- (NSString *)contactPhoneFor:(TGMessagePresentation *)m;
- (NSDictionary *)fileStateFor:(TGMessagePresentation *)m;
- (TGFileStatusKind)statusKindForFileState:(NSDictionary *)state
								  playable:(BOOL)playable
								   playing:(BOOL)playing;
- (NSString *)fileTitleFor:(TGMessagePresentation *)m;
- (NSString *)fileSubtitleFor:(TGMessagePresentation *)m state:(NSDictionary *)state;
- (TGAudioMetadata *)audioTagsFor:(TGMessagePresentation *)m;
- (NSString *)audioTitleFor:(TGMessagePresentation *)m tags:(TGAudioMetadata *)tags;
- (NSString *)audioArtistFor:(TGMessagePresentation *)m
						tags:(TGAudioMetadata *)tags
					   state:(NSDictionary *)state;
- (NSString *)audioClockTemplateFor:(TGMessagePresentation *)m;
- (NSString *)audioClockTextFor:(TGMessagePresentation *)m current:(BOOL)current;
- (NSString *)clockTextForSeconds:(NSInteger)seconds;
- (NSString *)fileCaptionFor:(TGMessagePresentation *)m;
- (TGBubbleCellKind)bubbleCellKindAtIndexPath:(NSIndexPath *)indexPath;
- (NSString *)dayStringForMessage:(TGMessagePresentation *)m;
- (BOOL)rowOpensNewDay:(NSInteger)row;
- (NSInteger)unreadDividerRow;

@end
