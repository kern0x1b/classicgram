#import "TGBusinessChatLinkEditScreenBridge.h"
#import "TGBusinessChatLinkEditContent.h"
#import "TGBusinessService.h"
#import "TGFriendlyError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"

@implementation TGBusinessChatLinkEditScreenBridge {
	NSString *_linkIdentifier;
	NSString *_linkName;
	NSString *_linkText;
	NSString *_initialText;
	TDFormattedText *_initialFormattedText;
	BOOL _saving;
	NSString *_formErrorText;
}

- (instancetype)initWithLink:(TDBusinessChatLink *)link {
	self = [super init];
	if (self) {
		_linkIdentifier = link.link;
		_linkName = link.title ?: @"";
		_linkText = link.text.text ?: @"";
		_initialText = link.text.text ?: @"";
		_initialFormattedText = link.text;
	}
	return self;
}

- (TGBusinessChatLinkEditContent *)content {
	TGBusinessChatLinkEditContent *content = [[TGBusinessChatLinkEditContent alloc] init];
	content.linkName = _linkName;
	content.linkText = _linkText;
	return content;
}

- (BOOL)saveEnabled {
	return !_saving;
}

- (NSString *)textFooter {
	return _formErrorText ?: TGStr_Business_Links_PreviewText();
}

- (BOOL)formFailed {
	return _formErrorText != nil;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (void)setLinkName:(NSString *)value {
	_linkName = value;
	[self clearFormError];
}

- (void)setLinkText:(NSString *)value {
	_linkText = value;
	[self clearFormError];
}

- (void)clearFormError {
	if (!_formErrorText)
		return;
	_formErrorText = nil;
	[self changed];
}

- (void)changed {
	if (self.onChanged)
		self.onChanged();
}

- (void)save {
	if (_saving)
		return;
	_saving = YES;
	_formErrorText = nil;
	[self changed];
	NSString *text = _linkText;
	NSString *name = _linkName;
	__weak typeof(self) weakSelf = self;
	if (_linkIdentifier.length) {
		TDFormattedText *formattedText = [text isEqualToString:_initialText] ? _initialFormattedText : nil;
		[TGBusinessService editBusinessChatLink:_linkIdentifier
										   text:text
								  formattedText:formattedText
										  title:name
									 completion:^(TDError *error) {
										 __strong typeof(weakSelf) strongSelf = weakSelf;
										 if (strongSelf)
											 [strongSelf saveFinishedWithError:error];
									 }];
	} else {
		[TGBusinessService createBusinessChatLinkWithText:text
													title:name
											   completion:^(TDBusinessChatLink *link, TDError *error) {
												   __strong typeof(weakSelf) strongSelf = weakSelf;
												   if (strongSelf)
													   [strongSelf saveFinishedWithError:error];
											   }];
	}
}

- (void)saveFinishedWithError:(TDError *)error {
	_saving = NO;
	if (error != nil) {
		_formErrorText = TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotSaveChatLink());
		[self changed];
		return;
	}
	if (self.onSaved)
		self.onSaved();
}

@end
