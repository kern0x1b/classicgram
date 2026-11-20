#import "TGProxyEditFields.h"

static id TGProxyEditObject(id model, NSString *key) {
	return [model isKindOfClass:[NSDictionary class]] ? [model objectForKey:key] : nil;
}

NSString *TGProxyEditIdentifier(id model) {
	id value = TGProxyEditObject(model, @"identifier");
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGProxyEditTitle(id model) {
	id value = TGProxyEditObject(model, @"title");
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGProxyEditDetail(id model) {
	id value = TGProxyEditObject(model, @"detail");
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

BOOL TGProxyEditChecked(id model) {
	return [TGProxyEditObject(model, @"checked") boolValue];
}

NSString *TGProxyEditValue(id model) {
	id value = TGProxyEditObject(model, @"value");
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGProxyEditPlaceholder(id model) {
	id value = TGProxyEditObject(model, @"placeholder");
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

BOOL TGProxyEditNumeric(id model) {
	return [TGProxyEditObject(model, @"numeric") boolValue];
}

BOOL TGProxyEditSecure(id model) {
	return [TGProxyEditObject(model, @"secure") boolValue];
}

BOOL TGProxyEditFocused(id model) {
	return [TGProxyEditObject(model, @"focused") boolValue];
}
