#import <Foundation/Foundation.h>
#import "TGBotSearchContent.h"

@protocol TGBotSearchItem <NSObject>

@property (nonatomic, readonly, copy) NSString *rowId;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGBotSearchBridge <NSObject>

- (TGBotSearchContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)setQuery:(NSString *)value;
- (void)selectItem:(id<TGBotSearchItem>)item;

@end
