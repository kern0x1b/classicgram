#import "UIKit.h"
#import "TGStoryViewersCellCatalogue.h"

static NSString *TGHostCatalogueIdentifier(NSString *screen, NSInteger kind) {
	return [NSString stringWithFormat:@"%@.%ld", screen, (long)kind];
}

@implementation TGStoryViewersCellCatalogue

+ (NSString *)reuseIdentifierForKind:(TGStoryViewersRowKind)kind {
	return TGHostCatalogueIdentifier(@"StoryViewers", kind);
}

+ (Class)cellClassForKind:(TGStoryViewersRowKind)kind {
	return [NSObject class];
}

@end
