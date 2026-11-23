#import <Foundation/Foundation.h>

@interface TGChatLinksContent : NSObject

@property (nonatomic, assign) BOOL isLoading;
@property (nonatomic, copy) NSArray *linkRows;
@property (nonatomic, assign) BOOL loadFailed;

@end
