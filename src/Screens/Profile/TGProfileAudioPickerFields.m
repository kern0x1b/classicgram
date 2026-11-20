#import "TGProfileAudioPickerFields.h"
#import "TGStrings.h"

NSString *TGProfileAudioPickerTitle(id title) {
	return [title isKindOfClass:[NSString class]] ? title : @"";
}

NSString *TGProfileAudioPickerSubtitle(id subtitle, id downloading) {
	if ([downloading boolValue])
		return TGStr_DownloadList_DownloadingHeader();
	return [subtitle isKindOfClass:[NSString class]] ? subtitle : @"";
}
