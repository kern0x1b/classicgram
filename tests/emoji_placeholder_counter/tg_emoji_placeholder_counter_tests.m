#import "tg_emoji_placeholder_counter_tests.h"
#import "TGEmojiPlaceholder.h"
#import "UIKit.h"
#import <pthread.h>

enum {
	TGEmojiCounterThreadCount = 8,
	TGEmojiCounterBuildsPerThread = 4000
};

typedef struct {
	UIFont *font;
	NSDictionary *plain;
	NSUInteger builds;
} TGEmojiCounterThreadContext;

static void *TGEmojiCounterBuild(void *argument) {
	TGEmojiCounterThreadContext *context = (TGEmojiCounterThreadContext *)argument;
	@autoreleasepool {
		for (NSUInteger i = 0; i < TGEmojiCounterBuildsPerThread; i++) {
			if (TGEmojiPlaceholder(@"1f600", context->font, context->plain))
				context->builds++;
		}
	}
	return NULL;
}

TGTestOutcome TGEmojiPlaceholderCounterTestConcurrentBuildsAreCountedExactly(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSUInteger before = TGEmojiPlaceholdersBuilt();
	UIFont *font = [UIFont systemFontOfSize:16.0];
	NSDictionary *plain = @{ NSFontAttributeName : font,
		NSForegroundColorAttributeName : [UIColor blackColor] };

	pthread_t threads[TGEmojiCounterThreadCount];
	TGEmojiCounterThreadContext contexts[TGEmojiCounterThreadCount];
	for (NSUInteger i = 0; i < TGEmojiCounterThreadCount; i++) {
		contexts[i].font = font;
		contexts[i].plain = plain;
		contexts[i].builds = 0;
		pthread_create(&threads[i], NULL, TGEmojiCounterBuild, &contexts[i]);
	}
	for (NSUInteger i = 0; i < TGEmojiCounterThreadCount; i++)
		pthread_join(threads[i], NULL);

	NSUInteger built = 0;
	for (NSUInteger i = 0; i < TGEmojiCounterThreadCount; i++)
		built += contexts[i].builds;
	NSUInteger counted = TGEmojiPlaceholdersBuilt() - before;
	NSUInteger expected = TGEmojiCounterThreadCount * TGEmojiCounterBuildsPerThread;

	fprintf(stdout, "PERF-EMOJI placeholder counter threads=%u each=%u built=%lu counted=%lu\n",
		(unsigned)TGEmojiCounterThreadCount, (unsigned)TGEmojiCounterBuildsPerThread,
		(unsigned long)built, (unsigned long)counted);

	TGTestExpectEqualLongLong(&outcome, built, expected,
		"every concurrent call produces a placeholder");
	TGTestExpectEqualLongLong(&outcome, counted, expected,
		"the counter records the exact number of concurrent placeholder builds");
	return outcome;
}
