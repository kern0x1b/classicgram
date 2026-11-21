#import <Foundation/Foundation.h>

@interface TGMediaRowModel : NSObject

@property (nonatomic, assign) long long messageId;
@property (nonatomic, copy) NSString *sectionTitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL isGrid;
@property (nonatomic, assign) BOOL isList;
@property (nonatomic, assign) BOOL hasDetails;
@property (nonatomic, assign) BOOL noDetails;
@property (nonatomic, strong) id rowData;

@end
