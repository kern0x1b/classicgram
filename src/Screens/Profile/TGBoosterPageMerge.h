#ifndef TG_BOOSTER_PAGE_MERGE_H
#define TG_BOOSTER_PAGE_MERGE_H

#import <Foundation/Foundation.h>

@class TGBoost;

NSArray<TGBoost *> *TGBoostersWithPageAppended(NSArray<TGBoost *> *existing, NSArray<TGBoost *> *page);

#endif
