#import <Foundation/Foundation.h>
#import "TGCountryPickerContent.h"

@protocol TGCountryPickerItem <NSObject>

@property (nonatomic, readonly, copy) NSString *code;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL reservesIndex;
@property (nonatomic, readonly, copy) NSString *sectionTitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGCountryPickerBridge <NSObject>

- (TGCountryPickerContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSArray *)indexTitles;
- (void)applyQuery:(NSString *)value;
- (void)cancelPressed;
- (void)selectItem:(id<TGCountryPickerItem>)item;

@end
