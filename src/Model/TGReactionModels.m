#import "TGReactionModels.h"
#import "TGPerfLogging.h"

NSArray *TGReactionTypedElements(id value, Class expected) {
	if (![value isKindOfClass:NSArray.class])
		return @[];
	NSMutableArray *out = [NSMutableArray arrayWithCapacity:[value count]];
	for (id element in value) {
		if ([element isKindOfClass:expected]) {
			[out addObject:element];
			continue;
		}
		if (TGPerfLogging())
			NSLog(@"TGReactions: dropped a %@ where a %@ was expected (keys %@): %@",
				NSStringFromClass([element class]), NSStringFromClass(expected),
				[element isKindOfClass:NSDictionary.class] ? [[element allKeys] componentsJoinedByString:@","] : @"-",
				[NSThread callStackSymbols]);
	}
	return out;
}

@implementation TGReactionChip

- (instancetype)initWithEmoji:(NSString *)emoji
						count:(NSInteger)count
					   chosen:(BOOL)chosen
					   custom:(BOOL)custom
						 paid:(BOOL)paid
				customEmojiId:(NSString *)customEmojiId
		 canGetAddedReactions:(BOOL)canGetAddedReactions
						label:(NSString *)label {
	self = [super init];
	if (self) {
		_emoji = [emoji copy];
		_count = count;
		_chosen = chosen;
		_custom = custom;
		_paid = paid;
		_customEmojiId = [customEmojiId copy];
		_canGetAddedReactions = canGetAddedReactions;
		_label = [label copy];
	}
	return self;
}

- (TGReactionChip *)chipWithEmoji:(NSString *)emoji {
	return [[TGReactionChip alloc] initWithEmoji:emoji
										   count:self.count
										  chosen:self.chosen
										  custom:self.custom
											paid:self.paid
								   customEmojiId:self.customEmojiId
							canGetAddedReactions:self.canGetAddedReactions
										   label:self.label];
}

+ (NSString *)summaryOfChips:(NSArray<TGReactionChip *> *)chips {
	NSMutableArray *parts = [NSMutableArray array];
	for (TGReactionChip *chip in TGReactionTypedElements(chips, TGReactionChip.class))
		[parts addObject:[NSString stringWithFormat:@"%@ %ld", chip.emoji, (long)chip.count]];
	return [parts componentsJoinedByString:@"  "];
}

@end

@implementation TGReactionReactor

- (instancetype)initWithSenderId:(int64_t)senderId
							name:(NSString *)name
						   emoji:(NSString *)emoji
				   customEmojiId:(NSString *)customEmojiId
							date:(int32_t)date
						   stars:(NSInteger)stars
							 top:(BOOL)top
					   anonymous:(BOOL)anonymous {
	self = [super init];
	if (self) {
		_senderId = senderId;
		_name = [name copy];
		_emoji = [emoji copy];
		_customEmojiId = [customEmojiId copy];
		_date = date;
		_stars = stars;
		_isTop = top;
		_isAnonymous = anonymous;
	}
	return self;
}

- (TGReactionReactor *)reactorWithEmoji:(NSString *)emoji {
	return [[TGReactionReactor alloc] initWithSenderId:self.senderId
												  name:self.name
												 emoji:emoji
										 customEmojiId:self.customEmojiId
												  date:self.date
												 stars:self.stars
												   top:self.isTop
											 anonymous:self.isAnonymous];
}

@end

@implementation TGReactionAvailability

- (instancetype)initWithEmoji:(NSArray<NSString *> *)emoji
			needsPremiumEmoji:(NSSet<NSString *> *)needsPremiumEmoji
					   reason:(NSString *)reason {
	self = [super init];
	if (self) {
		_emoji = [emoji copy];
		_needsPremiumEmoji = [needsPremiumEmoji copy];
		_reason = [reason copy];
	}
	return self;
}

@end
