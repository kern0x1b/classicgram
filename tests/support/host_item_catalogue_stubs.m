#import "UIKit.h"
#import "TGStorageDownloadsCellCatalogue.h"
#import "TGStoryViewersCellCatalogue.h"

static NSString *TGHostCatalogueIdentifier(NSString *screen, NSInteger kind) {
	return [NSString stringWithFormat:@"%@.%ld", screen, (long)kind];
}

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
