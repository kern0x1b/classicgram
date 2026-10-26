#import "tg_flatten_variant_coverage_tests.h"
#import <stdio.h>
#include "TGVariantCoverage.inc"

TGTestOutcome TGFlattenVariantCoverageAddedVariantsAreNamed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	fprintf(stdout, "flatten never names %d of %d TDLib variants (list: build/generated/coverage/unmentioned.txt)\n",
			TG_VARIANT_UNMENTIONED_COUNT, TG_VARIANT_TOTAL);
	for (int index = 0; TGVariantAdded[index] != NULL; index++)
		fprintf(stderr, "added since the pin and never named in src/Wire/Flatten: %s\n", TGVariantAdded[index]);
	TGTestExpectTrue(&outcome, TG_VARIANT_ADDED_COUNT == 0,
			"a variant added to td_api.tl since the pin must be named in src/Wire/Flatten");

	return outcome;
}
