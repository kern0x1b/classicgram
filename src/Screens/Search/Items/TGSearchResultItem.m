#import "TGSearchResultItem.h"
#import "TGTableSlot.h"

static BOOL TGSearchResultTextEqual(NSString *left, NSString *right) {
	return left == right || [left isEqualToString:right];
}

static BOOL TGSearchResultObjectEqual(id left, id right) {
	return left == right || [left isEqual:right];
}

@implementation TGSearchResultItem

- (instancetype)initWithKind:(TGSearchRowKind)kind
			 reuseIdentifier:(NSString *)reuseIdentifier
				   cellClass:(Class)cellClass
				  titleFirst:(NSString *)titleFirst
				 titleSecond:(NSString *)titleSecond
				  authorText:(NSString *)authorText
				subtitleText:(NSString *)subtitleText
					dateText:(NSString *)dateText
			  avatarColourId:(int64_t)avatarColourId
				 avatarTitle:(NSString *)avatarTitle
				avatarFileId:(NSNumber *)avatarFileId
		 avatarIsPrecomputed:(BOOL)avatarIsPrecomputed
		   avatarPrecomputed:(UIImage *)avatarPrecomputed {
	self = [super init];
	if (!self)
		return nil;

	_kind = kind;
	_reuseIdentifier = [reuseIdentifier copy];
	_cellClass = cellClass;
	_titleFirst = [titleFirst copy];
	_titleSecond = [titleSecond copy];
	_authorText = [authorText copy];
	_subtitleText = [subtitleText copy];
	_dateText = [dateText copy];
	_avatarColourId = avatarColourId;
	_avatarTitle = [avatarTitle copy];
	_avatarFileId = [avatarFileId copy];
	_avatarIsPrecomputed = avatarIsPrecomputed;
	_avatarPrecomputed = avatarPrecomputed;

	return self;
}

- (Class)slotCellClass {
	return _cellClass;
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGSearchResultItem class]])
		return NO;
	TGSearchResultItem *other = (TGSearchResultItem *)data;
	return _kind == other->_kind
		&& _cellClass == other->_cellClass
		&& TGSearchResultTextEqual(_reuseIdentifier, other->_reuseIdentifier)
		&& TGSearchResultTextEqual(_titleFirst, other->_titleFirst)
		&& TGSearchResultTextEqual(_titleSecond, other->_titleSecond)
		&& TGSearchResultTextEqual(_authorText, other->_authorText)
		&& TGSearchResultTextEqual(_subtitleText, other->_subtitleText)
		&& TGSearchResultTextEqual(_dateText, other->_dateText)
		&& _avatarColourId == other->_avatarColourId
		&& TGSearchResultTextEqual(_avatarTitle, other->_avatarTitle)
		&& TGSearchResultObjectEqual(_avatarFileId, other->_avatarFileId)
		&& _avatarIsPrecomputed == other->_avatarIsPrecomputed
		&& _avatarPrecomputed == other->_avatarPrecomputed;
}

- (UIImage *)avatarForSize:(CGFloat)size {
	if (_avatarIsPrecomputed)
		return _avatarPrecomputed;
	return self.avatarProvider ? self.avatarProvider(size) : nil;
}

+ (instancetype)dataWithItem:(TGSearchResultItem *)item {
	return item;
}

@end
