#import "TGImageStaging.h"

static dispatch_queue_t TGImageStagingQueue(void) {
	static dispatch_queue_t queue = NULL;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		queue = dispatch_queue_create("com.kern0x1b.telegram.imagestaging", NULL);
	});
	return queue;
}

void TGStageEncodedFile(TGStagingEncoder encode, NSString *path, void (^completion)(NSString *_Nullable path)) {
	TGStagingEncoder encoder = [encode copy];
	void (^done)(NSString *) = [completion copy];
	dispatch_async(TGImageStagingQueue(), ^{
		NSString *staged = nil;
		@autoreleasepool {
			NSData *data = encoder();
			// A nil or empty path has nowhere to write; completion then reports nil rather than raising.
			if (data.length && path.length && [data writeToFile:path atomically:YES])
				staged = path;
		}
		dispatch_async(dispatch_get_main_queue(), ^{ done(staged); });
	});
}
