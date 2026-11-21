#import <Foundation/Foundation.h>
#import "TGProfileAudioBridge.h"

@class TDAudio;

@protocol TGProfileAudioListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (NSString *)songsFooter;
- (void)addTapped;
- (void)moveSongFrom:(NSInteger)from to:(NSInteger)to;
- (void)removeSongAt:(NSInteger)value;

@end

@interface TGProfileAudioListItem : NSObject <TGProfileAudioItem>

@property (nonatomic, assign) long long identifier;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TDAudio *model;

@end

@interface TGProfileAudioListBridge : NSObject <TGProfileAudioBridge>

@property (nonatomic, weak) id<TGProfileAudioListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
