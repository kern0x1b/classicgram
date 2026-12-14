#import "TGGifPickerViewController.h"
#import "TGIcons.h"
#import "TGNotificationCatalog.h"
#import "TGLocalization.h"
#import "TGStrings.h"

#import <AVFoundation/AVFoundation.h>

#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TDLib.h"
#import "TGFileDownloadService.h"
#import "TGStickerCatalogService.h"
#import "TGFriendlyError.h"
#import "TGGifDerivation.h"
#import "TGLazyFramework.h"
#import "TGStickerThumbnailCache.h"
#import "TGStickerDerivation.h"
#import "TDLib.h"
#import "TGTheme.h"
#import "TGEmptyStateView.h"

static const CGFloat kGifCategoryStripHeight = 38.0f;
static const CGFloat kGifGridSpacing = 3.0f;
static const CGFloat kGifColumnWidthTarget = 150.0f;
static const NSTimeInterval kGifSearchDelay = 0.4;
static const CGFloat kGifWindowMargin = 220.0f;

static TDAnimation *TGGifAnimationOf(id gif) {
	return [gif isKindOfClass:TDInlineQueryResultAnimation.class] ? ((TDInlineQueryResultAnimation *)gif).animation : gif;
}

static NSArray *TGGifPlayableResults(TDInlineQueryResults *answer) {
	NSMutableArray *results = [NSMutableArray array];
	for (TDInlineQueryResult *item in answer.results) {
		if (![item isKindOfClass:TDInlineQueryResultAnimation.class])
			continue;
		TDInlineQueryResultAnimation *result = (TDInlineQueryResultAnimation *)item;
		if (result.animation.animation)
			[results addObject:result];
	}
	return results;
}

@interface TGGifTile : UIControl

@property (nonatomic, strong) UIImageView *imageView;
@property (nonatomic, strong) UILabel *badge;
@property (nonatomic, strong) id gif;
@property (nonatomic, strong, nullable) NSNumber *inlineQueryId;
@property (nonatomic, strong) id imageToken;

@end

@implementation TGGifTile

- (id)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (self != nil) {
		self.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.06f];
		self.clipsToBounds = YES;
		self.exclusiveTouch = YES;
		self.layer.cornerRadius = 3.0f;

		_imageView = [[UIImageView alloc] initWithFrame:self.bounds];
		_imageView.contentMode = UIViewContentModeScaleAspectFill;
		_imageView.clipsToBounds = YES;
		_imageView.userInteractionEnabled = NO;
		[self addSubview:_imageView];

		_badge = [[UILabel alloc] initWithFrame:CGRectZero];
		_badge.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.45f];
		_badge.textColor = [UIColor whiteColor];
		_badge.font = [UIFont boldSystemFontOfSize:9];
		_badge.textAlignment = NSTextAlignmentCenter;
		_badge.text = TGStr_Message_Animation();
		_badge.layer.cornerRadius = 2.0f;
		_badge.clipsToBounds = YES;
		_badge.userInteractionEnabled = NO;
		[self addSubview:_badge];
	}
	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	_imageView.frame = self.bounds;
	_badge.frame = CGRectMake(4, self.bounds.size.height - 17, 26, 13);
}

- (void)setHighlighted:(BOOL)highlighted {
	[super setHighlighted:highlighted];
	_imageView.alpha = highlighted ? 0.55f : 1.0f;
}

@end

@interface TGGifPickerViewController () <UIScrollViewDelegate, UISearchBarDelegate>

@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) UIScrollView *categoryStrip;
@property (nonatomic, strong) UISegmentedControl *scopeControl;
@property (nonatomic, strong) UIScrollView *grid;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) TGEmptyStateView *statusLabel;

@property (nonatomic, strong) NSMutableArray *gifs;
@property (nonatomic, strong) NSMutableArray *gifQueryIds;
@property (nonatomic, strong) NSMutableArray *frames;
@property (nonatomic, strong) NSMutableDictionary *tiles;
@property (nonatomic, strong) NSArray *categories;
@property (nonatomic, strong) NSMutableSet *savedFileIds;

@property (nonatomic, copy) NSString *query;
@property (nonatomic, copy) NSString *nextOffset;
@property (nonatomic, assign) NSInteger generation;
@property (nonatomic, assign) BOOL loadingMore;
@property (nonatomic, assign) BOOL loadMoreFailed;
@property (nonatomic, strong) UIView *retryRow;
@property (nonatomic, strong) UILabel *retryLabel;
@property (nonatomic, strong) UIButton *retryButton;
@property (nonatomic, assign) CGFloat laidOutWidth;
@property (nonatomic, strong) id menuGif;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, strong) id keyboardWillShowObserverToken;
@property (nonatomic, strong) id keyboardWillHideObserverToken;
@property (nonatomic, strong) id savedAnimationsObserverToken;
@property (nonatomic, assign) BOOL finishing;

@end

@implementation TGGifPickerViewController

- (id)init {
	self = [super init];
	if (self != nil) {
		_gifs = [[NSMutableArray alloc] init];
		_gifQueryIds = [[NSMutableArray alloc] init];
		_frames = [[NSMutableArray alloc] init];
		_tiles = [[NSMutableDictionary alloc] init];
		_savedFileIds = [[NSMutableSet alloc] init];
		_query = @"";
		_nextOffset = @"";
		self.title = TGStr_WebSearch_GIFs();
	}
	return self;
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	if (self.keyboardWillShowObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.keyboardWillShowObserverToken];
	if (self.keyboardWillHideObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.keyboardWillHideObserverToken];
	if (self.savedAnimationsObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.savedAnimationsObserverToken];
	for (TGGifTile *tile in self.tiles.allValues)
		[TGStickerThumbnailCache cancelRequest:tile.imageToken];
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.view.backgroundColor = [[TGTheme shared] listBackgroundColour];

	CGFloat width = self.view.bounds.size.width;

	self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectMake(0, 0, width, 44)];
	self.searchBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	self.searchBar.placeholder = TGStr_Gif_Search();
	self.searchBar.delegate = self;
	[self.view addSubview:self.searchBar];

	self.categoryStrip = [[UIScrollView alloc] initWithFrame:
			CGRectMake(0, 44, width, kGifCategoryStripHeight)];
	self.categoryStrip.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	self.categoryStrip.showsHorizontalScrollIndicator = NO;
	self.categoryStrip.backgroundColor = [UIColor clearColor];
	[self.view addSubview:self.categoryStrip];

	self.scopeControl = [[UISegmentedControl alloc] initWithItems:
			[NSArray arrayWithObjects:
				TGStr_PeerInfo_SavedMessagesTabTitle(),
				TGStr_Stickers_Trending(), nil]];
	self.scopeControl.segmentedControlStyle = UISegmentedControlStyleBar;
	self.scopeControl.selectedSegmentIndex = 0;
	[self.scopeControl addTarget:self action:@selector(scopeChanged)
				forControlEvents:UIControlEventValueChanged];
	self.navigationItem.titleView = self.scopeControl;

	self.grid = [[UIScrollView alloc] initWithFrame:CGRectZero];
	self.grid.autoresizingMask = UIViewAutoresizingFlexibleWidth |
		UIViewAutoresizingFlexibleHeight;
	self.grid.delegate = self;
	self.grid.alwaysBounceVertical = YES;
	self.grid.backgroundColor = [UIColor clearColor];
	[self.view addSubview:self.grid];

	self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:
			UIActivityIndicatorViewStyleGray];
	self.spinner.hidesWhenStopped = YES;
	[self.view addSubview:self.spinner];

	self.statusLabel = [[TGEmptyStateView alloc] initWithFrame:CGRectZero];
	self.statusLabel.hidden = YES;
	[self.view addSubview:self.statusLabel];

	self.retryRow = [[UIView alloc] initWithFrame:CGRectZero];
	self.retryRow.hidden = YES;
	self.retryLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	self.retryLabel.backgroundColor = [UIColor clearColor];
	self.retryLabel.font = [UIFont systemFontOfSize:15.0f];
	self.retryLabel.textColor = [[TGTheme shared] secondaryTextColour];
	self.retryLabel.textAlignment = NSTextAlignmentCenter;
	self.retryLabel.numberOfLines = 0;
	[self.retryRow addSubview:self.retryLabel];
	self.retryButton = [UIButton buttonWithType:UIButtonTypeCustom];
	self.retryButton.titleLabel.font = [UIFont boldSystemFontOfSize:15.0f];
	[self.retryButton setTitle:TGStr_Common_Retry() forState:UIControlStateNormal];
	[self.retryButton setTitleColor:[[TGTheme shared] accentColour] forState:UIControlStateNormal];
	[self.retryButton addTarget:self action:@selector(retryLoadMoreTapped) forControlEvents:UIControlEventTouchUpInside];
	[self.retryRow addSubview:self.retryButton];
	[self.grid addSubview:self.retryRow];

	self.navigationItem.leftBarButtonItem = [TGIcons headerBarButtonItemWithTitle:TGStr_Common_Cancel() bold:NO
									   target:self
									   action:@selector(cancel)];
	self.navigationItem.rightBarButtonItem = [TGIcons headerBarButtonItemWithTitle:TGStr_Message_Video() bold:NO
									   target:self
									   action:@selector(pickFromLibrary)];

	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	__weak typeof(self) weakSelf = self;
	self.keyboardWillShowObserverToken = [TGKeyboardWillShow observe:^(TGKeyboardWillShowPayload *payload) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf keyboardWillShow:payload];
	}];
	self.keyboardWillHideObserverToken = [TGKeyboardWillHide observe:^(TGKeyboardWillHidePayload *payload) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf keyboardWillHide:payload];
	}];
	self.savedAnimationsObserverToken = [TGSavedAnimationsDidChange observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (strongSelf.query.length == 0 && strongSelf.scopeControl.selectedSegmentIndex == 0)
			[strongSelf reloadSaved];
	}];
	[self loadCategories];
	[self reloadSaved];
}

- (void)keyboardWillShow:(TGKeyboardWillShowPayload *)payload {
	CGRect frame = payload.frame;
	CGFloat side = MIN(frame.size.width, frame.size.height);
	[self applyKeyboardOverlap:MAX(0.0f, side - (self.view.bounds.size.height - CGRectGetMaxY(self.grid.frame)))];
}

- (void)keyboardWillHide:(TGKeyboardWillHidePayload *)payload {
	(void)payload;
	[self applyKeyboardOverlap:0.0f];
}

- (void)applyKeyboardOverlap:(CGFloat)overlap {
	UIEdgeInsets insets = self.grid.contentInset;
	insets.bottom = overlap;
	self.grid.contentInset = insets;
	self.grid.scrollIndicatorInsets = insets;
	[self updateVisibleTiles];
}

- (void)viewWillLayoutSubviews {
	[super viewWillLayoutSubviews];
	CGRect bounds = self.view.bounds;
	CGFloat top = 44 + (self.categories.count > 0 ? kGifCategoryStripHeight : 0);
	self.categoryStrip.hidden = (self.categories.count == 0);
	self.grid.frame = CGRectMake(0, top, bounds.size.width, bounds.size.height - top);
	self.spinner.center = CGPointMake(CGRectGetMidX(bounds),
		top + (bounds.size.height - top) / 2.0f);
	self.statusLabel.frame = CGRectMake(0, top, bounds.size.width, bounds.size.height - top);
	if (fabs(self.laidOutWidth - bounds.size.width) > 0.5f) {
		self.laidOutWidth = bounds.size.width;
		[self relayout];
	}
}

#pragma mark - the emoji category strip

- (void)loadCategories {
	__weak TGGifPickerViewController *weakSelf = self;
	[TGStickerCatalogService defaultEmojiCategoriesWithCompletion:^(TDEmojiCategories *result, TDError *error) {
		TGGifPickerViewController *strongSelf = weakSelf;
		if (!strongSelf || error != nil || result.categories.count == 0)
			return;
		strongSelf.categories = result.categories;
		[strongSelf rebuildCategoryStrip];
		[strongSelf.view setNeedsLayout];
	}];
}

- (void)rebuildCategoryStrip {
	for (UIView *view in [self.categoryStrip.subviews copy])
		[view removeFromSuperview];

	CGFloat x = 8.0f;
	NSInteger index = 0;
	for (TDEmojiCategory *category in self.categories) {
		NSArray *emojis = TGStickerEmojiCategoryEmojis(category);
		NSString *glyph = [emojis firstObject];
		if (![glyph isKindOfClass:[NSString class]] || glyph.length == 0)
			continue;
		UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
		button.frame = CGRectMake(x, 3, 32, kGifCategoryStripHeight - 6);
		button.titleLabel.font = [UIFont systemFontOfSize:22];
		[button setTitle:glyph forState:UIControlStateNormal];
		button.tag = index;
		[button addTarget:self action:@selector(categoryTapped:)
			forControlEvents:UIControlEventTouchUpInside];
		[self.categoryStrip addSubview:button];
		x += 34.0f;
		index++;
	}
	self.categoryStrip.contentSize = CGSizeMake(x + 8.0f, kGifCategoryStripHeight);
}

- (void)categoryTapped:(UIButton *)button {
	NSInteger index = button.tag;
	if (index < 0 || index >= (NSInteger)self.categories.count)
		return;
	NSArray *emojis = TGStickerEmojiCategoryEmojis(self.categories[index]);
	NSString *joined = [emojis componentsJoinedByString:@""];
	if (joined.length == 0)
		return;
	self.searchBar.text = joined;
	[self.searchBar resignFirstResponder];
	[self runSearch:joined];
}

#pragma mark - loading

- (void)scopeChanged {
	if (self.query.length > 0) {
		self.searchBar.text = @"";
		[self.searchBar resignFirstResponder];
		self.query = @"";
	}
	if (self.scopeControl.selectedSegmentIndex == 0)
		[self reloadSaved];
	else
		[self reloadTrending];
}

- (void)beginLoad {
	self.generation++;
	self.loadingMore = NO;
	self.loadMoreFailed = NO;
	self.nextOffset = @"";
	[self.gifs removeAllObjects];
	[self.gifQueryIds removeAllObjects];
	[self relayout];
	self.grid.contentOffset = CGPointZero;
	self.statusLabel.hidden = YES;
	[self.spinner startAnimating];
}

- (void)appendItems:(NSArray *)items queryId:(NSNumber *)queryId {
	for (id item in items) {
		[self.gifs addObject:item];
		[self.gifQueryIds addObject:queryId ?: NSNull.null];
	}
}

- (void)finishLoadWithItems:(NSArray *)items
					queryId:(NSNumber *)queryId
				 nextOffset:(NSString *)nextOffset
				 generation:(NSInteger)generation
					  empty:(NSString *)emptyText {
	if (generation != self.generation)
		return;
	[self.spinner stopAnimating];
	self.nextOffset = nextOffset;
	[self appendItems:items queryId:queryId];
	[self relayout];
	self.statusLabel.bodyLabel.text = emptyText;
	self.statusLabel.hidden = (self.gifs.count > 0);
}

- (void)reloadSaved {
	[self beginLoad];
	NSInteger generation = self.generation;
	__weak TGGifPickerViewController *weakSelf = self;
	[TGStickerCatalogService savedAnimationsWithCompletion:^(TDAnimations *answer, TDError *error) {
		TGGifPickerViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[strongSelf finishLoadWithItems:@[] queryId:nil nextOffset:@"" generation:generation empty:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
			return;
		}
		NSMutableArray *animations = [NSMutableArray array];
		for (TDAnimation *animation in answer.animations) {
			if (animation.animation)
				[animations addObject:animation];
		}
		[strongSelf.savedFileIds removeAllObjects];
		for (TDAnimation *animation in animations)
			[strongSelf.savedFileIds addObject:@(animation.animation.identifier)];
		[strongSelf finishLoadWithItems:animations queryId:nil nextOffset:@"" generation:generation
								  empty:TGStr_GifPicker_NoSavedGifsYet()];
	}];
}

- (void)reloadTrending {
	[self beginLoad];
	NSInteger generation = self.generation;
	__weak TGGifPickerViewController *weakSelf = self;
	[TGStickerCatalogService searchGifsWithQuery:@"" offset:@"" completion:^(TDInlineQueryResults *answer, TDError *error) {
		TGGifPickerViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[strongSelf finishLoadWithItems:@[] queryId:nil nextOffset:@"" generation:generation empty:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
			return;
		}
		[strongSelf finishLoadWithItems:TGGifPlayableResults(answer) queryId:@(answer.inlineQueryId) nextOffset:answer.nextOffset generation:generation
								  empty:TGStr_GifPicker_TrendingGifsNotAvailable()];
	}];
}

- (void)runSearch:(NSString *)query {
	self.query = query;
	if (self.query.length == 0) {
		[self scopeChanged];
		return;
	}
	[self beginLoad];
	NSInteger generation = self.generation;
	__weak TGGifPickerViewController *weakSelf = self;
	[TGStickerCatalogService searchGifsWithQuery:self.query offset:@"" completion:^(TDInlineQueryResults *answer, TDError *error) {
		TGGifPickerViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[strongSelf finishLoadWithItems:@[] queryId:nil nextOffset:@"" generation:generation empty:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
			return;
		}
		[strongSelf finishLoadWithItems:TGGifPlayableResults(answer) queryId:@(answer.inlineQueryId) nextOffset:answer.nextOffset generation:generation
								  empty:TGStr_Gif_NoGifsFound()];
	}];
}

- (void)loadNextPage {
	if (self.loadingMore || self.loadMoreFailed || self.nextOffset.length == 0)
		return;
	self.loadingMore = YES;
	NSInteger generation = self.generation;
	NSString *offset = self.nextOffset;
	__weak TGGifPickerViewController *weakSelf = self;
	[TGStickerCatalogService searchGifsWithQuery:self.query offset:offset completion:^(TDInlineQueryResults *answer, TDError *error) {
		TGGifPickerViewController *strongSelf = weakSelf;
		if (!strongSelf || generation != strongSelf.generation)
			return;
		if (error != nil) {
			strongSelf.loadingMore = NO;
			strongSelf.loadMoreFailed = YES;
			strongSelf.retryLabel.text = TGFriendlyErrorText(error.message, TGStr_Login_UnknownError());
			[strongSelf relayout];
			return;
		}
		strongSelf.loadingMore = NO;
		strongSelf.loadMoreFailed = NO;
		strongSelf.nextOffset = [answer.nextOffset isEqualToString:offset] ? @"" : answer.nextOffset;
		[strongSelf appendItems:TGGifPlayableResults(answer) queryId:@(answer.inlineQueryId)];
		[strongSelf relayout];
	}];
}

#pragma mark - the masonry

- (void)relayout {
	CGFloat width = self.grid.bounds.size.width;
	if (width < 1.0f)
		width = self.view.bounds.size.width;
	if (width < 1.0f)
		return;

	NSInteger columns = (NSInteger)floor(width / kGifColumnWidthTarget);
	if (columns < 2)
		columns = 2;
	CGFloat columnWidth = floor((width - kGifGridSpacing * (columns + 1)) / columns);

	CGFloat *columnY = (CGFloat *)malloc(sizeof(CGFloat) * (size_t)columns);
	for (NSInteger i = 0; i < columns; i++)
		columnY[i] = kGifGridSpacing;

	[self.frames removeAllObjects];
	for (id gif in self.gifs) {
		TDAnimation *animation = TGGifAnimationOf(gif);
		CGFloat w = animation.width;
		CGFloat h = animation.height;
		CGFloat ratio = (w > 0 && h > 0) ? (h / w) : 0.75f;
		if (ratio < 0.4f)
			ratio = 0.4f;
		if (ratio > 1.6f)
			ratio = 1.6f;
		CGFloat tileHeight = floor(columnWidth * ratio);

		NSInteger shortest = 0;
		for (NSInteger i = 1; i < columns; i++)
			if (columnY[i] < columnY[shortest])
				shortest = i;

		CGFloat x = kGifGridSpacing + shortest * (columnWidth + kGifGridSpacing);
		CGRect frame = CGRectMake(x, columnY[shortest], columnWidth, tileHeight);
		columnY[shortest] += tileHeight + kGifGridSpacing;
		[self.frames addObject:[NSValue valueWithCGRect:frame]];
	}

	CGFloat tallest = 0;
	for (NSInteger i = 0; i < columns; i++)
		if (columnY[i] > tallest)
			tallest = columnY[i];
	free(columnY);

	if (self.loadMoreFailed) {
		CGFloat rowHeight = 72.0f;
		self.retryRow.hidden = NO;
		self.retryRow.frame = CGRectMake(0, tallest, width, rowHeight);
		self.retryLabel.frame = CGRectMake(kGifGridSpacing, 6.0f, width - 2 * kGifGridSpacing, 36.0f);
		CGSize buttonSize = [self.retryButton sizeThatFits:CGSizeMake(width, rowHeight)];
		self.retryButton.frame = CGRectMake(floor((width - buttonSize.width) / 2.0f), 40.0f, buttonSize.width, buttonSize.height);
		tallest += rowHeight;
	} else {
		self.retryRow.hidden = YES;
	}

	self.grid.contentSize = CGSizeMake(width, tallest);
	[self updateVisibleTiles];
}

- (void)retryLoadMoreTapped {
	self.loadMoreFailed = NO;
	[self loadNextPage];
}

- (void)updateVisibleTiles {
	CGRect visible = CGRectInset(CGRectMake(0, self.grid.contentOffset.y,
									 self.grid.bounds.size.width, self.grid.bounds.size.height),
		0, -kGifWindowMargin);

	NSMutableSet *wanted = [NSMutableSet set];
	for (NSInteger i = 0; i < self.frames.count; i++) {
		CGRect frame = [self.frames[i] CGRectValue];
		if (CGRectIntersectsRect(frame, visible))
			[wanted addObject:@(i)];
	}

	for (NSNumber *key in [self.tiles.allKeys copy]) {
		if ([wanted containsObject:key])
			continue;
		TGGifTile *tile = self.tiles[key];
		[TGStickerThumbnailCache cancelRequest:tile.imageToken];
		tile.imageToken = nil;
		[tile removeFromSuperview];
		[self.tiles removeObjectForKey:key];
	}

	for (NSNumber *key in wanted) {
		NSInteger index = [key unsignedIntegerValue];
		CGRect frame = [self.frames[index] CGRectValue];
		TGGifTile *tile = self.tiles[key];
		if (tile == nil) {
			tile = [[TGGifTile alloc] initWithFrame:frame];
			tile.gif = self.gifs[index];
			id queryId = self.gifQueryIds[index];
			tile.inlineQueryId = [queryId isKindOfClass:NSNumber.class] ? queryId : nil;
			tile.tag = (NSInteger)index;
			[tile addTarget:self action:@selector(tileTapped:)
				forControlEvents:UIControlEventTouchUpInside];
			UILongPressGestureRecognizer *hold = [[UILongPressGestureRecognizer alloc]
				initWithTarget:self
						action:@selector(tileHeld:)];
			hold.minimumPressDuration = 0.4;
			[tile addGestureRecognizer:hold];
			[self.grid addSubview:tile];
			self.tiles[key] = tile;
			[self loadThumbnailForTile:tile];
		} else {
			tile.frame = frame;
		}
	}
}

- (void)loadThumbnailForTile:(TGGifTile *)tile {
	TDAnimation *animation = TGGifAnimationOf(tile.gif);

	NSData *bytes = animation.minithumbnail.data;
	UIImage *blur = bytes.length ? [UIImage imageWithData:bytes] : nil;
	if (blur != nil)
		tile.imageView.image = blur;

	TDFile *preview = TGGifPreviewFile(animation);
	if (preview == nil || preview.identifier <= 0)
		return;
	long long thumbId = preview.identifier;
	NSString *uniqueId = TGGifPreviewUniqueId(animation);
	CGFloat side = MAX(tile.bounds.size.width, tile.bounds.size.height);

	if (TGGifPreviewIsVideo(animation)) {
		[self loadVideoStillForTile:tile fileId:thumbId uniqueId:uniqueId side:side];
		return;
	}

	UIImage *cached = [TGStickerThumbnailCache cachedThumbnailForUniqueId:uniqueId side:side];
	if (cached != nil) {
		tile.imageView.image = cached;
		return;
	}

	__weak TGGifTile *weakTile = tile;
	tile.imageToken = [TGStickerThumbnailCache
		thumbnailForFileId:thumbId
				  uniqueId:uniqueId
					  side:side
				completion:^(UIImage *image) {
					TGGifTile *strongTile = weakTile;
					if (!strongTile || image == nil)
						return;
					strongTile.imageToken = nil;
					strongTile.imageView.image = image;
					strongTile.imageView.alpha = 0.0f;
					[UIView animateWithDuration:0.15 animations:^{
						strongTile.imageView.alpha = 1.0f;
					}];
				}];
}

static NSCache *TGGifVideoStillMemory(void) {
	static NSCache *cache = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		cache = [[NSCache alloc] init];
		cache.countLimit = 40;
		cache.totalCostLimit = 4 * 1024 * 1024;
		[TGApplicationDidReceiveMemoryWarning observeOnMainQueue:^{
			[cache removeAllObjects];
		}];
		[TGApplicationDidEnterBackground observeOnMainQueue:^{
			[cache removeAllObjects];
		}];
	});
	return cache;
}

+ (void)purgeVideoStillCacheForAccountSwitch {
	[TGGifVideoStillMemory() removeAllObjects];
}

- (void)loadVideoStillForTile:(TGGifTile *)tile
					   fileId:(long long)fileId
					 uniqueId:(NSString *)uniqueId
						 side:(CGFloat)side {
	NSCache *stills = TGGifVideoStillMemory();
	static dispatch_queue_t frames = NULL;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		frames = dispatch_queue_create("tg.gif.stillframe", NULL);
	});

	NSString *key = uniqueId.length ? uniqueId
									: [NSString stringWithFormat:@"f%lld", fileId];
	UIImage *hit = [stills objectForKey:key];
	if (hit != nil) {
		tile.imageView.image = hit;
		return;
	}

	CGFloat scale = [UIScreen mainScreen].scale;
	__weak TGGifPickerViewController *weakSelf = self;
	__weak TGGifTile *weakTile = tile;
	[TGFileDownloadService downloadFile:fileId completion:^(NSString *path) {
		if (!path.length || weakTile == nil)
			return;
		dispatch_async(frames, ^{
			UIImage *still = nil;
			@autoreleasepool {
				Class generatorClass = TGAVClass(AVAssetImageGenerator);
				AVURLAsset *asset = [TGAVClass(AVURLAsset)
					URLAssetWithURL:[NSURL fileURLWithPath:path]
							options:nil];
				if (asset != nil && generatorClass != Nil) {
					AVAssetImageGenerator *generator =
						[[generatorClass alloc] initWithAsset:asset];
					generator.appliesPreferredTrackTransform = YES;
					generator.maximumSize = CGSizeMake(side * scale, side * scale);
					CMTime start = CMTimeMake(0, 1);
					CGImageRef frame = [generator copyCGImageAtTime:start actualTime:NULL error:NULL];
					if (frame != NULL) {
						still = [UIImage imageWithCGImage:frame scale:scale
											  orientation:UIImageOrientationUp];
						CGImageRelease(frame);
					}
				}
			}
			if (still == nil)
				return;
			NSUInteger cost = (NSUInteger)(still.size.width * still.scale *
				still.size.height * still.scale * 4.0f);
			dispatch_async(dispatch_get_main_queue(), ^{
				[stills setObject:still forKey:key cost:cost];
				TGGifPickerViewController *strongSelf = weakSelf;
				TGGifTile *strongTile = weakTile;
				if (!strongSelf || !strongTile || strongTile.superview == nil)
					return;
				if (![TGGifPreviewUniqueId(TGGifAnimationOf(strongTile.gif)) isEqualToString:uniqueId])
					return;
				strongTile.imageView.image = still;
			});
		});
	}];
}

#pragma mark - taps

- (void)tileTapped:(TGGifTile *)tile {
	if (self.finishing)
		return;
	id gif = tile.gif;
	if (gif == nil)
		return;
	self.finishing = YES;
	TDAnimation *animation = TGGifAnimationOf(gif);
	TDInlineQueryResultAnimation *inlineResult = tile.inlineQueryId ? gif : nil;
	int64_t inlineQueryId = tile.inlineQueryId.longLongValue;
	void (^picked)(TDAnimation *, TDInlineQueryResultAnimation *, int64_t) = self.onPicked;
	[self dismissViewControllerAnimated:YES completion:^{
		if (picked)
			picked(animation, inlineResult, inlineQueryId);
	}];
}

- (void)tileHeld:(UILongPressGestureRecognizer *)recogniser {
	if (recogniser.state != UIGestureRecognizerStateBegan)
		return;
	TGGifTile *tile = (TGGifTile *)recogniser.view;
	if (![tile isKindOfClass:[TGGifTile class]] || tile.gif == nil)
		return;

	self.menuGif = tile.gif;
	NSNumber *fileId = @(TGGifAnimationOf(tile.gif).animation.identifier);
	BOOL saved = [self.savedFileIds containsObject:fileId];

	NSMutableArray *actions = [NSMutableArray array];
	[actions addObject:[[TGActionSheetAction alloc]
						   initWithTitle:(saved ? TGStr_Conversation_ContextMenuDelete() : TGStr_Preview_SaveGif())
								  action:(saved ? @"unsave" : @"save")
						   type:(saved ? TGActionSheetActionTypeDestructive
									   : TGActionSheetActionTypeGeneric)]];
	[actions addObject:[[TGActionSheetAction alloc]
						   initWithTitle:TGStr_Common_Cancel()
								  action:@"cancel"
									type:TGActionSheetActionTypeCancel]];

	__weak TGGifPickerViewController *weakSelf = self;
	self.currentActionSheet = [[TGActionSheet alloc]
		initWithTitle:nil
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  TGGifPickerViewController *strongSelf = weakSelf;
			  if (strongSelf == nil)
				  return;
			  strongSelf.currentActionSheet = nil;
			  [strongSelf performMenuAction:action];
		  }
			   target:self];
	[self.currentActionSheet tg_showFromRect:tile.bounds inView:tile];
}

- (void)performMenuAction:(NSString *)action {
	id gif = self.menuGif;
	self.menuGif = nil;
	if (gif == nil)
		return;
	long long identifier = TGGifAnimationOf(gif).animation.identifier;
	NSNumber *fileId = @(identifier);

	__weak TGGifPickerViewController *weakSelf = self;
	if ([action isEqualToString:@"save"]) {
		[TGStickerCatalogService saveGifWithFileId:identifier completion:^(TDError *error) {
			TGGifPickerViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error != nil) {
				[strongSelf sayMessage:TGStr_GifPicker_ThisGIFIsHostedOutsideTelegram()];
				return;
			}
			[strongSelf.savedFileIds addObject:fileId];
		}];
		return;
	}
	if ([action isEqualToString:@"unsave"]) {
		[TGStickerCatalogService unsaveGifWithFileId:identifier completion:^(TDError *error) {
			TGGifPickerViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error != nil) {
				[strongSelf sayMessage:TGStr_Login_UnknownError()];
				return;
			}
			[strongSelf.savedFileIds removeObject:fileId];
			if (strongSelf.query.length == 0 && strongSelf.scopeControl.selectedSegmentIndex == 0)
				[strongSelf reloadSaved];
		}];
	}
}

- (void)sayMessage:(NSString *)message {
	TGAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_WebSearch_GIFs()
				  message:message
		cancelButtonTitle:TGStr_Common_OK()
			okButtonTitle:nil
		  completionBlock:nil];
	[alert show];
}

- (void)cancel {
	[self dismissViewControllerAnimated:YES completion:nil];
}

- (void)pickFromLibrary {
	if (self.finishing)
		return;
	self.finishing = YES;
	void (^fallback)(void) = self.onPickFromLibrary;
	[self dismissViewControllerAnimated:YES completion:^{
		if (fallback)
			fallback();
	}];
}

#pragma mark - UIScrollViewDelegate

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	if (scrollView != self.grid)
		return;
	[self updateVisibleTiles];
	CGFloat remaining = scrollView.contentSize.height -
		(scrollView.contentOffset.y + scrollView.bounds.size.height);
	if (remaining < scrollView.bounds.size.height)
		[self loadNextPage];
}

#pragma mark - UISearchBarDelegate

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)text {
	[self scheduleDelayedSearch];
}

- (void)scheduleDelayedSearch {
	NSInteger generation = ++self.generation;
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kGifSearchDelay * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			TGGifPickerViewController *strongSelf = weakSelf;
			if (!strongSelf || generation != strongSelf.generation)
				return;
			[strongSelf runSearch:strongSelf.searchBar.text];
		});
}

- (void)searchBarTextDidBeginEditing:(UISearchBar *)searchBar {
	[searchBar setShowsCancelButton:YES animated:YES];
}

- (void)searchBarTextDidEndEditing:(UISearchBar *)searchBar {
	[searchBar setShowsCancelButton:NO animated:YES];
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
	[searchBar resignFirstResponder];
	[self runSearch:searchBar.text];
}

- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar {
	searchBar.text = @"";
	[searchBar resignFirstResponder];
	[self runSearch:@""];
}

@end
