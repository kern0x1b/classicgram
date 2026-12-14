#import "TGBotAddToChat.h"
#import "TGBotAdminRights.h"
#import "TGBotDerivation.h"
#import "TGBotService.h"
#import "TGBotStartLink.h"
#import "TGChatIdPickerViewController.h"
#import "TDError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "UIViewController+TGListPopover.h"

static TDError *TGBotAddFailure(NSString *code) {
	return [[TDError alloc] initWithCode:400 message:code];
}

@implementation TGBotAddToChat

+ (void)presentForLink:(NSString *)link
		fromController:(UIViewController *)owner
			anchorRect:(CGRect)anchorRect
			anchorView:(UIView *)anchorView
			completion:(void (^)(int64_t chatId, TDError *error))completion {
	if (!link.length || owner == nil) {
		if (completion)
			completion(0, TGBotAddFailure(@"notFound"));
		return;
	}

	[TGBotService internalLinkTypeWithLink:link completion:^(TDInternalLinkType *type, TDError *error) {
		if (error) {
			if (completion)
				completion(0, error);
			return;
		}
		TGBotStartLink *startLink = [TGBotStartLink linkForType:type];
		if (!startLink || startLink.kind == TGBotStartLinkKindPrivate) {
			if (completion)
				completion(0, TGBotAddFailure(@"notFound"));
			return;
		}
		BOOL channel = startLink.kind == TGBotStartLinkKindChannel;
		NSDictionary *rights = TGBotAdminRightsDictionary(startLink.administratorRights);
		NSString *parameter = startLink.parameter;

		[TGBotService resolveBotForUsername:startLink.username completion:^(int64_t botUserId, TDError *resolveError) {
			if (resolveError) {
				if (completion)
					completion(0, resolveError);
				return;
			}
			[TGBotService chatsAcceptingBots:channel completion:^(NSArray *chats) {
				if (!chats.count) {
					if (completion)
						completion(0, TGBotAddFailure(@"noChats"));
					return;
				}
				[self presentPickerForChats:chats
								  botUserId:botUserId
						administratorRights:rights
								  parameter:parameter
							 fromController:owner
								 anchorRect:anchorRect
								 anchorView:anchorView
								 completion:completion];
			}];
		}];
	}];
}

+ (void)presentPickerForChats:(NSArray *)chats
					botUserId:(int64_t)botUserId
		  administratorRights:(NSDictionary *)rights
					parameter:(NSString *)parameter
			   fromController:(UIViewController *)owner
				   anchorRect:(CGRect)anchorRect
				   anchorView:(UIView *)anchorView
				   completion:(void (^)(int64_t chatId, TDError *error))completion {
	NSMutableArray *chatIds = [NSMutableArray array];
	NSMutableDictionary *titles = [NSMutableDictionary dictionary];
	for (NSDictionary *chat in chats) {
		NSNumber *chatId = chat[@"chatId"];
		if (![chatId isKindOfClass:NSNumber.class])
			continue;
		[chatIds addObject:chatId];
		if ([chat[@"title"] isKindOfClass:NSString.class])
			titles[chatId] = chat[@"title"];
	}

	TGChatIdPickerViewController *picker = [[TGChatIdPickerViewController alloc] init];
	picker.chatIds = [chatIds copy];
	picker.titles = [titles copy];
	picker.singleSelection = YES;
	picker.title = TGBotAdminRightsRequested(rights)
		? TGStr_Bot_AddAsAdmin()
		: TGStr_Bot_AddToChat();
	picker.prompt = TGStr_Bot_AddToChatPrompt();
	picker.onConfirm = ^(NSArray *picked) {
		NSNumber *chosen = picked.firstObject;
		if (![chosen isKindOfClass:NSNumber.class]) {
			if (completion)
				completion(0, nil);
			return;
		}
		[TGBotService addBot:botUserId
					  toChat:[chosen longLongValue]
		 administratorRights:rights
				   parameter:parameter
				  completion:completion];
	};

	UINavigationController *navigation = owner.navigationController;
	if (navigation != nil) {
		[navigation pushViewController:picker animated:YES];
		return;
	}

	UINavigationController *wrapper =
		[[UINavigationController alloc] initWithRootViewController:picker];
	[[TGTheme shared] styleNavigationBar:wrapper.navigationBar];
	if (anchorView != nil) {
		[owner tg_presentListController:wrapper fromRect:anchorRect inView:anchorView];
		return;
	}
	if (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad)
		wrapper.modalPresentationStyle = UIModalPresentationPageSheet;
	[owner presentViewController:wrapper animated:YES completion:nil];
}

@end
