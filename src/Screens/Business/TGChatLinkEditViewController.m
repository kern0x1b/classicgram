#import "TGChatLinkEditViewController.h"
#import "TGChatLinkEditContent.h"
#import "TDLib.h"
#import "TGFriendlyError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGBusinessService.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"

@interface TGChatLinkEditViewController () <TGChatLinkEditBridge>

@property (nonatomic, copy) NSString *linkIdentifier;
@property (nonatomic, copy) NSString *linkName;
@property (nonatomic, copy) NSString *bodyTextValue;
@property (nonatomic, copy) NSString *initialText;
@property (nonatomic, strong) TDFormattedText *initialFormattedText;
@property (nonatomic, assign) BOOL saving;

- (void)finishSaveWithError:(TDError *)error;

@end

@implementation TGChatLinkEditViewController

- (instancetype)initWithLink:(TDBusinessChatLink *)link {
	self = [super init];
	if (!self)
		return nil;
	self.bridge = self;
	_linkIdentifier = link.link;
	_linkName = link.title ?: @"";
	_initialText = link.text.text ?: @"";
	_initialFormattedText = link.text;
	_bodyTextValue = _initialText;
	return self;
}

#pragma mark - bridge

- (TGChatLinkEditContent *)content {
	return [[TGChatLinkEditContent alloc] init];
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (NSString *)linkName {
	return _linkName;
}

- (NSString *)nameMessage {
	return @"";
}

- (NSString *)nameDetail {
	return self.linkName.length ? self.linkName : TGStr_GroupInfo_SharedMediaNone();
}

- (NSString *)bodyText {
	return self.bodyTextValue;
}

- (BOOL)canSave {
	return !self.saving;
}

- (void)bodyChanged:(NSString *)value {
	self.bodyTextValue = value ?: @"";
}

- (void)setLinkName:(NSString *)value completion:(void (^)(BOOL success))completion {
	self.linkName = value ?: @"";
	if (completion)
		completion(YES);
}

- (void)save {
	if (self.saving)
		return;
	self.saving = YES;
	[self refreshScreen];

	NSString *text = self.bodyTextValue;
	NSString *name = self.linkName;
	__weak typeof(self) weakSelf = self;
	if (self.linkIdentifier.length) {
		TDFormattedText *formattedText = [text isEqualToString:self.initialText] ? self.initialFormattedText : nil;
		[TGBusinessService editBusinessChatLink:self.linkIdentifier
											text:text
									formattedText:formattedText
										   title:name
									  completion:^(TDError *error) {
			[weakSelf finishSaveWithError:error];
		}];
	} else {
		[TGBusinessService createBusinessChatLinkWithText:text
													title:name
											   completion:^(TDBusinessChatLink *link, TDError *error) {
												   [weakSelf finishSaveWithError:error];
											   }];
	}
}

- (void)finishSaveWithError:(TDError *)error {
	self.saving = NO;
	if (error != nil) {
		[self refreshScreen];
		[TGAlertView presentErrorWithTitle:TGStr_Business_Error_CouldNotSaveLink()
								   message:TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotSaveChatLink())];
		return;
	}
	void (^onSaved)(void) = self.onSaved;
	[self.navigationController popViewControllerAnimated:YES];
	[TGSnackbar showInView:self.navigationController.view
					  text:TGStr_Business_Links_EditLinkToastSaved()
				   seconds:2
				  onCommit:nil];
	if (onSaved)
		onSaved();
}

@end
