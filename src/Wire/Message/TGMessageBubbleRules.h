#import <Foundation/Foundation.h>

typedef struct {
	BOOL hasForwardFrom;
	BOOL originHidden;
	BOOL originChannel;
	BOOL hasForwardUser;
	BOOL hasForwardChat;
	BOOL hasForwardMessage;
} TGMessageForwardOriginFacts;

typedef struct {
	BOOL hasForwardFrom;
	BOOL inSavedMessages;
	BOOL hasForwardUser;
	BOOL hasForwardChat;
} TGMessageForwardAvatarFacts;

typedef struct {
	BOOL burnLabel;
	BOOL sticker;
	BOOL location;
	BOOL liveLocation;
	BOOL liveCountdown;
} TGMessageBubbleTextFacts;

BOOL TGMessageForwardOriginIsReachable(TGMessageForwardOriginFacts facts);
BOOL TGMessageRowCarriesForwardAvatar(TGMessageForwardAvatarFacts facts);
BOOL TGMessageBubbleIndented(BOOL outgoing, BOOL inGroup, BOOL senderNameKnown, BOOL carriesForwardAvatar);
BOOL TGMessageBubbleTextIsHidden(TGMessageBubbleTextFacts facts);
BOOL TGMessageBubbleTextIsPlainMessage(TGMessageBubbleTextFacts facts);
