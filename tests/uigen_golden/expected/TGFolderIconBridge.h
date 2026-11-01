#import <Foundation/Foundation.h>
#import "TGFolderIconContent.h"

@protocol TGFolderIconItem <NSObject>

@property (nonatomic, readonly, copy) NSString *iconId;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGFolderIconBridge <NSObject>

- (TGFolderIconContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;

@end
