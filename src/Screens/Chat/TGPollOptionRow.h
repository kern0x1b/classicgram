#import <Foundation/Foundation.h>

@interface TGPollOptionRow : NSObject

@property (nonatomic, assign) NSInteger position;
@property (nonatomic, copy) NSString *text;
@property (nonatomic, copy) NSString *placeholder;
@property (nonatomic, assign) BOOL checked;
@property (nonatomic, assign) BOOL showsCheck;
@property (nonatomic, assign) BOOL plain;
@property (nonatomic, assign) BOOL canRemove;

@end
