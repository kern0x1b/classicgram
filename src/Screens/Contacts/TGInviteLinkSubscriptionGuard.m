#import "TGInviteLinkSubscriptionGuard.h"
#import "TDLib.h"

BOOL TGInviteLinkIsSubscriptionLink(TDChatInviteLink *link) {
	return link.subscriptionPricing.starCount > 0;
}
