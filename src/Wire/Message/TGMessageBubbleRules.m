#import "TGMessageBubbleRules.h"

BOOL TGMessageForwardOriginIsReachable(TGMessageForwardOriginFacts facts) {
	if (!facts.hasForwardFrom)
		return NO;
	if (facts.originHidden)
		return NO;
	if (facts.originChannel)
		return facts.hasForwardChat && facts.hasForwardMessage;
	if (facts.hasForwardUser)
		return YES;
	return facts.hasForwardChat;
}

BOOL TGMessageRowCarriesForwardAvatar(TGMessageForwardAvatarFacts facts) {
	if (!facts.hasForwardFrom)
		return NO;
	if (!facts.inSavedMessages)
		return NO;
	return facts.hasForwardUser || facts.hasForwardChat;
}

BOOL TGMessageBubbleIndented(BOOL outgoing, BOOL inGroup, BOOL senderNameKnown, BOOL carriesForwardAvatar) {
	if (outgoing)
		return NO;
	if (inGroup)
		return senderNameKnown;
	return carriesForwardAvatar;
}

BOOL TGMessageBubbleTextIsHidden(TGMessageBubbleTextFacts facts) {
	return facts.sticker || facts.location;
}

BOOL TGMessageBubbleTextIsPlainMessage(TGMessageBubbleTextFacts facts) {
	if (facts.burnLabel)
		return NO;
	if (facts.sticker)
		return NO;
	if (facts.location)
		return NO;
	if (facts.liveLocation && facts.liveCountdown)
		return NO;
	return YES;
}
