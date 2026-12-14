#import "TGCallsItemBuilder.h"
#import "TGCallHistoryGroup.h"
#import "TGCallHistoryItem.h"
#import "TGCallListRowLayout.h"
#import "TGCallsRowText.h"
#import "TGDateUtils.h"
#import "TGIcons.h"
#import "TGLocalization.h"

@implementation TGCallsItemBuilder

+ (TGCallsItem *)itemFromGroup:(TGCallHistoryGroup *)group photo:(UIImage *)photo {
	NSString *name = TGCallsDisplayName(group.name);
	NSInteger count = group.calls.count;
	TGCallHistoryItem *newest = group.newest;

	UIColor *nameColour = newest.wasMissedByMe
		? TGCallsMissedColour()
		: [UIColor blackColor];
	NSString *countText = count > 1
		? [NSString stringWithFormat:@"(%d)", (int)count]
		: nil;
	NSString *dateText = [TGDateUtils stringForMessageListDate:newest.date];
	NSString *subtitleText = count > 1
		? TGCallsKindText(newest)
		: TGCallsSubtitleText(newest);
	UIImage *arrowImage = [TGIcons callArrowOutgoing:newest.outgoing
											  missed:newest.wasMissedByMe];

	UIImage *avatarImage = photo
		? photo
		: [TGIcons avatarWithInitials:TGCallsInitials(name)
								 size:kCallAvatarSide
							 colourId:group.userId];

	return [[TGCallsItem alloc] initWithNameText:name
									  nameColour:nameColour
									   countText:countText
										dateText:dateText
									subtitleText:subtitleText
									  arrowImage:arrowImage
									 avatarImage:avatarImage];
}

@end
