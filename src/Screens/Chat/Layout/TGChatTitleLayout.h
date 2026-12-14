#import <UIKit/UIKit.h>

extern const CGFloat TGChatTitleAvatarSide;

typedef struct {
	CGFloat screenWidth;
	BOOL hasLeftView;
	CGFloat leftViewWidth;
	BOOL hasRightView;
	CGFloat rightViewWidth;
	CGFloat nameWidth;
	BOOL hasStatus;
	CGFloat statusWidth;
	BOOL hasMark;
	CGSize markSize;
	BOOL hasPremium;
	CGSize premiumSize;
	BOOL muted;
	CGSize muteSize;
} TGChatTitleInputs;

typedef struct {
	CGRect header;
	CGRect name;
	CGRect status;
	CGRect mark;
	CGRect premium;
	CGRect mute;
} TGChatTitleFrames;

TGChatTitleFrames TGChatTitleFramesMake(TGChatTitleInputs inputs);
CGRect TGChatTitleAvatarFrame(void);
