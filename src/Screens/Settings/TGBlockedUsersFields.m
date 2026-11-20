#import "TGBlockedUsersFields.h"
#import "TGBlockedSender.h"
#import "TGStrings.h"

NSString *TGBlockedUsersTitle(TGBlockedSender *sender) {
	return sender.name ?: TGStr_User_DeletedAccount();
}

NSString *TGBlockedUsersDetail(TGBlockedSender *sender) {
	if (sender.isChat)
		return TGStr_Conversation_InfoGroup();
	if (sender.username.length)
		return [@"@" stringByAppendingString:sender.username];
	return @"";
}
