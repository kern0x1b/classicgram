#import <Foundation/Foundation.h>

@class TDChatInviteLink;
@class TDChatJoinRequest;
@class TDError;

@interface TGInviteLinkService : NSObject

+ (void)canManageInviteLinksInChat:(int64_t)chatId
						completion:(void (^)(BOOL canManage, TDError *error))completion;

+ (void)primaryInviteLinkForChat:(int64_t)chatId
					  completion:(void (^)(NSString *link, TDError *error))completion;

+ (void)replacePrimaryInviteLinkForChat:(int64_t)chatId
							 completion:(void (^)(TDChatInviteLink *link, TDError *error))completion;

+ (void)inviteLinksForChat:(int64_t)chatId revoked:(BOOL)revoked
				completion:(void (^)(NSArray<TDChatInviteLink *> *links, TDError *error))completion;

+ (void)createInviteLinkForChat:(int64_t)chatId
						   name:(NSString *)name
				 expirationDate:(NSInteger)expirationDate
					memberLimit:(NSInteger)memberLimit
			   requiresApproval:(BOOL)requiresApproval
					 completion:(void (^)(TDChatInviteLink *link, TDError *error))completion;

+ (void)editInviteLink:(NSString *)link
				inChat:(int64_t)chatId
				  name:(NSString *)name
		expirationDate:(NSInteger)expirationDate
		   memberLimit:(NSInteger)memberLimit
	  requiresApproval:(BOOL)requiresApproval
			completion:(void (^)(TDChatInviteLink *link, TDError *error))completion;

+ (void)createSubscriptionInviteLinkForChat:(int64_t)chatId
									   name:(NSString *)name
								  starCount:(int64_t)starCount
								 completion:(void (^)(TDChatInviteLink *link, TDError *error))completion;

+ (void)editSubscriptionInviteLink:(NSString *)link
							inChat:(int64_t)chatId
							  name:(NSString *)name
						completion:(void (^)(TDChatInviteLink *link, TDError *error))completion;

+ (void)revokeInviteLink:(NSString *)link inChat:(int64_t)chatId
			  completion:(void (^)(TDError *error))completion;

+ (void)deleteRevokedInviteLink:(NSString *)link inChat:(int64_t)chatId
					 completion:(void (^)(TDError *error))completion;

+ (void)deleteAllRevokedInviteLinksInChat:(int64_t)chatId
							   completion:(void (^)(TDError *error))completion;

+ (void)joinRequestsForChat:(int64_t)chatId
				 inviteLink:(NSString *)inviteLink
					  query:(NSString *)query
			  offsetRequest:(TDChatJoinRequest *)offsetRequest
					  limit:(NSInteger)limit
				 completion:(void (^)(NSArray<TDChatJoinRequest *> *requests, NSInteger total, TDChatJoinRequest *nextOffset, TDError *error))completion;

+ (void)processJoinRequestFromUser:(int64_t)userId
							inChat:(int64_t)chatId
						   approve:(BOOL)approve
						completion:(void (^)(TDError *error))completion;

+ (void)processAllJoinRequestsInChat:(int64_t)chatId
						  inviteLink:(NSString *)inviteLink
							 approve:(BOOL)approve
						  completion:(void (^)(TDError *error))completion;

+ (void)sendInviteLinkText:(NSString *)text
					toChat:(int64_t)chatId
				completion:(void (^)(BOOL ok))completion;

@end
