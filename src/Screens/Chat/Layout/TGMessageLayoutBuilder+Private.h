#import "TGMessageLayout.h"
#import "TGMessageLayoutBuilder.h"
#import "TGMessage.h"

@class TGMessageItem;
@class TGChatLayoutContext;

typedef NS_ENUM(uint8_t, TGMessageLayoutGenericBucket) {
	TGMessageLayoutGenericBucketNotApplicable = 0,
	TGMessageLayoutGenericBucketText,
	TGMessageLayoutGenericBucketPhoto,
	TGMessageLayoutGenericBucketSticker,
};

TGMessageLayoutGenericBucket TGMessageLayoutGenericBucketForContent(TGMessageContentKind kind,
	BOOL isLargeEmojiText);

typedef struct {
	CGFloat messageHeight;
	TGMessageLayoutParts parts;
	TGMessageRowFrames row;
	TGMessageBubbleFrames bubble;
	CGFloat bubbleCornerRadius;
	CGFloat bubbleBorderWidth;
	BOOL sitsOnWallpaper;
	TGMessageLayoutRepeatedRow repeatedRows[kMessageLayoutMaxRows];
	NSUInteger repeatedRowCount;
} TGMessageLayoutComputed;

TGMessageLayoutComputed TGMessageLayoutComputedZero(void);

CGFloat TGGapUnderMedia(CGSize body);
CGFloat TGMessageLayoutHeaderHeight(TGMessageItem *item);
CGFloat TGMessageLayoutBubbleWidthBudget(TGChatLayoutContext *context);

typedef struct {
	BOOL mapCard;
	BOOL burnsOnOpening;
	BOOL sticker;
	BOOL videoNote;
	BOOL carriesPicture;
	CGSize tile;
	CGSize declared;
	CGSize loaded;
} TGMessagePictureInputs;

CGSize TGMessageLayoutPictureDrawnSize(TGMessagePictureInputs inputs, TGChatLayoutContext *context);
CGSize TGMessageLayoutPictureSize(TGMessagePictureInputs inputs, TGChatLayoutContext *context);

typedef struct {
	BOOL outgoing;
	BOOL avatarIndented;
	BOOL forwardOriginIsReachable;
	NSString *viewCountText;
	NSString *stampText;
} TGMessageBubbleWidthInputs;

CGFloat TGMessageLayoutMaxBubbleWidthFor(TGMessageBubbleWidthInputs inputs, TGChatLayoutContext *context);
CGFloat TGMessageLayoutStampGutterWidth(NSString *viewCountText,
	NSString *stampText,
	BOOL outgoing,
	TGChatLayoutContext *context);
BOOL TGMessageLayoutRowIsAvatarIndented(TGMessageItem *item, TGChatLayoutContext *context);
CGRect TGMessageLayoutAvatarFrame(CGRect bubble, BOOL outgoing);
CGFloat TGMessageLayoutMaxBubbleWidth(TGMessageItem *item, TGChatLayoutContext *context);
NSInteger TGMessageLayoutOnlyEmojiCount(NSString *text);

typedef struct {
	BOOL enabled;
	BOOL plainText;
	BOOL service;
	BOOL quoted;
	BOOL forwarded;
	BOOL previewed;
} TGMessageLargeEmojiInputs;

NSInteger TGMessageLayoutLargeEmojiCount(NSString *text, TGMessageLargeEmojiInputs inputs);
CGFloat TGMessageLayoutLargeEmojiFontSize(NSInteger count);
UIFont *TGMessageLayoutBareEmojiFont(NSString *text);
CGFloat TGMessageLayoutCaptionWidthCapFor(TGMessageContentKind kind, CGSize mosaic, CGSize picture);
CGFloat TGMessageLayoutBodyMaxWidth(CGFloat bubbleWidth, TGMessageContentKind kind, CGSize mosaic, CGSize picture);
CGFloat TGMessageLayoutBodyMaxWidthForItem(TGMessageItem *item, TGChatLayoutContext *context);
CGFloat TGMessageLayoutForwardLineWidth(TGMessageItem *item);
CGFloat TGMessageLayoutHeadDecorationHeight(TGMessageItem *item);
CGFloat TGMessageLayoutFootDecorationHeight(TGMessageItem *item,
	TGChatLayoutContext *context,
	BOOL sitsOnWallpaper);
CGFloat TGMessageLayoutDecorationHeight(TGMessageItem *item,
	TGChatLayoutContext *context,
	BOOL sitsOnWallpaper);
CGFloat TGMessageLayoutSignatureBlockHeight(TGMessageItem *item);
CGFloat TGMessageLayoutSignatureWidth(TGMessageItem *item);
CGSize TGMessageLayoutTranscriptSize(TGMessageItem *item, TGChatLayoutContext *context);
CGFloat TGMessageLayoutGenericBubbleWidth(TGMessageItem *item,
	TGChatLayoutContext *context,
	CGSize body,
	CGSize picture,
	BOOL isVoice);

typedef struct {
	BOOL present;
	CGRect frame;
	CGFloat height;
} TGMessageLayoutReactionGeometry;

TGMessageLayoutReactionGeometry TGMessageLayoutReactionBlock(TGMessageItem *item,
	TGChatLayoutContext *context,
	CGFloat contentBottom,
	CGFloat boxWidth,
	CGFloat inset,
	BOOL rightAligned,
	BOOL sitsOnWallpaper);
CGFloat TGMessageLayoutReactionsBlockHeight(TGMessageItem *item, TGChatLayoutContext *context, BOOL sitsOnWallpaper);
TGMessageLayoutReactionGeometry TGMessageLayoutCommentsBlock(TGMessageItem *item,
	CGFloat contentBottom,
	CGFloat boxWidth,
	CGFloat inset);
CGFloat TGMessageLayoutCommentsBlockHeight(TGMessageItem *item);
CGFloat TGMessageLayoutBubbleBottomPad(TGMessageItem *item,
	TGChatLayoutContext *context,
	BOOL sitsOnWallpaper,
	CGFloat otherwise);
CGFloat TGMessageLayoutBareBoxTailHeight(TGMessageItem *item, TGChatLayoutContext *context, BOOL sitsOnWallpaper);
CGFloat TGMessageLayoutBareStampBoxHeight(TGMessageItem *item,
	TGChatLayoutContext *context,
	CGFloat artSide,
	BOOL sitsOnWallpaper);

UIFont *TGMessageLayoutBodyFont(TGMessageItem *item, TGChatLayoutContext *context);
CGSize TGMessageLayoutBodySize(TGMessageItem *item, TGChatLayoutContext *context);
CGSize TGMessageLayoutLinkPreviewSize(TGMessageItem *item, TGChatLayoutContext *context);
BOOL TGMessageLayoutBubbleArtworkExists(BOOL tall, BOOL outgoing);

typedef struct {
	CGFloat leadPad;
	CGFloat trailPad;
	CGFloat eyeWidth;
	CGFloat eyeGap;
	CGFloat countWidth;
	CGFloat countGap;
	CGFloat timeWidth;
	CGFloat tickGap;
	CGFloat tickWidth;
	CGFloat width;
	CGFloat eyeOffset;
	CGFloat countOffset;
	CGFloat timeOffset;
	CGFloat tickOffset;
	BOOL showsViews;
	BOOL showsTicks;
} TGMessageLayoutStampPlate;

TGMessageLayoutStampPlate TGMessageLayoutStampPlateMake(NSString *countText,
	NSString *timeText,
	UIFont *font,
	CGFloat tickWidth,
	CGFloat leadPad,
	CGFloat trailPad);

typedef struct {
	BOOL showsStamp;
	CGRect platePlate;
	CGRect plateTime;
	BOOL showsViews;
	CGRect plateViews;
	CGRect plateEye;
	BOOL showsTicks;
	CGRect plateTicks;
	BOOL showsForwardJump;
	CGRect forwardJump;
} TGMessageLayoutStampGeometry;

TGMessageLayoutStampGeometry TGMessageLayoutPlaceStampBesideBox(TGMessageItem *item,
	TGChatLayoutContext *context,
	CGRect box,
	BOOL outgoing);

TGMessageLayoutComputed TGMessageLayoutWithBesideStamp(TGMessageLayoutComputed computed,
	TGMessageItem *item,
	TGChatLayoutContext *context,
	CGRect box,
	BOOL outgoing);

TGMessageLayoutComputed TGMessageLayoutWithReactions(TGMessageLayoutComputed computed, TGMessageLayoutReactionGeometry reactions);

TGMessageLayoutComputed TGMessageLayoutBuildService(TGMessageItem *item,
	TGChatLayoutContext *context);
TGMessageLayoutComputed TGMessageLayoutBuildText(TGMessageItem *item,
	TGChatLayoutContext *context);
TGMessageLayoutComputed TGMessageLayoutBuildPhoto(TGMessageItem *item,
	TGChatLayoutContext *context);
TGMessageLayoutComputed TGMessageLayoutBuildFile(TGMessageItem *item,
	TGChatLayoutContext *context);
TGMessageLayoutComputed TGMessageLayoutBuildVoice(TGMessageItem *item,
	TGChatLayoutContext *context);
TGMessageLayoutComputed TGMessageLayoutBuildSticker(TGMessageItem *item,
	TGChatLayoutContext *context);
TGMessageLayoutComputed TGMessageLayoutBuildAnimatedSticker(TGMessageItem *item,
	TGChatLayoutContext *context);
TGMessageLayoutComputed TGMessageLayoutBuildBareEmoji(TGMessageItem *item,
	TGChatLayoutContext *context);
TGMessageLayoutComputed TGMessageLayoutBuildVideoNote(TGMessageItem *item,
	TGChatLayoutContext *context);
TGMessageLayoutComputed TGMessageLayoutBuildAlbum(TGMessageItem *item,
	TGChatLayoutContext *context);
TGMessageLayoutComputed TGMessageLayoutBuildPoll(TGMessageItem *item,
	TGChatLayoutContext *context);
TGMessageLayoutComputed TGMessageLayoutBuildChecklist(TGMessageItem *item,
	TGChatLayoutContext *context);
TGMessageLayoutComputed TGMessageLayoutBuildCall(TGMessageItem *item,
	TGChatLayoutContext *context);
TGMessageLayoutComputed TGMessageLayoutBuildRichMessage(TGMessageItem *item,
	TGChatLayoutContext *context);
TGMessageLayoutComputed TGMessageLayoutBuildLocation(TGMessageItem *item,
	TGChatLayoutContext *context);
