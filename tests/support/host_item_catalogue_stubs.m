#import "UIKit.h"
#import "TGOwnedSetsCellCatalogue.h"
#import "TGStarsListCellCatalogue.h"
#import "TGStorageDownloadsCellCatalogue.h"
#import "TGStoryViewersCellCatalogue.h"

static NSString *TGHostCatalogueIdentifier(NSString *screen, NSInteger kind) {
	return [NSString stringWithFormat:@"%@.%ld", screen, (long)kind];
}

@implementation TGOwnedSetsCellCatalogue

+ (NSString *)reuseIdentifierForKind:(TGOwnedSetsRowKind)kind {
	return TGHostCatalogueIdentifier(@"OwnedSets", kind);
}

+ (Class)cellClassForKind:(TGOwnedSetsRowKind)kind {
	return [NSObject class];
}

+ (UITableViewCellStyle)cellStyleForKind:(TGOwnedSetsRowKind)kind {
	return UITableViewCellStyleDefault;
}

@end

@implementation TGStarsListCellCatalogue

+ (NSString *)reuseIdentifierForKind:(TGStarsListRowKind)kind {
	return TGHostCatalogueIdentifier(@"StarsList", kind);
}

+ (Class)cellClassForKind:(TGStarsListRowKind)kind {
	return [NSObject class];
}

+ (UITableViewCellStyle)cellStyleForKind:(TGStarsListRowKind)kind {
	return UITableViewCellStyleDefault;
}

@end

@implementation TGStorageDownloadsCellCatalogue

+ (NSString *)reuseIdentifierForKind:(TGStorageDownloadsRowKind)kind {
	return TGHostCatalogueIdentifier(@"StorageDownloads", kind);
}

+ (Class)cellClassForKind:(TGStorageDownloadsRowKind)kind {
	return [NSObject class];
}

+ (UITableViewCellStyle)cellStyleForKind:(TGStorageDownloadsRowKind)kind {
	return UITableViewCellStyleDefault;
}

@end

@implementation TGStoryViewersCellCatalogue

+ (NSString *)reuseIdentifierForKind:(TGStoryViewersRowKind)kind {
	return TGHostCatalogueIdentifier(@"StoryViewers", kind);
}

+ (Class)cellClassForKind:(TGStoryViewersRowKind)kind {
	return [NSObject class];
}

@end
