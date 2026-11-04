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
#import "TGAlertView.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDError.h"
#import "TGFriendlyError.h"

@implementation TGFolderSupport

+ (NSString *)glyphForIconName:(NSString *)name {
	if (![name isKindOfClass:[NSString class]] || !name.length)
		return nil;
	NSString *symbol = [[TGClient shared] symbolForFolderIconName:name];
	return symbol.length ? symbol : nil;
}

+ (void)offerToLeaveChatsForFolder:(NSInteger)identifier completion:(void (^)(NSArray *leaveChatIds, TDError *error))completion {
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
		TGAlertView *sheet = [TGAlertView alloc];
		sheet = [sheet initWithTitle:TGStr_FolderLinkPreview_ButtonRemoveFolderAndChats()
							 message:message
				   cancelButtonTitle:TGStr_FolderLinkPreview_ButtonRemoveFolder()
				   otherButtonTitles:@[ TGStr_FolderLinkPreview_ButtonRemoveFolderAndChats() ]
					 completionBlock:^(bool leave) {
						 if (completion)
							 completion(leave ? chatIds : nil, nil);
					 }];
		[sheet show];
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
