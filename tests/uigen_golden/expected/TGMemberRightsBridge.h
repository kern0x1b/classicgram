#import <Foundation/Foundation.h>
#import "TGMemberRightsContent.h"

@protocol TGMemberRightsItem <NSObject>

@property (nonatomic, readonly, copy) NSString *key;
@property (nonatomic, readonly, assign) BOOL on;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGMemberRightsBridge <NSObject>

- (TGMemberRightsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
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
- (void)toggleItem:(id<TGMemberRightsItem>)item on:(BOOL)on;

@end
