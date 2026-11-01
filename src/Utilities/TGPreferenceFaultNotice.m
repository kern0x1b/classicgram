#import "TGPreferenceFaultNotice.h"
#import "TGStrings.h"

static BOOL (^TGPreferenceFaultPresenter)(NSString *text) = nil;
static NSMutableArray *TGPreferenceFaultPending = nil;

@implementation TGPreferenceFaultNotice

+ (void)setPresenter:(BOOL (^)(NSString *))presenter {
	@synchronized ([TGPreferenceFaultNotice class]) {
		TGPreferenceFaultPresenter = [presenter copy];
	}
	[self presentPending];
}

+ (void)reportResetOfSetting:(NSString *)title {
	@synchronized ([TGPreferenceFaultNotice class]) {
		if (!TGPreferenceFaultPending)
			TGPreferenceFaultPending = [[NSMutableArray alloc] init];
		[TGPreferenceFaultPending addObject:TGStr_Toast_SettingReset(title)];
	}
	[self presentPending];
}

+ (void)presentPending {
	if (![NSThread isMainThread]) {
		dispatch_async(dispatch_get_main_queue(), ^{
			[self presentPending];
		});
		return;
	}
	BOOL (^presenter)(NSString *text) = nil;
	@synchronized ([TGPreferenceFaultNotice class]) {
		presenter = TGPreferenceFaultPresenter;
	}
	while (presenter) {
		NSString *text = nil;
		@synchronized ([TGPreferenceFaultNotice class]) {
			text = [TGPreferenceFaultPending firstObject];
		}
		if (!text || !presenter(text))
			return;
		@synchronized ([TGPreferenceFaultNotice class]) {
			[TGPreferenceFaultPending removeObjectAtIndex:0];
		}
	}
}

@end
