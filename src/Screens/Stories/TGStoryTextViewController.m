#import "TGStoryTextViewController.h"
#import "TGStoryTextContent.h"
#import "TGRichText.h"
#import "TGTheme.h"
#import "TGWebViewController.h"
#import "TDLib.h"

@interface TGStoryTextViewController () <TGStoryTextBridge>
@property (nonatomic, copy) NSString *screenTitle;
@property (nonatomic, strong) NSAttributedString *bodyText;
@end

@implementation TGStoryTextViewController

- (instancetype)initWithCaption:(TDFormattedText *)caption title:(NSString *)title {
	self = [super init];
	if (self) {
		self.bridge = self;
		self.screenTitle = title;
		TGTheme *theme = [TGTheme shared];
		TGRichTextPalette *palette = [TGRichTextPalette
			paletteWithFont:[UIFont systemFontOfSize:15]
					 colour:[theme primaryTextColour]
				 linkColour:[theme groupedActionColour]
			   accentColour:[theme groupedActionColour]];
		self.bodyText = TGRichTextBuild(caption.text, caption.entities, palette, NO);
	}
	return self;
}

- (TGStoryTextContent *)content {
	TGStoryTextContent *content = [[TGStoryTextContent alloc] init];
	content.screenTitle = self.screenTitle;
	content.body = self.bodyText;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)openLink:(NSDictionary *)link {
	NSString *kind = link[TGRichLinkKindKey];
	NSString *value = link[TGRichLinkValueKey];
	if (![kind isEqualToString:@"url"] || ![value isKindOfClass:NSString.class] || !value.length)
		return;
	[TGWebViewController openURLString:value fromViewController:self];
}

@end
