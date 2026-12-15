#import "TGCallsIcons.h"
#import "TGIcons.h"
#import "TGTheme.h"

@implementation TGCallsIcons

+ (instancetype)shared {
	static TGCallsIcons *shared = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		shared = [[TGCallsIcons alloc] init];
	});
	return shared;
}

- (UIColor *)missedColour {
	return [[TGTheme shared] groupedDestructiveColour];
}

- (UIImage *)arrowImageForOutgoing:(BOOL)outgoing missed:(BOOL)missed {
	return [TGIcons callArrowOutgoing:outgoing missed:missed];
}

- (UIImage *)avatarWithInitials:(NSString *)initials size:(CGFloat)size colourId:(int64_t)colourId {
	return [TGIcons avatarWithInitials:initials size:size colourId:colourId];
}

@end
