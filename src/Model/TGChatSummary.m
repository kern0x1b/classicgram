#import "TGChatSummary.h"
#import "TDChat.h"
#import "TDChatPhotoInfo.h"
#import "TDChatType.h"
#import "TDChatTypeSupergroup.h"
#import "TDFile.h"
#import "TDSupergroup.h"
#import "TDUsernames.h"
#import "TDVerificationStatus.h"

@interface TGChatSummary ()
@property (nonatomic, readwrite) int64_t chatId;
@property (nonatomic, readwrite, copy) NSString *title;
@property (nonatomic, readwrite) BOOL isSaved;
@property (nonatomic, readwrite, copy, nullable) NSString *username;
@property (nonatomic, readwrite, nullable) NSNumber *photoFileId;
@property (nonatomic, readwrite, nullable) NSNumber *memberCount;
@property (nonatomic, readwrite) BOOL isChannel;
@property (nonatomic, readwrite) BOOL isGroup;
@property (nonatomic, readwrite) BOOL isPrivate;
@property (nonatomic, readwrite) BOOL isVerified;
@property (nonatomic, readwrite) BOOL isScam;
@property (nonatomic, readwrite) BOOL isFake;
@end

static NSString *TGChatSummaryUsername(TDUsernames *usernames) {
	if (!usernames)
		return nil;
	if (usernames.activeUsernames.count)
		return usernames.activeUsernames[0];
	if (usernames.editableUsername.length)
		return usernames.editableUsername;
	return nil;
}

static NSNumber *TGChatSummaryPhotoFileId(TDChatPhotoInfo *photo) {
	if (!photo.small)
		return nil;
	return @(photo.small.identifier);
}

@implementation TGChatSummary

+ (instancetype)summaryForChat:(TDChat *)chat
					supergroup:(TDSupergroup *)supergroup
				   savedChatId:(int64_t)savedChatId
					savedTitle:(NSString *)savedTitle {
	TDChatType *type = chat.type;
	BOOL isSupergroup = type.kind == TDChatTypeKindChatTypeSupergroup;
	BOOL isChannel = isSupergroup && ((TDChatTypeSupergroup *)type).isChannel;
	BOOL isSaved = savedChatId != 0 && chat.identifier == savedChatId;

	TGChatSummary *summary = [[TGChatSummary alloc] init];
	summary.chatId = chat.identifier;
	summary.title = isSaved ? savedTitle : chat.title;
	summary.isSaved = isSaved;
	summary.photoFileId = isSaved ? nil : TGChatSummaryPhotoFileId(chat.photo);
	summary.isChannel = isChannel;
	summary.isGroup = type.kind == TDChatTypeKindChatTypeBasicGroup || (isSupergroup && !isChannel);
	summary.isPrivate = type.kind == TDChatTypeKindChatTypePrivate;
	if (supergroup) {
		summary.username = TGChatSummaryUsername(supergroup.usernames);
		summary.memberCount = @(supergroup.memberCount);
		summary.isVerified = supergroup.verificationStatus.isVerified;
		summary.isScam = supergroup.verificationStatus.isScam;
		summary.isFake = supergroup.verificationStatus.isFake;
	}
	return summary;
}

@end
