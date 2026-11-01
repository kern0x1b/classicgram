#import <Foundation/Foundation.h>
#import "TYPickShelfContent.h"

@protocol TYPickShelfItem <NSObject>

@property (nonatomic, readonly, copy) NSString *shelfId;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TYPickShelfBridge <NSObject>

- (TYPickShelfContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;

@end
