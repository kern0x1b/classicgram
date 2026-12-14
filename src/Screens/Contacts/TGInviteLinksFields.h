#import <Foundation/Foundation.h>

@class TDChatInviteLink;
@class TDChatJoinRequest;

NSString *TGInviteLinksLinkKey(TDChatInviteLink *link);
NSString *TGInviteLinksRequestKey(TDChatJoinRequest *request);
NSString *TGInviteLinksRowKey(NSDictionary *row);

NSString *TGInviteLinksRowTitle(NSDictionary *row);
NSString *TGInviteLinksRowSubtitle(NSDictionary *row);
id TGInviteLinksRowImage(NSDictionary *row);
NSString *TGInviteLinksRowRemoveTitle(NSDictionary *row);
BOOL TGInviteLinksRowIsAction(NSDictionary *row);
BOOL TGInviteLinksRowIsRequest(NSDictionary *row);
BOOL TGInviteLinksRowIsRequestPlain(NSDictionary *row);
BOOL TGInviteLinksRowIsLink(NSDictionary *row);
BOOL TGInviteLinksRowIsLinkPlain(NSDictionary *row);
BOOL TGInviteLinksRowIsDestructive(NSDictionary *row);
