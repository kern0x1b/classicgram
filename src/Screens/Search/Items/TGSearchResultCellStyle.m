#import "TGSearchResultCellStyle.h"
#import "TGSearchResultCellCatalogue.h"
#import "TGIcons.h"

@implementation TGSearchResultCellStyle

- (NSString *)reuseIdentifierForKind:(TGSearchRowKind)kind {
	return [TGSearchResultCellCatalogue reuseIdentifierForKind:kind];
}

- (Class)cellClassForKind:(TGSearchRowKind)kind {
	return [TGSearchResultCellCatalogue cellClassForKind:kind];
}

- (UIImage *)avatarWithInitials:(NSString *)initials size:(CGFloat)size colourId:(int64_t)colourId {
	return [TGIcons avatarWithInitials:initials size:size colourId:colourId];
}

@end
