#import <Foundation/Foundation.h>

@class TDLanguagePackInfo;

@interface TGLanguagePackRowModel : NSObject

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, assign) BOOL checked;
@property (nonatomic, readonly, assign) BOOL removable;
@property (nonatomic, readonly, strong) TDLanguagePackInfo *language;

+ (instancetype)modelWithPack:(TDLanguagePackInfo *)pack current:(NSString *)current suggested:(NSString *)suggested;

@end
