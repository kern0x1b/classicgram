#import "tg_image_staging_tests.h"
#import "../../src/Media/TGImageStaging.h"

#import <Foundation/Foundation.h>

static NSString *TGImageStagingScratchPath(NSString *name) {
	return [NSTemporaryDirectory() stringByAppendingPathComponent:
		[NSString stringWithFormat:@"tg-staging-%d-%@", getpid(), name]];
}

static void TGImageStagingWait(BOOL (^done)(void)) {
	NSDate *limit = [NSDate dateWithTimeIntervalSinceNow:2.0];
	while (!done() && [limit timeIntervalSinceNow] > 0)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
}

TGTestOutcome TGImageStagingTestEncodesAndWritesOffTheMainThread(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *path = TGImageStagingScratchPath(@"one");
	NSData *bytes = [@"encoded" dataUsingEncoding:NSUTF8StringEncoding];
	__block BOOL encodedOnMain = YES;
	__block BOOL completedOnMain = NO;
	__block BOOL completed = NO;
	__block NSString *staged = nil;

	TGStageEncodedFile(^NSData * {
		encodedOnMain = [NSThread isMainThread];
		return bytes;
	}, path, ^(NSString *result) {
		completedOnMain = [NSThread isMainThread];
		staged = result;
		completed = YES;
	});

	TGTestExpectTrue(&outcome, !completed, "staging returns before the work is done");
	TGImageStagingWait(^BOOL { return completed; });
	TGTestExpectTrue(&outcome, completed, "the completion runs");
	TGTestExpectTrue(&outcome, !encodedOnMain, "the image is encoded off the main thread");
	TGTestExpectTrue(&outcome, completedOnMain, "the completion is delivered on the main thread");
	TGTestExpectTrue(&outcome, [staged isEqualToString:path], "the completion names the staged file");
	TGTestExpectTrue(&outcome, [[NSData dataWithContentsOfFile:path] isEqualToData:bytes],
		"the staged file holds the encoded bytes");
	[[NSFileManager defaultManager] removeItemAtPath:path error:NULL];

	return outcome;
}

TGTestOutcome TGImageStagingTestFailedEncodeReportsNoPath(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *path = TGImageStagingScratchPath(@"none");
	__block BOOL completed = NO;
	__block NSString *staged = @"unset";

	TGStageEncodedFile(^NSData * { return nil; }, path, ^(NSString *result) {
		staged = result;
		completed = YES;
	});

	TGImageStagingWait(^BOOL { return completed; });
	TGTestExpectTrue(&outcome, completed, "a failed encode still completes");
	TGTestExpectTrue(&outcome, staged == nil, "and reports no path");
	TGTestExpectTrue(&outcome, ![[NSFileManager defaultManager] fileExistsAtPath:path], "and leaves no file");

	return outcome;
}

TGTestOutcome TGImageStagingTestCompletionsKeepRequestOrder(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSMutableArray *order = [NSMutableArray array];

	for (NSInteger index = 0; index < 3; index++) {
		NSString *path = TGImageStagingScratchPath([NSString stringWithFormat:@"order-%d", (int)index]);
		TGStageEncodedFile(^NSData * {
			[NSThread sleepForTimeInterval:(index == 0) ? 0.05 : 0.0];
			return [@"x" dataUsingEncoding:NSUTF8StringEncoding];
		}, path, ^(NSString *result) {
			[order addObject:@(index)];
			[[NSFileManager defaultManager] removeItemAtPath:result error:NULL];
		});
	}

	TGImageStagingWait(^BOOL { return order.count == 3; });
	NSArray *requested = @[ @0, @1, @2 ];
	TGTestExpectTrue(&outcome, [order isEqualToArray:requested],
		"a slow first photo is still delivered before the later ones");

	return outcome;
}
