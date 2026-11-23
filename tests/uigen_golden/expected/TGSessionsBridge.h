#import <Foundation/Foundation.h>
#import "TGSessionsContent.h"

@protocol TGSessionsItem <NSObject>

@property (nonatomic, readonly, assign) BOOL confirmed;
@property (nonatomic, readonly, assign) long long identifier;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL unconfirmed;

@end

@protocol TGSessionsBridge <NSObject>

- (TGSessionsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)hasCurrent;
- (BOOL)hasOthers;
- (BOOL)isLoading;
- (BOOL)loadFailed;
- (BOOL)isLoaded;
- (NSString *)othersTitle;
- (NSString *)ttlTitle;
- (void)confirmTerminateAll;
- (void)scanLoginCode;
- (void)showTtlPicker;
- (void)terminateRowAt:(NSInteger)value;
- (void)selectItem:(id<TGSessionsItem>)item;

@end
