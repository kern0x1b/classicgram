#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Forward)
- (void)showForwardOptions;
- (void)forwardWithCopy:(BOOL)asCopy removeCaptions:(BOOL)removeCaptions;
- (void)forwardChunks:(NSArray *)idChunks
			  atIndex:(NSUInteger)chunkIndex
			   toChat:(int64_t)toChatId
			   asCopy:(BOOL)asCopy
	   removeCaptions:(BOOL)removeCaptions
			   silent:(BOOL)silent
			forwarded:(NSUInteger)forwardedSoFar
		   completion:(void (^)(NSUInteger))completion;
- (void)reportForwardProblems:(NSArray *)problemTargets requestedPerTarget:(NSUInteger)requestedPerTarget;

@end
