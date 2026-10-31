#import <stdint.h>

typedef enum {
    UGStyleKindNumber,
    UGStyleKindPercent,
    UGStyleKindAuto,
    UGStyleKindColour,
    UGStyleKindEnum,
    UGStyleKindOffset,
    UGStyleKindInsets,
    UGStyleKindImage
} UGStyleKind;

typedef struct {
    double width;
    double height;
} UGStyleOffset;

typedef struct {
    double top;
    double left;
    double bottom;
    double right;
} UGStyleInsets;

typedef union {
    double number;
    uint32_t colour;
    int enumeration;
    UGStyleOffset offset;
    UGStyleInsets insets;
    const char *image;
} UGStyleValue;

typedef struct {
    int prop;
    UGStyleKind kind;
    UGStyleValue value;
    int override;
} UGStyleEntry;

typedef struct {
    const UGStyleEntry *entries;
    unsigned int count;
} UGStyleVariant;
