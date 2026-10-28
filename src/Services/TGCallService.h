#import <Foundation/Foundation.h>

@class TDError;
@class TGGroupCallInfo;
@class TGCallHistoryItem;

@interface TGCallService : NSObject

+ (void)clearCallHistoryForEveryone:(BOOL)forEveryone
						 completion:(void (^)(TDError *error))completion;

+ (void)callHistoryOnlyMissed:(BOOL)onlyMissed
					   offset:(NSString *)offset
						limit:(NSInteger)limit
				   completion:(void (^)(NSArray<TGCallHistoryItem *> *items, NSString *nextOffset, TDError *error))completion;

+ (void)rateCallId:(int32_t)callId
			rating:(NSInteger)rating
		   comment:(NSString *)comment
		  problems:(NSArray *)problems
		completion:(void (^)(TDError *error))completion;

+ (void)sendCallDebugInformation:(NSString *)information
					   forCallId:(int32_t)callId
					  completion:(void (^)(TDError *error))completion;

+ (void)groupCallInfo:(int32_t)groupCallId
		   completion:(void (^)(TGGroupCallInfo *info, TDError *error))completion;

@end
