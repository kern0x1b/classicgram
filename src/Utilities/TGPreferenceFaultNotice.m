#import "TGPreferenceFaultNotice.h"
#import "TGStrings.h"

static void (^TGPreferenceFaultPresenter)(NSString *text) = nil;
static NSMutableArray *TGPreferenceFaultPending = nil;

@implementation TGPreferenceFaultNotice

+ (void)setPresenter:(void (^)(NSString *))presenter {
	NSArray *pending = nil;
	@synchronized ([TGPreferenceFaultNotice class]) {
		TGPreferenceFaultPresenter = [presenter copy];
		pending = TGPreferenceFaultPending;
		TGPreferenceFaultPending = nil;
	}
	for (NSString *text in pending)
		presenter(text);
}

+ (void)reportResetOfSetting:(NSString *)title {
	NSString *text = TGStr_Toast_SettingReset(title);
	void (^presenter)(NSString *text) = nil;
	@synchronized ([TGPreferenceFaultNotice class]) {
		presenter = TGPreferenceFaultPresenter;
		if (!presenter) {
			if (!TGPreferenceFaultPending)
				TGPreferenceFaultPending = [[NSMutableArray alloc] init];
			[TGPreferenceFaultPending addObject:text];
			return;
		}
	}
	presenter(text);
}

@end
