#import <Foundation/Foundation.h>

@interface TGMentionSuggestionRow : NSObject

@property (nonatomic, strong) id candidate;

@end

NSString *TGMentionSuggestionTitle(TGMentionSuggestionRow *row);
NSString *TGMentionSuggestionSubtitle(TGMentionSuggestionRow *row);
