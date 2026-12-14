#import <UIKit/UIKit.h>
#import <AddressBookUI/AddressBookUI.h>
#import <CoreLocation/CoreLocation.h>
#import <MediaPlayer/MediaPlayer.h>
#import <EventKit/EventKit.h>
#import <EventKitUI/EventKitUI.h>
#import <AVFoundation/AVFoundation.h>
#import "TGChatViewController.h"
#import "TGBubbleReuseIdentifier.h"
#import "TGNotificationCatalog.h"
@class TDBackground;
@class TDChatActionBar;
@class TDError;
@class TDMessage;
@class TDQuickReplyShortcut;
@class TDUser;
@class TGChatActionBarDidChangePayload;
@class TGChatDraftDidChangePayload;
@class TGChatEmojiStatusDidChangePayload;
@class TGChatIsTranslatableDidChangePayload;
@class TGChatMemberDidChangePayload;
@class TGChatMessageSenderDidChangePayload;
@class TGChatNotificationSettingsDidChangePayload;
@class TGChatReadOutboxDidChangePayload;
@class TGChatVideoChatDidChangePayload;
@class TGLinkPreviewPresentation;
@class TGNotificationUpdatePayload;
@class TGFileStateDidChangePayload;
#import "TGMessagePresentation.h"
#import "TGVoiceRecorder.h"
#import "TGMusicPlayer.h"
#import "TGAudioMetadata.h"
#import "TGChatComposerState.h"
#import "TDOauthLinkInfo.h"
#import "TDChatInviteLinkInfo.h"
@class TDInternalLinkType;
@class TDSettingsSection;
#import "TGFileStatusView.h"
#import "TGRichText.h"
#import "TGChatLayoutBridge.h"
#import "TGChatPresenter.h"
#import "TGMosaicTileView.h"
#import "TGChatInputTextView.h"
#import "TGReplySwipeRecognizer.h"
#import "TGChatStyle.h"
#import "TGMessageTextFormat.h"
#import "TGImageRender.h"
#import "TGChatComposerLayout.h"

UIImage *TGViewsEyeImage(UIColor *tint);
UIColor *TGSenderColour(int64_t userId);

@interface NSObject (TGReadingList)
+ (id)defaultReadingList;
- (BOOL)addReadingListItemWithURL:(NSURL *)url
							title:(NSString *)title
					  previewText:(NSString *)previewText
							error:(NSError **)error;
@end

@class TGStickerSuggestionStrip;
@class TGMentionSuggestionStrip;
@class TGVideoCaptureViewController;
@class TGMessageActionsSheet;
@class TGTextSelectionOverlay;
@class TGMessageRowCell;
@class TGInlineQueryResultStrip;
@class TGInlineResultItem;
@class TDCallbackQueryAnswer;
@class TGEmojiLabel;


extern const CGFloat kRoundNoteRimInset;
extern const CGFloat kRoundNoteRingWidth;
extern const CGFloat kRoundNoteBadgeSide;

CGFloat TGRoundNoteRimWidth(void);
UIColor *TGRoundNoteRimColour(void);
UIImage *TGRoundNoteMuteBadge(void);

extern const NSInteger kAttachSheetTag;
extern const NSInteger kForwardSheetTag;
extern const NSInteger kReportSheetTag;
extern const NSInteger kSelectionDeleteSheetTag;
extern const NSInteger kLinkSheetTag;
extern const NSInteger kReportTextAlertTag;
extern const NSInteger kJoinLinkAlertTag;
extern const NSInteger kModerationSheetTag;
extern const NSInteger kModerationConfirmSheetTag;
extern const NSInteger kAttachMoreSheetTag;
extern const NSInteger kLocationSheetTag;
extern const NSInteger kTextToolsSheetTag;
extern const NSInteger kPinnedSheetTag;
extern const NSInteger kSelectionMoreSheetTag;
extern const NSInteger kVenueTitleAlertTag;
extern const NSInteger kVenueAddressAlertTag;
extern const NSInteger kChecklistAddAlertTag;
extern const NSInteger kAddLanguagePackAlertTag;
extern const NSInteger kPollAddOptionAlertTag;
extern const NSInteger kAiSuggestionAlertTag;
extern const NSInteger kAiRewriteStyleSheetTag;
extern const NSInteger kAlbumSelectionLimit;
extern const NSInteger kAlbumBatchLimit;
extern const NSInteger kBotMenuSheetTag;
extern const NSInteger kBotButtonsSheetTag;
extern const NSInteger kBotPasswordAlertTag;
extern const NSInteger kBotStartAlertTag;
extern const NSInteger kAllowBotAlertTag;
extern const NSInteger kTextLinksSheetTag;
extern const NSInteger kPeerMenuSheetTag;
extern const NSInteger kHeldLinkSheetTag;
extern const NSInteger kFailedMessageSheetTag;
extern const NSInteger kPinOptionsSheetTag;
extern const NSInteger kActionBarBlockSheetTag;
extern const NSInteger kActionBarReportAlertTag;
extern const NSInteger kActionBarSharePhoneAlertTag;
extern const NSInteger kEffectPickerSheetTag;
extern const NSInteger kFactCheckAlertTag;
extern const NSInteger kSendAsSheetTag;
extern const NSInteger kApprovePostAlertTag;
extern const NSInteger kDeclinePostAlertTag;
extern const NSInteger kSuggestPostPriceAlertTag;
extern const NSInteger kSuggestPostTimingSheetTag;
extern const NSInteger kChecklistEditAlertTag;
extern const NSInteger kChecklistDeleteTaskSheetTag;
extern const NSInteger kChecklistTaskMenuSheetTag;
extern const NSInteger kBankCardSheetTag;
extern const NSInteger kGroupBotCommandsPickSheetTag;
extern const NSInteger kQuoteOutdatedAlertTag;
extern const NSInteger kWallpaperRevertAlertTag;
extern const NSInteger kBotRequestPhoneAlertTag;
extern const NSInteger kBotRequestLocationAlertTag;

typedef NS_ENUM(NSInteger, TGComposeMode) {
	TGComposeModeNew = 0,
	TGComposeModeReply,
	TGComposeModeEdit
};

extern const NSInteger kHistoryPageLimit;

@interface TGChatViewController () <UISearchBarDelegate,
	CLLocationManagerDelegate,
	UIScrollViewDelegate,
	UIAlertViewDelegate,
	UITextViewDelegate,
	ABPeoplePickerNavigationControllerDelegate,
	MPMediaPickerControllerDelegate,
	UIGestureRecognizerDelegate,
	UISplitViewControllerDelegate,
	UIDocumentInteractionControllerDelegate,
	TGVoiceRecorderDelegate> {
	NSInteger _pressedRow;
}
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, assign) CGFloat laidOutWidth;
@property (nonatomic, strong) UIView *inputBar;
@property (nonatomic, strong) TGChatInputTextView *input;
@property (nonatomic, strong) NSMutableArray *pendingCustomEmojiRuns;
@property (nonatomic, strong) NSMutableArray *pendingMentionRuns;
@property (nonatomic, strong) NSMutableArray *pendingStyleEntities;
@property (nonatomic, strong) NSMutableArray *composerCustomEmojiOverlayViews;
@property (nonatomic, strong) TGMentionSuggestionStrip *mentionSuggestions;
@property (nonatomic, assign) NSRange mentionTriggerRange;
@property (nonatomic, assign) NSUInteger mentionQueryGeneration;
@property (nonatomic, strong) TGInlineQueryResultStrip *inlineQueryStrip;
@property (nonatomic, assign) NSUInteger inlineQueryGeneration;
@property (nonatomic, copy) NSString *inlineQueryActiveUsername;
@property (nonatomic, copy) NSString *inlineQueryActiveQuery;
@property (nonatomic, copy) NSString *inlineQueryResolvingUsername;
@property (nonatomic, strong) NSMutableSet *inlineQueryUnresolvedUsernames;
@property (nonatomic, assign) int64_t inlineQueryBotId;
@property (nonatomic, copy) NSString *inlineQueryNextOffset;
@property (nonatomic, assign) BOOL inlineQueryLoadingMore;
@property (nonatomic, copy) NSString *inlineQueryButtonParameter;
@property (nonatomic, strong) UIView *inputPlate;
@property (nonatomic, strong) UILabel *inputPlaceholder;
@property (nonatomic, assign) BOOL quickReplySuggestionsActive;
@property (nonatomic, assign) CGFloat composerTextHeight;
@property (nonatomic, assign) CGFloat composerLineHeight;
@property (nonatomic, assign) CGFloat keyboardInset;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) NSArray<TGMessagePresentation *> *messages;
@property (nonatomic, strong) NSArray *displayRows;
@property (nonatomic, strong) NSDictionary *albumsByRow;
@property (nonatomic, strong) NSDictionary *rowByMessageId;
@property (nonatomic, strong) TGChatLayoutBridge *layoutBridge;
@property (nonatomic, strong) TGChatPresenter *presenter;
@property (nonatomic, strong) NSMutableDictionary *stableMessageEntries;
@property (nonatomic, assign) CGFloat layoutContextWidth;
@property (nonatomic, assign) CGFloat layoutContextFontSize;
@property (nonatomic, assign) BOOL layoutContextIsGroup;
@property (nonatomic, assign) BOOL layoutContextIsWide;
@property (nonatomic, assign) BOOL layoutContextIsSelecting;
@property (nonatomic, assign) uint32_t layoutContextGeneration;
@property (nonatomic, strong) NSMutableDictionary *mosaics;
@property (nonatomic, strong) NSMutableDictionary *tileSizes;
@property (nonatomic, strong) NSMutableDictionary *tileBitmaps;
@property (nonatomic, strong) NSMutableSet *tileBitmapsRequested;
@property (nonatomic, strong) NSMutableDictionary *images;
@property (nonatomic, strong) NSMutableArray *imageOrder;
@property (nonatomic, assign) BOOL tableReloadPending;
@property (nonatomic, assign) BOOL fetchImagesPending;
@property (nonatomic, assign) BOOL pendingReloadAnchors;
@property (nonatomic, assign) BOOL pendingReloadFollows;
@property (nonatomic, assign) BOOL pendingScrollButtonUpdate;
@property (nonatomic, strong) NSMutableSet *imagesRequested;
@property (nonatomic, strong) NSMutableSet *photoFilesInFlight;
@property (nonatomic, strong) NSMutableSet *photoFilesCancelled;
@property (nonatomic, strong) NSMutableSet *photoFilesFailed;
@property (nonatomic, strong) NSMutableSet *filesBeingFetched;
@property (nonatomic, strong) NSMutableDictionary *minithumbnails;
@property (nonatomic, assign) NSRange photoWindow;
@property (nonatomic, assign) BOOL anchorToBottom;
@property (nonatomic, strong) NSMutableDictionary *lottiePaths;
@property (nonatomic, strong) NSMutableDictionary *stickerOutlineImages;
@property (nonatomic, strong) NSMutableSet *stickerOutlinesRequested;
@property (nonatomic, strong) NSMutableDictionary *maps;
@property (nonatomic, strong) NSMutableSet *mapsRequested;
@property (nonatomic, strong) NSMutableDictionary *quotes;
@property (nonatomic, strong) NSMutableSet *quotesRequested;
@property (nonatomic, strong) NSMutableSet *quotesMissing;
@property (nonatomic, strong) NSMutableSet *voiceFilesRequested;
@property (nonatomic, strong) TGMessagePresentation *actionMessage;
@property (nonatomic, assign) CGRect sheetAnchorRect;
@property (nonatomic, assign) int64_t replyToId;
@property (nonatomic, copy) NSString *replyQuoteText;
@property (nonatomic, copy) NSArray *replyQuoteEntities;
@property (nonatomic, assign) NSInteger replyQuotePosition;
@property (nonatomic, assign) int64_t editingId;
@property (nonatomic, assign) BOOL editingIsCaption;
@property (nonatomic, assign) BOOL editingCaptionAboveMedia;
@property (nonatomic, strong) NSDictionary *editingLinkPreviewOptions;
@property (nonatomic, copy) NSString *preEditDraftText;
@property (nonatomic, readonly) TGComposeMode composeMode;
@property (nonatomic, strong) UIView *composeBanner;
@property (nonatomic, strong) TGStickerSuggestionStrip *stickerSuggestions;
@property (nonatomic, strong) UIButton *micButton;
@property (nonatomic, assign) BOOL videoNoteMode;
@property (nonatomic, assign) BOOL micDidRecord;
@property (nonatomic, strong) UILongPressGestureRecognizer *micHold;
@property (nonatomic, strong) UIView *titleHeader;
@property (nonatomic, strong) UILabel *titleNameLabel;
@property (nonatomic, strong) UILabel *titleStatusLabel;
@property (nonatomic, copy) NSString *chatHeaderRestingSubtitle;
@property (nonatomic, copy) NSString *connectionStatusText;
@property (nonatomic, strong) UISearchBar *chatSearchBar;
@property (nonatomic, strong) NSArray *messagesBeforeSearch;
@property (nonatomic, assign) int64_t chatSearchNextFromMessageId;
@property (nonatomic, copy) NSString *chatSearchNextOffset;
@property (nonatomic, assign) BOOL chatSearchLoadingMore;
@property (nonatomic, assign) BOOL chatSearchExhausted;
@property (nonatomic, assign) NSInteger chatSearchGeneration;
@property (nonatomic, assign) int64_t chatSearchRestoreMessageId;
@property (nonatomic, assign) CGFloat chatSearchRestoreDelta;
@property (nonatomic, assign) BOOL chatSearchRestoreAtBottom;
@property (nonatomic, assign) NSInteger chatSearchTotalCount;
@property (nonatomic, assign) NSInteger chatSearchCurrentIndex;
@property (nonatomic, assign) BOOL chatSearchPendingOlderNav;
@property (nonatomic, strong) UIView *chatSearchNavBar;
@property (nonatomic, strong) UILabel *chatSearchCountLabel;
@property (nonatomic, strong) UIButton *chatSearchOlderButton;
@property (nonatomic, strong) UIButton *chatSearchNewerButton;
@property (nonatomic, strong) NSTimer *recordTimer;
@property (nonatomic, strong) UIView *recordPanel;
@property (nonatomic, strong) UILabel *recordClock;
@property (nonatomic, strong) UIView *recordDot;
@property (nonatomic, strong) TGVideoCaptureViewController *videoNoteShooter;
@property (nonatomic, assign) CGPoint micHoldOrigin;
@property (nonatomic, strong) AVPlayer *videoNotePlayer;
@property (nonatomic, strong) AVPlayerLayer *videoNoteLayer;
@property (nonatomic, strong) CAShapeLayer *videoNoteRing;
@property (nonatomic, strong) UIImageView *videoNoteMute;
@property (nonatomic, assign) BOOL videoNoteMuted;
@property (nonatomic, assign) NSTimeInterval videoNoteLength;
@property (nonatomic, strong) NSArray *videoNotePlaylist;
@property (nonatomic, assign) NSInteger videoNoteIndex;
@property (nonatomic, assign) int64_t videoNoteMessageId;
@property (nonatomic, assign) BOOL videoNoteAutoUnmute;
@property (nonatomic, assign) long long videoNoteDownloadingFileId;
@property (nonatomic, strong) NSTimer *videoNoteTicker;
@property (nonatomic, strong) id connectionStateObserverToken;
@property (nonatomic, strong) id themeChangedObserverToken;
@property (nonatomic, strong) id customEmojiObserverToken;
@property (nonatomic, strong) id chatActionObserverToken;
@property (nonatomic, strong) id messageObserverToken;
@property (nonatomic, strong) id animatedEmojiObserverToken;
@property (nonatomic, strong) id pollObserverToken;
@property (nonatomic, strong) id fileProgressObserverToken;
@property (nonatomic, strong) id keyboardWillShowObserverToken;
@property (nonatomic, strong) id keyboardWillHideObserverToken;
@property (nonatomic, strong) id keyboardWillChangeFrameObserverToken;
@property (nonatomic, strong) id backgroundFlushDraftObserverToken;
@property (nonatomic, strong) id terminateFlushDraftObserverToken;
@property (nonatomic, strong) id musicPlayerStateObserverToken;
@property (nonatomic, strong) id musicPlayerProgressObserverToken;
@property (nonatomic, strong) id audioMetadataObserverToken;
@property (nonatomic, strong) id interactionInfoObserverToken;
@property (nonatomic, strong) id customReactionEmojiObserverToken;
@property (nonatomic, strong) id fileStateObserverToken;
@property (nonatomic, strong) id savedMessagesTagsObserverToken;
@property (nonatomic, strong) id unreadCounterObserverToken;
@property (nonatomic, strong) id outgoingReadStateObserverToken;
@property (nonatomic, strong) id isTranslatableObserverToken;
@property (nonatomic, strong) id pinnedMessagesObserverToken;
@property (nonatomic, strong) id chatActionBarObserverToken;
@property (nonatomic, strong) id userBlockedStateObserverToken;
@property (nonatomic, strong) id composerPermissionsObserverToken;
@property (nonatomic, strong) id frozenStateObserverToken;
@property (nonatomic, strong) id chatMemberObserverToken;
@property (nonatomic, strong) id chatMuteStateObserverToken;
@property (nonatomic, strong) id secretChatStateObserverToken;
@property (nonatomic, strong) id videoChatObserverToken;
@property (nonatomic, strong) id videoNoteReachedEndObserverToken;
@property (nonatomic, strong) id videoNoteInterruptionObserverToken;
@property (nonatomic, strong) id userStatusObserverToken;
@property (nonatomic, strong) id chatBackgroundObserverToken;
@property (nonatomic, strong) id chatDraftObserverToken;
@property (nonatomic, strong) id chatThemeObserverToken;
@property (nonatomic, strong) id chatThemeCatalogObserverToken;
@property (nonatomic, strong) id chatMessageSenderObserverToken;
@property (nonatomic, strong) id hasScheduledMessagesObserverToken;
@property (nonatomic, strong) id mentionsUpdateObserverToken;
@property (nonatomic, strong) id reactionsUpdateObserverToken;
@property (nonatomic, strong) NSTimer *userStatusExpiryTimer;
@property (nonatomic, strong) NSMutableDictionary *senderAvatars;
@property (nonatomic, strong) NSMutableSet *senderAvatarsRequested;
@property (nonatomic, strong) NSMutableDictionary *senderChatAvatars;
@property (nonatomic, strong) NSMutableSet *senderChatAvatarsRequested;
@property (nonatomic, strong) UIView *downloadHUD;
@property (nonatomic, strong) UIActivityIndicatorView *downloadSpinner;
@property (nonatomic, strong) UILabel *downloadPercent;
@property (nonatomic, assign) long long downloadingFileId;
@property (nonatomic, strong) CLLocationManager *locationManager;
@property (nonatomic, strong) EKEventStore *eventStore;
@property (nonatomic, strong) UIImageView *wallpaperView;
@property (nonatomic, copy) NSString *chatBackgroundId;
@property (nonatomic, assign) NSUInteger chatWallpaperLoadGeneration;
@property (nonatomic, assign) NSUInteger chatThemeLoadGeneration;
@property (nonatomic, strong) TDBackground *chatThemeBackgroundRow;
@property (nonatomic, assign) BOOL chatThemeUnresolved;
@property (nonatomic, strong) UIButton *stickerButton;
@property (nonatomic, strong) UIView *stickerPanel;
@property (nonatomic, assign) BOOL stickerPanelSearching;
@property (nonatomic, assign) BOOL keyboardOnScreen;
@property (nonatomic, strong) NSMutableDictionary *reactionChips;
@property (nonatomic, strong) NSMutableSet *reactionChipsRequested;
@property (nonatomic, strong) NSMutableSet *quickReactionRequestsInFlight;
@property (nonatomic, strong) NSMutableDictionary *chipsRowSizes;
@property (nonatomic, strong) NSMutableDictionary *viewCounts;
@property (nonatomic, strong) NSMutableDictionary *linkPreviews;
@property (nonatomic, strong) NSMutableSet *linkPreviewsRequested;
@property (nonatomic, copy) NSString *pendingLinkURL;
@property (nonatomic, strong) TGMessageActionsSheet *actionsSheet;
@property (nonatomic, strong) TGTextSelectionOverlay *textSelectionOverlay;
@property (nonatomic, assign) int64_t forwardMessageId;
@property (nonatomic, strong) NSArray *forwardIds;
@property (nonatomic, assign) int64_t pinMessageId;
@property (nonatomic, strong) UIDocumentInteractionController *documentInteraction;
@property (nonatomic, strong) NSArray *reportOptions;
@property (nonatomic, strong) NSArray *reportMessageIds;
@property (nonatomic, copy) NSData *reportSelectionOptionId;
@property (nonatomic, assign) int64_t factCheckMessageId;
@property (nonatomic, assign) CGRect messageActionsAnchor;
@property (nonatomic, assign) int64_t suggestedPostMessageId;
@property (nonatomic, assign) int64_t suggestPostStarCount;
@property (nonatomic, assign) int64_t suggestPostMessageIdForSchedule;
@property (nonatomic, strong) TGMessagePresentation *pendingDeleteMessage;
@property (nonatomic, assign) BOOL pendingDeleteForEveryone;
@property (nonatomic, assign) int64_t checklistAddMessageId;
@property (nonatomic, assign) int64_t pollAddMessageId;
@property (nonatomic, strong) NSMutableDictionary *pollPendingSelections;
@property (nonatomic, strong) NSMutableSet *pollVotesInFlight;
@property (nonatomic, assign) int64_t checklistEditMessageId;
@property (nonatomic, assign) int32_t checklistEditTaskId;
@property (nonatomic, assign) int64_t checklistDeleteMessageId;
@property (nonatomic, assign) int32_t checklistDeleteTaskId;
@property (nonatomic, assign) int64_t checklistMenuMessageId;
@property (nonatomic, assign) int32_t checklistMenuTaskId;
@property (nonatomic, copy) NSString *checklistMenuTaskText;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, strong) UIView *emptyPlate;
@property (nonatomic, strong) UIImageView *emptyGlyph;
@property (nonatomic, assign) NSInteger unreadOnOpen;
@property (nonatomic, assign) BOOL unreadOnOpenKnown;
@property (nonatomic, strong) UIButton *backButtonView;
@property (nonatomic, assign) BOOL backButtonUnreadUpdateScheduled;
@property (nonatomic, assign) int64_t lastReadInboxOnOpen;
@property (nonatomic, assign) int64_t openAnchorFetchId;
@property (nonatomic, assign) int64_t openAnchorRestoreId;
@property (nonatomic, assign) NSInteger openAnchorNewerWanted;
@property (nonatomic, assign) CGFloat openAnchorRestoreDelta;
@property (nonatomic, assign) BOOL openAnchorIsUnread;
@property (nonatomic, assign) BOOL initialPlacementDone;
@property (nonatomic, assign) BOOL openedOnAnAnchor;
@property (nonatomic, assign) NSInteger cachedUnreadRow;
@property (nonatomic, strong) NSArray *cachedUnreadKey;
@property (nonatomic, strong) UIButton *scrollDownButton;
@property (nonatomic, strong) UILabel *scrollDownBadge;
@property (nonatomic, strong) NSDate *lastTypingSent;
@property (nonatomic, strong) TGChatComposerState *composerState;
@property (nonatomic, assign) BOOL slowModeRefreshScheduled;
@property (nonatomic, strong) TDChatActionBar *chatActionBar;
@property (nonatomic, assign) BOOL chatActionBarUnavailable;
@property (nonatomic, strong) UIView *actionBarView;
@property (nonatomic, assign) CGFloat actionBarInset;
@property (nonatomic, strong) NSArray *actionBarActions;
@property (nonatomic, assign) int64_t pinnedMessageId;
@property (nonatomic, strong) TGMessagePresentation *pinnedMessage;
@property (nonatomic, strong) NSArray<TGMessagePresentation *> *pinnedMessages;
@property (nonatomic, assign) NSInteger pinnedIndex;
@property (nonatomic, strong) UIView *pinnedBanner;
@property (nonatomic, strong) UILabel *pinnedBannerCaptionLabel;
@property (nonatomic, strong) UILabel *pinnedBannerBodyLabel;
@property (nonatomic, strong) UIView *pinnedBannerHighlightPlate;
@property (nonatomic, strong) UIView *videoNoteOverlayPlate;
@property (nonatomic, strong) UIView *actionBarCloseButton;
@property (nonatomic, strong) NSMutableArray *actionBarButtons;
@property (nonatomic, strong) NSMutableArray *actionBarDividers;
@property (nonatomic, strong) NSHashTable *peerGestureViews;
@property (nonatomic, strong) NSMapTable *spoilerCoversByView;
@property (nonatomic, assign) CGFloat pinnedBannerInset;
@property (nonatomic, strong) NSArray *messagesBeforePinnedList;
@property (nonatomic, strong) UIBarButtonItem *rightItemBeforePinnedList;
@property (nonatomic, strong) UIView *titleViewBeforePinnedList;
@property (nonatomic, assign) CGFloat shortContentInset;
@property (nonatomic, assign) BOOL deeperHistoryPending;
@property (nonatomic, assign) BOOL olderHistoryPending;
@property (nonatomic, assign) BOOL olderHistoryExhausted;
@property (nonatomic, assign) BOOL localHistoryShown;
@property (nonatomic, assign) BOOL networkHistoryShown;
@property (nonatomic, assign) BOOL hasCompletedInitialAppear;
@property (nonatomic, strong) NSArray *pendingPartialHistory;
@property (nonatomic, assign) BOOL partialHistoryScheduled;
@property (nonatomic, strong) UIButton *channelActionButton;
@property (nonatomic, assign) BOOL channelMuted;
@property (nonatomic, strong) UIImageView *titleMuteIcon;
@property (nonatomic, strong) UILabel *titleCredibilityLabel;
@property (nonatomic, strong) UIImageView *titlePremiumIcon;
@property (nonatomic, strong) UIView *channelActionBarView;
@property (nonatomic, strong) NSString *secretChatBlockedStatusText;
@property (nonatomic, assign) BOOL selecting;
@property (nonatomic, strong) NSMutableArray *selectedIds;
@property (nonatomic, strong) UIView *selectionPanel;
@property (nonatomic, assign) BOOL chatHasProtectedContentKnown;
@property (nonatomic, assign) BOOL chatHasProtectedContent;
@property (nonatomic, strong) id protectedContentObserver;
@property (nonatomic, strong) NSMutableSet *nonForwardableMessageIds;
@property (nonatomic, strong) NSMutableSet *nonSaveableMessageIds;
@property (nonatomic, strong) NSMutableSet *nonCopyableMessageIds;
@property (nonatomic, strong) NSMutableSet *nonDeletableForEveryoneMessageIds;
@property (nonatomic, strong) NSMutableSet *selectionPermissionsRequested;
@property (nonatomic, strong) NSMutableSet *forwardPermissionKnownMessageIds;
@property (nonatomic, strong) UIBarButtonItem *rightItemBeforeSelection;
@property (nonatomic, strong) UIView *titleViewBeforeSelection;
@property (nonatomic, assign) BOOL sendSilently;
@property (nonatomic, assign) BOOL sendMediaOnce;
@property (nonatomic, assign) NSInteger pendingSelfDestructSeconds;
@property (nonatomic, assign) int64_t pendingEffectId;
@property (nonatomic, copy) NSString *pendingEffectEmoji;
@property (nonatomic, copy) NSString *pendingAiSuggestion;
@property (nonatomic, strong) NSArray *pendingAiRewriteStyleNames;
@property (nonatomic, strong) NSArray *effectChoices;
@property (nonatomic, strong) NSArray *availableSenders;
@property (nonatomic, assign) int64_t currentSenderId;
@property (nonatomic, assign) BOOL currentSenderIsChat;
@property (nonatomic, assign) NSTimeInterval scheduledSendDate;
@property (nonatomic, assign) BOOL scheduleWhenOnline;
@property (nonatomic, strong) NSArray *scheduledMessages;
@property (nonatomic, strong) NSMutableDictionary *sendStates;
@property (nonatomic, strong) NSMutableSet *sendStatesRequested;
@property (nonatomic, strong) NSMutableSet *readMessageIds;
@property (nonatomic, strong) NSMutableDictionary *channelViewMetricsStart;
@property (nonatomic, strong) NSMutableArray *mentionIds;
@property (nonatomic, strong) UIButton *mentionButton;
@property (nonatomic, assign) BOOL draftRestored;
@property (nonatomic, copy) NSData *reportTextOptionId;
@property (nonatomic, assign) BOOL reportTextOptional;
@property (nonatomic, strong) UIView *datePickerPanel;
@property (nonatomic, strong) UIDatePicker *schedulePicker;
@property (nonatomic, strong) UIBarButtonItem *scheduleDoneButton;
@property (nonatomic, strong) UILongPressGestureRecognizer *messageHold;
@property (nonatomic, strong) UITapGestureRecognizer *backgroundTap;
@property (nonatomic, strong) UIPanGestureRecognizer *inputBarDismissSwipe;
@property (nonatomic, assign) NSInteger swipingRow;
@property (nonatomic, weak) UITableViewCell<TGReplySwipeCell> *swipingCell;
@property (nonatomic, assign) CGFloat swipeOffset;
@property (nonatomic, assign) BOOL swipeArmed;
@property (nonatomic, assign) NSInteger pressedRow;
@property (nonatomic, assign) int64_t peerMenuUserId;
@property (nonatomic, copy) NSString *peerMenuName;
@property (nonatomic, copy) NSString *heldLinkURL;
@property (nonatomic, copy) NSString *bankCardNumber;
@property (nonatomic, strong) NSArray *bankCardActions;
@property (nonatomic, assign) int64_t failedMessageId;
@property (nonatomic, copy) NSArray *pendingQuoteRetryMessageIds;
@property (nonatomic, strong) NSMutableDictionary *translations;
@property (nonatomic, strong) NSMutableDictionary *translationEntities;
@property (nonatomic, strong) NSMutableDictionary *translationsPending;
@property (nonatomic, assign) NSUInteger translationRequestGeneration;
@property (nonatomic, strong) NSMutableSet *autoTranslatedMessageIds;
@property (nonatomic, strong) NSMutableDictionary *aiSummaries;
@property (nonatomic, strong) NSMutableDictionary *transcripts;
@property (nonatomic, strong) NSMutableSet *transcriptsPending;
@property (nonatomic, strong) NSMutableDictionary *bodyLayouts;
@property (nonatomic, strong) NSMutableArray *bodyLayoutOrder;
@property (nonatomic, strong) NSMutableSet *revealedSpoilers;
@property (nonatomic, strong) NSMutableSet *revealedMediaSpoilers;
@property (nonatomic, strong) NSMutableDictionary *expandedQuotes;
@property (nonatomic, copy) NSString *pendingInviteLink;
@property (nonatomic, copy) NSString *pendingLanguagePackId;
@property (nonatomic, assign) int64_t moderationUserId;
@property (nonatomic, copy) NSString *moderationName;
@property (nonatomic, strong) NSArray *moderationMessageIds;
@property (nonatomic, copy) NSString *pendingModerationAction;
@property (nonatomic, copy) NSString *attachMode;
@property (nonatomic, copy) NSString *locationMode;
@property (nonatomic, assign) int64_t liveLocationMessageId;
@property (nonatomic, assign) NSInteger liveLocationFailureCount;
@property (nonatomic, strong) NSTimer *liveLocationRefreshTimer;
@property (nonatomic, copy) NSString *venueTitle;
@property (nonatomic, copy) NSString *venueAddress;
@property (nonatomic, strong) CLLocation *venuePrefetchedLocation;
@property (nonatomic, copy) NSString *venueGeocodedAddress;
@property (nonatomic, strong) NSTimer *locationFetchTimeoutTimer;
@property (nonatomic, assign) BOOL markdownComposing;
@property (nonatomic, assign) int64_t reschedulingMessageId;
@property (nonatomic, assign) NSTimeInterval reschedulingSendDate;
@property (nonatomic, strong) NSMutableSet *mapTilesRequested;
@property (nonatomic, strong) NSArray *botButtons;
@property (nonatomic, assign) int64_t botButtonsMessageId;
@property (nonatomic, assign) int64_t botButtonsBotUserId;
@property (nonatomic, assign) BOOL botButtonsMessageInvoicePaid;
@property (nonatomic, assign) NSInteger botButtonsRow;
@property (nonatomic, strong) NSDictionary *pendingCallbackButton;
@property (nonatomic, strong) NSArray *inactiveChannelsList;
@property (nonatomic, strong) NSArray *recentInlineBotList;
@property (nonatomic, strong) NSNumber *inlineQueryId;
@property (nonatomic, copy) NSString *pendingBotStartLink;
@property (nonatomic, copy) NSString *sharePickerKind;
@property (nonatomic, assign) NSInteger sharePickerButtonId;
@property (nonatomic, assign) int64_t sharePickerMessageId;
@property (nonatomic, strong) NSMutableArray *reactionMessageIds;
@property (nonatomic, strong) UIButton *reactionButton;
@property (nonatomic, assign) BOOL chatIsWithBot;
@property (nonatomic, assign) BOOL chatCanReceiveGift;
@property (nonatomic, strong) NSArray *groupBotCommandGroups;
@property (nonatomic, strong) NSArray *tappedLinkTargets;
@property (nonatomic, strong) UIBarButtonItem *masterRevealItem;
@property (nonatomic, strong) UIPopoverController *masterPopover;
@property (nonatomic, strong) UIBarButtonItem *leftItemBeforeSplit;
@property (nonatomic, assign) BOOL leftItemBeforeSplitKnown;
@property (nonatomic, assign) CGFloat composeBannerInset;
@property (nonatomic, strong) UIActivityIndicatorView *historySpinner;
@property (nonatomic, assign) NSTimeInterval keyboardDuration;
@property (nonatomic, assign) UIViewAnimationCurve keyboardCurve;

@end

@class TGKeyboardWillChangeFramePayload;
@class TGKeyboardWillHidePayload;
@class TGKeyboardWillShowPayload;


#import "TGChatViewController+ActionHandlers.h"
#import "TGChatViewController+Albums.h"
#import "TGChatViewController+Alerts.h"
#import "TGChatViewController+AttachmentPickers.h"
#import "TGChatViewController+Attachments.h"
#import "TGChatViewController+Bots.h"
#import "TGChatViewController+ChatActionBar.h"
#import "TGChatViewController+Checklist.h"
#import "TGChatViewController+ComposeBanner.h"
#import "TGChatViewController+Composer.h"
#import "TGChatViewController+DisplayRows.h"
#import "TGChatViewController+MessageUpdates.h"
#import "TGChatViewController+Downloads.h"
#import "TGChatViewController+Drafts.h"
#import "TGChatViewController+FloatingControls.h"
#import "TGChatViewController+Gestures.h"
#import "TGChatViewController+Header.h"
#import "TGChatViewController+History.h"
#import "TGChatViewController+HistoryPaging.h"
#import "TGChatViewController+InlineBotAutocomplete.h"
#import "TGChatViewController+InteractionEvents.h"
#import "TGChatViewController+Keyboard.h"
#import "TGChatViewController+LayoutBridge.h"
#import "TGChatViewController+LinkHitTesting.h"
#import "TGChatViewController+Links.h"
#import "TGChatViewController+LinkRouting.h"
#import "TGChatViewController+OAuth.h"
#import "TGChatViewController+RichMessages.h"
#import "TGChatViewController+MediaTimestamps.h"
#import "TGChatViewController+Location.h"
#import "TGChatViewController+MapCards.h"
#import "TGChatViewController+MentionAutocomplete.h"
#import "TGChatViewController+Mentions.h"
#import "TGChatViewController+MessageActions.h"
#import "TGChatViewController+MessageFacts.h"
#import "TGChatViewController+MissingContent.h"
#import "TGChatViewController+MissingPreviews.h"
#import "TGChatViewController+Pinned.h"
#import "TGChatViewController+Playback.h"
#import "TGChatViewController+Polls.h"
#import "TGChatViewController+QuickReplyAutocomplete.h"
#import "TGChatViewController+ReadState.h"
#import "TGChatViewController+ScrollPosition.h"
#import "TGChatViewController+Search.h"
#import "TGChatViewController+Selection.h"
#import "TGChatViewController+SendOptions.h"
#import "TGChatViewController+SendState.h"
#import "TGChatViewController+SplitLayout.h"
#import "TGChatViewController+Stickers.h"
#import "TGChatViewController+Table.h"
#import "TGChatViewController+TableReload.h"
#import "TGChatViewController+TapReactions.h"
#import "TGChatViewController+Taps.h"
#import "TGChatViewController+TextTools.h"
#import "TGChatViewController+Theme.h"
#import "TGChatViewController+VoiceVideo.h"
#import "TGChatViewController+Wallpaper.h"
#import "TGChatViewController+LayoutBitmaps.h"
#import "TGChatViewController+OpenIn.h"
#import "TGChatViewController+AnimatedEmoji.h"
#import "TGChatViewController+FailedMessages.h"
#import "TGChatViewController+Gallery.h"
#import "TGChatViewController+Giveaway.h"
#import "TGChatViewController+Navigation.h"
