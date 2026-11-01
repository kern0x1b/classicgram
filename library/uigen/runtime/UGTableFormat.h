#import <Foundation/Foundation.h>

NSString *UGTableFormatDate(long long timestamp, NSString *missing);
NSString *UGTableFormatRelative(long long timestamp, NSString *missing);
NSString *UGTableFormatRelativeAt(long long timestamp, long long now, NSString *missing);
