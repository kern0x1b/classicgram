#import "TGEmojiStatusPickerFields.h"

NSString *TGEmojiStatusPickerTitle(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

UIImage *TGEmojiStatusPickerImage(id value) {
	return [value isKindOfClass:[UIImage class]] ? value : nil;
}
