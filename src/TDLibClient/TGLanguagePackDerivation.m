#import "TGLanguagePackDerivation.h"
#import "TDLib.h"

static void TGLanguagePackAddForm(NSMutableDictionary *forms, NSString *name, NSString *text) {
	if (text.length)
		forms[name] = text;
}

static id TGLanguagePackStringText(TDLanguagePackStringValue *value) {
	if ([value isKindOfClass:TDLanguagePackStringValueOrdinary.class])
		return ((TDLanguagePackStringValueOrdinary *)value).value;
	if (![value isKindOfClass:TDLanguagePackStringValuePluralized.class])
		return nil;
	TDLanguagePackStringValuePluralized *plural = (TDLanguagePackStringValuePluralized *)value;
	NSMutableDictionary *forms = [NSMutableDictionary dictionary];
	TGLanguagePackAddForm(forms, @"zero", plural.zeroValue);
	TGLanguagePackAddForm(forms, @"one", plural.oneValue);
	TGLanguagePackAddForm(forms, @"two", plural.twoValue);
	TGLanguagePackAddForm(forms, @"few", plural.fewValue);
	TGLanguagePackAddForm(forms, @"many", plural.manyValue);
	TGLanguagePackAddForm(forms, @"other", plural.otherValue);
	return forms.count ? forms : nil;
}

NSDictionary *TGLanguagePackRuntimeStrings(TDLanguagePackStrings *pack) {
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	for (TDLanguagePackString *item in pack.strings) {
		id value = TGLanguagePackStringText(item.value);
		if (item.key.length && value)
			out[item.key] = value;
	}
	return out;
}
