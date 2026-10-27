#import "TGCallsItemBuilder.h"
#import "TGCallListCell.h"
#import "TGCallsRowText.h"
#import "TGDateUtils.h"
#import "TGIcons.h"
#import "TGLocalization.h"

@implementation TGCallsItemBuilder

+ (TGCallsItem *)itemFromGroup:(NSDictionary *)group photo:(UIImage *)photo {
	NSString *name = TGCallsDisplayName(group);
	NSInteger count = [group[@"calls"] count];
	NSDictionary *newest = [group[@"calls"] firstObject] ?: group;

	UIColor *nameColour = TGCallsWasMissedByMe(group)
		? TGCallsMissedColour()
		: [UIColor blackColor];
	NSString *countText = count > 1
		? [NSString stringWithFormat:@"(%d)", (int)count]
		: nil;
	NSString *dateText = [TGDateUtils stringForMessageListDate:[group[@"date"] intValue]];
	NSString *subtitleText = count > 1
		? TGCallsKindText(newest)
		: TGCallsSubtitleText(newest);
	UIImage *arrowImage = [TGIcons callArrowOutgoing:[group[@"outgoing"] boolValue]
											  missed:TGCallsWasMissedByMe(group)];

	NSNumber *userId = [group[@"userId"] isKindOfClass:NSNumber.class] ? group[@"userId"] : nil;
	UIImage *avatarImage = photo ?: [TGIcons avatarWithInitials:TGCallsInitials(name)
														   size:kCallAvatarSide
													   colourId:[userId longLongValue]];

	return [[TGCallsItem alloc] initWithNameText:name
									  nameColour:nameColour
									   countText:countText
										dateText:dateText
									subtitleText:subtitleText
									  arrowImage:arrowImage
									 avatarImage:avatarImage];
}

@end
