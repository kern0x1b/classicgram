#import <Foundation/Foundation.h>
#import "TGTextSizeContent.h"

@protocol TGTextSizeItem <NSObject>

@property (nonatomic, readonly, assign) BOOL checked;
@property (nonatomic, readonly, copy) NSString *rowId;
@property (nonatomic, readonly, assign) NSInteger step;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGTextSizeBridge <NSObject>

- (TGTextSizeContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)selectItem:(id<TGTextSizeItem>)item;

@end
