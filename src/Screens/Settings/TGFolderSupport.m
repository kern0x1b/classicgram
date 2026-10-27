#import "TGFolderSupport.h"
#import "TGClient.h"
#import "TGClient+ChatList.h"
#import "TGAlertView.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@implementation TGFolderSupport

+ (NSString *)glyphForIconName:(NSString *)name {
	if (![name isKindOfClass:[NSString class]] || !name.length)
		return nil;
	NSString *symbol = [[TGClient shared] symbolForFolderIconName:name];
	return symbol.length ? symbol : nil;
}

+ (void)offerToLeaveChatsForFolder:(NSInteger)identifier completion:(void (^)(NSArray *leaveChatIds))completion {
	[[TGClient shared] chatsToLeaveWhenDeletingFolder:identifier completion:^(NSArray *chats) {
		NSMutableArray *chatIds = [NSMutableArray array];
		if ([chats isKindOfClass:[NSArray class]]) {
			for (NSDictionary *row in chats) {
				if (![row isKindOfClass:[NSDictionary class]])
					continue;
				NSNumber *chatId = row[@"id"];
				if ([chatId isKindOfClass:[NSNumber class]])
					[chatIds addObject:chatId];
			}
		}
		if (chatIds.count == 0) {
			if (completion)
				completion(nil);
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
							 completion(leave ? chatIds : nil);
					 }];
		[sheet show];
	}];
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
