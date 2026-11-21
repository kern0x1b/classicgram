#import <Foundation/Foundation.h>
#import "TGMessageInfoContent.h"

@protocol TGMessageInfoItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isAction;
@property (nonatomic, readonly, assign) BOOL isDestructive;
@property (nonatomic, readonly, assign) BOOL isDisclosure;
@property (nonatomic, readonly, assign) BOOL isRating;
@property (nonatomic, readonly, assign) BOOL isValue;
@property (nonatomic, readonly, copy) NSString *sectionTitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGMessageInfoBridge <NSObject>

- (TGMessageInfoContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)selectItem:(id<TGMessageInfoItem>)item;
- (void)changeItem:(id<TGMessageInfoItem>)item value:(NSInteger)value;

@end
