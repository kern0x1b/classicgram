#import <Foundation/Foundation.h>
#import "TGGroupCallBridge.h"

@class TGGroupCallSpeaker;

@protocol TGGroupCallListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (NSString *)callTitle;
- (NSString *)callStatus;
- (BOOL)callIsLive;
- (NSString *)speakersFooter;

@end

@interface TGGroupCallListItem : NSObject <TGGroupCallItem>

@property (nonatomic, strong) id image;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) long long senderId;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, strong) TGGroupCallSpeaker *model;

@end

@interface TGGroupCallListBridge : NSObject <TGGroupCallBridge>

@property (nonatomic, weak) id<TGGroupCallListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
