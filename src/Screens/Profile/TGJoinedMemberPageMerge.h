#ifndef TG_JOINED_MEMBER_PAGE_MERGE_H
#define TG_JOINED_MEMBER_PAGE_MERGE_H

#import <Foundation/Foundation.h>

@class TDChatInviteLinkMember;

NSArray<TDChatInviteLinkMember *> *TGJoinedMembersWithPageAppended(NSArray<TDChatInviteLinkMember *> *existing, NSArray<TDChatInviteLinkMember *> *page);

#endif
