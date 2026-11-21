#import <Foundation/Foundation.h>

@interface TGChatEventRowModel : NSObject

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *sectionTitle;
@property (nonatomic, assign) BOOL isFirst;
@property (nonatomic, assign) BOOL isSpam;
@property (nonatomic, assign) BOOL isEvent;
@property (nonatomic, assign) BOOL isPlainEvent;
@property (nonatomic, assign) BOOL isStatus;
@property (nonatomic, assign) BOOL isRetry;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *body;
@property (nonatomic, copy) NSString *date;
@property (nonatomic, copy) NSString *initials;
@property (nonatomic, assign) int64_t colourId;
@property (nonatomic, copy) NSString *statusText;
@property (nonatomic, assign) NSInteger height;
@property (nonatomic, strong) NSDictionary *event;
@property (nonatomic, strong) NSNumber *groupKey;
@property (nonatomic, assign) BOOL canReportNotSpam;

@end
