#import "TDLib.h"
#import "TGChatDerivation.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+ChatStore.h"
#import "TDLib.h"
#import "TGChatDerivation.h"
#import "TGFolderSupport.h"
#import "TGClient.h"
#import "TGClient+ChatList.h"
#import "TGFolderService.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDError.h"
#import "TGFriendlyError.h"

@implementation TGFolderSupport

+ (NSString *)glyphForIconName:(NSString *)name {
	if (![name isKindOfClass:[NSString class]] || !name.length)
		return nil;
	NSString *symbol = [TGFolderService symbolForFolderIconName:name];
	return symbol.length ? symbol : nil;
}

+ (void)offerToLeaveChatsForFolder:(NSInteger)identifier inView:(UIView *)view completion:(void (^)(NSArray *leaveChatIds, TDError *error))completion {
	[TGFolderService chatsToLeaveWhenDeletingFolder:identifier completion:^(NSArray *chats, TDError *error) {
		if (error) {
			if (completion)
				completion(nil, error);
			return;
		}
		NSMutableArray *chatIds = [NSMutableArray array];
		for (TDChat *chat in chats) {
			if (chat.identifier)
				[chatIds addObject:@(chat.identifier)];
		}
		if (chatIds.count == 0) {
			if (completion)
				completion(nil, nil);
			return;
		}
		NSString *message = TGStr_Folders_ChatsOnlyInThisFolder((NSInteger)chatIds.count);
		TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:message actions:@[
			[[TGActionSheetAction alloc] initWithTitle:TGStr_FolderLinkPreview_ButtonRemoveFolder() action:@"folder"],
			[[TGActionSheetAction alloc] initWithTitle:TGStr_FolderLinkPreview_ButtonRemoveFolderAndChats() action:@"chats" type:TGActionSheetActionTypeDestructive],
			[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel" type:TGActionSheetActionTypeCancel],
		] actionBlock:^(__unused id target, NSString *action) {
			if (!completion)
				return;
			if ([action isEqualToString:@"chats"])
				completion(chatIds, nil);
			else if ([action isEqualToString:@"folder"])
				completion(nil, nil);
		} target:[NSNull null]];
		[TGActionSheet showRetainedSheet:sheet inView:view];
	}];
}

+ (void)showFolderErrorAlert:(TDError *)error {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:@""
													message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())
										  cancelButtonTitle:TGStr_Common_OK()
											  okButtonTitle:nil
											completionBlock:nil];
	[alert show];
}

+ (void)showFolderLimitAlertForLimit:(NSInteger)limit {
	NSString *message = TGStr_ChatListFolder_LimitAlertMessageFormat((int)limit);
	NSString *title = TGStr_Premium_Limits_Folders();
	NSString *okTitle = TGStr_Common_OK();
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:title message:message
										  cancelButtonTitle:okTitle
											  okButtonTitle:nil
											completionBlock:nil];
	[alert show];
}

@end
