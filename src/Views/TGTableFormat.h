#import <Foundation/Foundation.h>

NSString *TGTableFormatDate(long long timestamp, NSString *missing);
NSString *TGTableFormatRelative(long long timestamp, NSString *missing);
NSString *TGTableFormatRelativeAt(long long timestamp, long long now, NSString *missing);
