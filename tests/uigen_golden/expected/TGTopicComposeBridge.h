#import <Foundation/Foundation.h>
#import "TGTopicComposeContent.h"

@protocol TGTopicComposeItem <NSObject>

@property (nonatomic, readonly, strong) id colours;
@property (nonatomic, readonly, assign) NSInteger selectedIndex;

@end

@protocol TGTopicComposeBridge <NSObject>

- (TGTopicComposeContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)nameValue;
- (BOOL)canCreate;
- (void)create;
- (void)nameChanged:(NSString *)value;
- (void)changeItem:(id<TGTopicComposeItem>)item value:(NSInteger)value;

@end
