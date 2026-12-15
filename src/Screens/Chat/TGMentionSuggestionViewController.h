#import "TGMentionSuggestionController.h"

@interface TGMentionSuggestionViewController : TGMentionSuggestionController

@property (nonatomic, copy) void (^onCandidatePicked)(id candidate);
@property (nonatomic, copy) void (^onVisibilityChanged)(BOOL visible);

- (CGFloat)heightForCandidateCount:(NSUInteger)count;
- (void)showCandidates:(NSArray *)candidates;
- (void)clear;

@end
