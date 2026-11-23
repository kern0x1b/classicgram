#import <Foundation/Foundation.h>
#import "TGProfileAudioPickerBridge.h"

@class NSDictionary;

@protocol TGProfileAudioPickerListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (NSString *)pickerFooter;

@end

@interface TGProfileAudioPickerListItem : NSObject <TGProfileAudioPickerItem>

@property (nonatomic, assign) long long position;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGProfileAudioPickerListBridge : NSObject <TGProfileAudioPickerBridge>

@property (nonatomic, weak) id<TGProfileAudioPickerListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
