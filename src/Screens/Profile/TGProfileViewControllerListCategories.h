#import <UIKit/UIKit.h>
#import "TGProfileAction.h"

#import "TGProfileViewController.h"
#import "TGProfileButtonsRowData.h"
#import "TGTableScreen.h"

@class AVAudioPlayer;
@class TDBotVerification;
@class TDEmojiStatus;
@class TDSticker;
@class TGPeerBadges;
@class TGProfileModels;

@interface TGProfileViewController (Models)

- (NSString *)profileTitle ;
- (BOOL)isGroupProfile ;
- (void)loadModelsWithCompletion:(void (^)(TGProfileModels *container, NSError *error))completion ;
- (CGFloat)detailContentWidth ;
- (NSArray *)detailModels ;
- (TGProfileButtonsRowData *)buttonsDataWithLeft:(NSDictionary *)left right:(NSDictionary *)right ;
- (NSArray *)actionModels ;
- (NSArray *)manageModels ;
- (NSArray *)memberModels ;
- (void)updateListModels ;
- (void)refreshScreen ;
- (BOOL)isPlain ;
- (TGTableStyle)profileTableStyle ;
- (NSString *)pageTitle ;
- (BOOL)showsStory ;
- (BOOL)showsPersonal ;
- (BOOL)showsManage ;
- (BOOL)showsMembers ;
- (BOOL)showsDelete ;
- (id)storyData ;
- (NSString *)personalTitle ;
- (BOOL)notificationsVisible ;
- (BOOL)notificationsOn ;
- (NSString *)sharedDetail ;
- (BOOL)sharedBusy ;
- (NSString *)statusRowValueFor:(TDEmojiStatus *)status emoji:(NSString *)emoji ;
- (void)setDetail:(NSString *)value forLabel:(NSString *)label ;

@end

@interface TGProfileViewController (Header)

- (NSString *)headerTitle ;
- (NSString *)headerStatus ;
- (long long)headerStatusDate ;
- (NSString *)headerBadge ;
- (NSString *)headerBadgeTone ;
- (id)headerBadgeImage ;
- (id)headerBadgeAnimation ;
- (BOOL)headerVariantIsGroup ;
- (long long)headerUserId ;
- (long long)headerChatId ;
- (BOOL)headerIsChat ;
- (NSInteger)headerHeight ;
- (void)refreshStatus ;
- (void)statusPressed ;
- (void)avatarPressed ;

@end

@interface TGProfileViewController (Sections)

- (BOOL)isFirstSection:(NSString *)kind ;
- (NSInteger)sectionHeaderHeightForKind:(NSString *)kind first:(BOOL)first empty:(BOOL)empty hasDetails:(BOOL)hasDetails ;
- (double)sectionFooterHeightForKind:(NSString *)kind empty:(BOOL)empty ;
- (NSInteger)storyHeader ;
- (double)storyFooter ;
- (NSInteger)detailsHeader ;
- (double)detailsFooter ;
- (NSInteger)actionsHeader ;
- (double)actionsFooter ;
- (NSInteger)personalHeader ;
- (double)personalFooter ;
- (NSInteger)manageHeader ;
- (double)manageFooter ;
- (NSInteger)membersHeader ;
- (double)membersFooter ;
- (NSInteger)mediaHeader ;
- (double)mediaFooter ;
- (NSInteger)deleteHeader ;
- (double)deleteFooter ;

@end

@interface TGProfileViewController (Badges)

- (void)applyEmojiStatus:(TDEmojiStatus *)status sticker:(TDSticker *)sticker ;
- (void)applyBotVerification:(TDBotVerification *)verification sticker:(TDSticker *)sticker ;
- (void)reloadEmojiStatus ;
- (void)reloadChatEmojiStatus ;
- (void)refreshAccountBadges ;
- (void)applyAccountBadges:(TGPeerBadges *)badges ;

@end

@interface TGProfileViewController (Loading)

- (void)viewDidLoad ;
- (void)loadProfileExtras ;
- (void)loadUserProfileExtras ;
- (void)refreshGiftEligibility ;
- (void)loadChatProfileExtras ;
- (void)applyLiveOnlineMemberCount:(NSInteger)online ;
- (void)applyLiveSlowModeDelay:(NSInteger)delay ;
- (void)applyLivePendingJoinRequestsCount:(NSInteger)count ;

@end

@interface TGProfileViewController (Stories)

- (void)loadStoryPosting ;
- (void)postStoryTapped ;
- (void)pickStoryPhotoFromCamera:(BOOL)camera ;
- (void)askStoryPrivacy ;
- (void)askStoryCaption ;
- (void)postStoryWithCaption:(NSString *)caption ;

@end

@interface TGProfileViewController (Photos)

- (void)adoptProfilePhotos:(NSArray *)photos ;
- (void)photoPaged:(NSInteger)value ;
- (void)photoRequested:(NSInteger)value ;
- (void)photoLongPressed:(NSInteger)value point:(CGPoint)point ;
- (void)handleReportPhotoReasonSheetIndex:(NSInteger)index ;
- (void)handleReportPhotoAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex ;
- (void)sendReportChatPhoto:(long long)fileId reason:(NSString *)reason text:(NSString *)text ;
- (void)cancelOverlayDownloads ;

@end

@interface TGProfileViewController (Song)

- (BOOL)isSongPlaying ;
- (void)toggleSongPlayback ;
- (void)audioPlayerDidFinishPlaying:(AVAudioPlayer *)player successfully:(BOOL)flag ;

@end

@interface TGProfileViewController (ItemActions)

- (NSArray *)actionItems ;
- (void)performAction:(TGProfileAction)action anchor:(UIView *)anchor ;
- (void)updateMuteButton ;
- (void)setNotificationsOn:(BOOL)on ;
- (void)openConversation ;

@end

@interface TGProfileViewController (Selection)

- (void)selectDetailsModel:(NSDictionary *)model ;
- (void)selectManageModel:(NSDictionary *)model ;
- (void)setManageModel:(NSDictionary *)model on:(BOOL)on ;
- (void)selectMembersModel:(NSDictionary *)model ;
- (void)openPersonal ;
- (void)sharedMediaTapped ;
- (void)notificationsChanged:(BOOL)value ;
- (void)deleteContact ;

@end
