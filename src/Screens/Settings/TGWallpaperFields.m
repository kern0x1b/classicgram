#import "TGWallpaperFields.h"

static NSString *TGWallpaperString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : nil;
}

static BOOL TGWallpaperFlag(id model, NSString *key) {
	return [[model objectForKey:key] boolValue];
}

NSString *TGWallpaperIdentifier(id model) {
	return TGWallpaperString([model objectForKey:@"identifier"]) ?: @"";
}

NSString *TGWallpaperTitle(id model) {
	return TGWallpaperString([model objectForKey:@"title"]) ?: @"";
}

NSString *TGWallpaperDetail(id model) {
	return TGWallpaperString([model objectForKey:@"detail"]) ?: @"";
}

id TGWallpaperImage(id model) {
	return [model objectForKey:@"image"];
}

BOOL TGWallpaperValue(id model) {
	return TGWallpaperFlag(model, @"value");
}

BOOL TGWallpaperIsCustom(id model) {
	return TGWallpaperFlag(model, @"isCustom");
}

BOOL TGWallpaperIsColour(id model) {
	return TGWallpaperFlag(model, @"isColour");
}

BOOL TGWallpaperIsGradient(id model) {
	return TGWallpaperFlag(model, @"isGradient");
}

BOOL TGWallpaperIsBlur(id model) {
	return TGWallpaperFlag(model, @"isBlur");
}

BOOL TGWallpaperIsRemove(id model) {
	return TGWallpaperFlag(model, @"isRemove");
}

BOOL TGWallpaperIsImage(id model) {
	return TGWallpaperFlag(model, @"isImage");
}

BOOL TGWallpaperIsStatus(id model) {
	return TGWallpaperFlag(model, @"isStatus");
}
