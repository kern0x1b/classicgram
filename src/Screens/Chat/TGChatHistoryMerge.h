#ifndef TG_CHAT_HISTORY_MERGE_H
#define TG_CHAT_HISTORY_MERGE_H

#import <Foundation/Foundation.h>

@class TGMessagePresentation;

NSArray<TGMessagePresentation *> *TGHistoryWithOlderPagePrepended(NSArray<TGMessagePresentation *> *existing,
	NSArray<TGMessagePresentation *> *incoming,
	long long anchorMessageId);

#endif
