#import "TGPollComposerFields.h"
#import "TGPollOptionRow.h"

id TGPollComposerOptionModel(id row) {
	return row;
}

BOOL TGPollComposerCanRemove(id row) {
	return [row isKindOfClass:[TGPollOptionRow class]] && ((TGPollOptionRow *)row).text.length > 0;
}
