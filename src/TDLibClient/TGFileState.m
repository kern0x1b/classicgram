#import "TGFileState.h"
#import "TDLib.h"

@implementation TGFileState

+ (nullable instancetype)stateOfFile:(nullable TDFile *)file {
	if (!file)
		return nil;
	TGFileState *state = [TGFileState new];
	state->_fileId = file.identifier;
	state->_size = file.size > 0 ? file.size : file.expectedSize;
	state->_downloaded = file.local.downloadedSize;
	state->_complete = file.local.isDownloadingCompleted;
	state->_active = file.local.isDownloadingActive;
	state->_path = file.local.path ?: @"";
	return state;
}

- (BOOL)isEqualToFileState:(nullable TGFileState *)state {
	return state && state.fileId == _fileId && state.size == _size && state.downloaded == _downloaded &&
		state.complete == _complete && state.active == _active && [state.path isEqualToString:_path];
}

@end
