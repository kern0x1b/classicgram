#import "TGProfileHeaderData.h"
#import "TGProfileHeaderCell.h"

static const CGFloat kTGProfileUserHeight = 86;
static const CGFloat kTGProfileGroupHeight = 89;
static const CGFloat kTGProfileDetailHeight = 16;

static BOOL TGProfileSameText(NSString *left, NSString *right) {
	return left == right || [left isEqualToString:right];
}

TGProfileBadgeTone TGProfileBadgeToneFromText(NSString *text) {
	if ([text isEqualToString:@"accent"])
		return TGProfileBadgeToneAccent;
	if ([text isEqualToString:@"danger"])
		return TGProfileBadgeToneDanger;
	return TGProfileBadgeToneNormal;
}

@implementation TGProfileHeaderData {
	CGFloat _baseHeight;
}

@synthesize height = _height;
@synthesize detail = _detail;

+ (instancetype)profileHeaderWithVariant:(TGProfileHeaderVariant)variant {
	TGProfileHeaderData *data = [[self alloc] init];
	data->_variant = variant;
	data.height = variant == TGProfileHeaderVariantGroup ? kTGProfileGroupHeight : kTGProfileUserHeight;
	data.ring = YES;
	return data;
}

- (void)setHeight:(CGFloat)height {
	_baseHeight = height;
	_height = height + (_detail.length ? kTGProfileDetailHeight : 0);
}

- (void)setDetail:(NSString *)detail {
	_detail = [detail copy];
	_height = _baseHeight + (_detail.length ? kTGProfileDetailHeight : 0);
}

- (Class)slotCellClass {
	return [TGProfileHeaderCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)slotData {
	if (![slotData isKindOfClass:[TGProfileHeaderData class]])
		return NO;
	TGProfileHeaderData *other = slotData;
	return self.variant == other.variant && self.userId == other.userId && self.chatId == other.chatId
		&& self.chat == other.chat && self.badgeTone == other.badgeTone && self.height == other.height
		&& self.ring == other.ring && self.badgeImage == other.badgeImage && self.badgeAnimation == other.badgeAnimation
		&& self.hidden == other.hidden && TGProfileSameText(self.title, other.title)
		&& TGProfileSameText(self.badge, other.badge) && TGProfileSameText(self.detail, other.detail)
		&& TGProfileSameText(self.status, other.status) && self.statusDate == other.statusDate;
}

@end
