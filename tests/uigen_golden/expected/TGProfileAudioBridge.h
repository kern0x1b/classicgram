#import <Foundation/Foundation.h>
#import "TGProfileAudioContent.h"

@protocol TGProfileAudioItem <NSObject>

@property (nonatomic, readonly, assign) long long identifier;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGProfileAudioBridge <NSObject>

- (TGProfileAudioContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)songsFooter;
- (void)addTapped;
- (void)moveSongFrom:(NSInteger)from to:(NSInteger)to;
- (void)removeSongAt:(NSInteger)value;

@end
