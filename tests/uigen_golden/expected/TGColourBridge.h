#import <Foundation/Foundation.h>
#import "TGColourContent.h"

@protocol TGColourItem <NSObject>

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) NSInteger rgb;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGColourBridge <NSObject>

- (TGColourContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)profileFooter;
- (NSString *)screenTitle;
- (void)selectItem:(id<TGColourItem>)item;

@end
