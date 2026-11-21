#import <Foundation/Foundation.h>
#import "TGMemberRightsBridge.h"

@class NSDictionary;

@protocol TGMemberRightsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)setModel:(NSDictionary *)model on:(BOOL)on;
- (NSString *)screenTitle;
- (NSString *)rankFooter;
- (BOOL)showsRankSection;
- (NSString *)customTitle;
- (NSString *)rightsHeader;
- (NSString *)rightsFooter;
- (BOOL)isLoading;
- (BOOL)showsFailure;
- (BOOL)isEditable;
- (NSString *)durationText;
- (NSString *)durationFooter;
- (BOOL)showsDurationSection;
- (NSString *)transferFooter;
- (BOOL)showsTransferSection;
- (BOOL)showsDone;
- (BOOL)isSaveEnabled;
- (BOOL)isReadOnly;
- (void)chooseDuration;
- (void)save;
- (void)setCustomTitle:(NSString *)value;
- (void)transferOwnership;

@end

@interface TGMemberRightsListItem : NSObject <TGMemberRightsItem>

@property (nonatomic, copy) NSString *key;
@property (nonatomic, assign) BOOL on;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGMemberRightsListBridge : NSObject <TGMemberRightsBridge>

@property (nonatomic, weak) id<TGMemberRightsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
