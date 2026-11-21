#import "TGTableScreenController.h"
#import "TGEmojiKeywordsBridge.h"

@interface TGEmojiKeywordsController : TGTableScreenController

@property (nonatomic, weak) id<TGEmojiKeywordsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGEmojiKeywordsBridge>)bridge;

@end
