#import "TGFolderEditorFields.h"

static NSString *TGFolderEditorString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : nil;
}

static BOOL TGFolderEditorFlag(id model, NSString *key) {
	return [[model objectForKey:key] boolValue];
}

NSString *TGFolderEditorIdentifier(id model) {
	return TGFolderEditorString([model objectForKey:@"identifier"]) ?: @"";
}

NSString *TGFolderEditorTitle(id model) {
	return TGFolderEditorString([model objectForKey:@"title"]) ?: @"";
}

NSString *TGFolderEditorDetail(id model) {
	return TGFolderEditorString([model objectForKey:@"detail"]);
}

BOOL TGFolderEditorValue(id model) {
	return TGFolderEditorFlag(model, @"value");
}

BOOL TGFolderEditorRemovable(id model) {
	return TGFolderEditorFlag(model, @"removable");
}

BOOL TGFolderEditorEnabled(id model) {
	return TGFolderEditorFlag(model, @"enabled");
}

int64_t TGFolderEditorColourId(id model) {
	id value = [model objectForKey:@"colourId"];
	return [value isKindOfClass:[NSNumber class]] ? [value longLongValue] : -1;
}

NSArray *TGFolderEditorColours(id model) {
	id value = [model objectForKey:@"colours"];
	return [value isKindOfClass:[NSArray class]] ? value : nil;
}

int64_t TGFolderEditorChatId(id model) {
	id value = [model objectForKey:@"chatId"];
	return [value isKindOfClass:[NSNumber class]] ? [value longLongValue] : 0;
}

BOOL TGFolderEditorIsName(id model) {
	return TGFolderEditorFlag(model, @"isName");
}

BOOL TGFolderEditorIsIcon(id model) {
	return TGFolderEditorFlag(model, @"isIcon");
}

BOOL TGFolderEditorIsColour(id model) {
	return TGFolderEditorFlag(model, @"isColour");
}

BOOL TGFolderEditorIsSwitch(id model) {
	return TGFolderEditorFlag(model, @"isSwitch");
}
