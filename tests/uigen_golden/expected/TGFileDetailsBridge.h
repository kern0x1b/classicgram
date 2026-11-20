#import <Foundation/Foundation.h>
#import "TGFileDetailsContent.h"

@protocol TGFileDetailsItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isDisclosure;
@property (nonatomic, readonly, assign) BOOL isLink;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGFileDetailsBridge <NSObject>

- (TGFileDetailsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)isBusy;
- (NSString *)fileTitle;
- (void)selectItem:(id<TGFileDetailsItem>)item;

@end
