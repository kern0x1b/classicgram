#import "UGPhotoViewer.h"

static const CGFloat kUGOverlayPagerBottom = 36;
static const CGFloat kUGOverlayPagerHeight = 20;
static const NSTimeInterval kUGOverlayOpenDuration = 0.3;
static const NSTimeInterval kUGOverlayCloseDuration = 0.2;

@implementation UGPhotoItem

+ (instancetype)photoWithImage:(UIImage *)image needsDownload:(BOOL)needsDownload {
	UGPhotoItem *photo = [[self alloc] init];
	photo.image = image;
	photo.needsDownload = needsDownload;
	return photo;
}

@end

@implementation UGPhotoViewerData

@end

@interface UGPhotoViewer ()

@property (nonatomic, assign, readwrite, getter=isPresented) BOOL presented;

@end

@implementation UGPhotoViewer {
	UGPhotoViewerData *_data;
	UIView *_overlay;
	UIScrollView *_scroll;
	UIPageControl *_pager;
	NSMutableArray *_pages;
	NSMutableSet *_requested;
	__weak UIView *_sourceView;
	__weak UIView *_host;
	BOOL _zooming;
	BOOL _closing;
}

@synthesize presented = _presented;

+ (instancetype)viewerWithData:(UGPhotoViewerData *)data {
	UGPhotoViewer *viewer = [[self alloc] init];
	viewer->_data = data;
	return viewer;
}

- (void)updateWithData:(UGPhotoViewerData *)data {
	_data = data;
	if (_presented) {
		[self rebuildPages];
		[self requestPages];
	}
}

- (NSInteger)clampedIndex:(NSInteger)index {
	NSArray *photos = _data.photos ?: @[];
	NSInteger count = photos.count ?: 1;
	if (index < 0)
		return 0;
	if (index >= count)
		return count - 1;
	return index;
}

- (NSInteger)currentIndex {
	return [self clampedIndex:_pager.currentPage];
}

- (UIImage *)sourceImage {
	if ([_sourceView isKindOfClass:[UIImageView class]])
		return ((UIImageView *)_sourceView).image;
	if ([_sourceView isKindOfClass:[UIButton class]])
		return ((UIButton *)_sourceView).imageView.image;
	return nil;
}

- (void)presentFromView:(UIView *)sourceView inView:(UIView *)host {
	if (_presented || !host)
		return;
	_sourceView = sourceView;
	_host = host;
	_zooming = YES;
	_closing = NO;
	_presented = YES;
	_requested = [NSMutableSet set];

	UIView *overlay = [[UIView alloc] initWithFrame:host.bounds];
	overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	overlay.backgroundColor = [UIColor clearColor];
	_overlay = overlay;

	UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:overlay.bounds];
	scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	scroll.backgroundColor = [UIColor clearColor];
	scroll.pagingEnabled = YES;
	scroll.bounces = NO;
	scroll.showsHorizontalScrollIndicator = NO;
	scroll.showsVerticalScrollIndicator = NO;
	scroll.delegate = self;
	UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(closeTapped)];
	[scroll addGestureRecognizer:tap];
	UILongPressGestureRecognizer *hold = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(longPressed:)];
	[scroll addGestureRecognizer:hold];
	[overlay addSubview:scroll];
	_scroll = scroll;

	UIPageControl *pager = [[UIPageControl alloc] initWithFrame:CGRectMake(0, CGRectGetHeight(overlay.bounds) - kUGOverlayPagerBottom,
		CGRectGetWidth(overlay.bounds), kUGOverlayPagerHeight)];
	pager.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
	pager.userInteractionEnabled = NO;
	pager.hidesForSinglePage = YES;
	[overlay addSubview:pager];
	_pager = pager;

	[self rebuildPages];
	UIImageView *first = [_pages firstObject];
	first.image = [self sourceImage];
	[host addSubview:overlay];

	CGRect start = sourceView ? [sourceView convertRect:sourceView.bounds toView:host] : CGRectZero;
	if (!CGRectIsEmpty(start))
		first.frame = start;
	__weak typeof(self) weakSelf = self;
	[UIView animateWithDuration:kUGOverlayOpenDuration animations:^{
		overlay.backgroundColor = [UIColor blackColor];
		first.frame = scroll.bounds;
	} completion:^(__unused BOOL done) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf->_presented || strongSelf->_closing)
			return;
		strongSelf->_zooming = NO;
		strongSelf->_pager.currentPage = [strongSelf clampedIndex:strongSelf->_data.index];
		[strongSelf layoutPages];
		[strongSelf applyImages];
		[strongSelf requestPages];
	}];
	[self requestPages];
}

- (void)rebuildPages {
	NSArray *photos = _data.photos ?: @[];
	NSInteger count = photos.count ?: 1;
	if ((NSInteger)_pages.count != count) {
		for (UIView *page in _pages)
			[page removeFromSuperview];
		_pages = [NSMutableArray array];
		for (NSInteger index = 0; index < count; index++) {
			UIImageView *page = [[UIImageView alloc] initWithFrame:CGRectZero];
			page.contentMode = UIViewContentModeScaleAspectFit;
			page.clipsToBounds = YES;
			[_scroll addSubview:page];
			[_pages addObject:page];
		}
	}
	_pager.numberOfPages = photos.count;
	_pager.currentPage = _zooming ? 0 : [self clampedIndex:_data.index];
	[self layoutPages];
	[self applyImages];
}

- (void)layoutPages {
	UIView *overlay = _overlay;
	if (!overlay)
		return;
	CGSize size = overlay.bounds.size;
	if (size.width < 1 || size.height < 1)
		return;
	_scroll.frame = overlay.bounds;
	NSInteger count = _pages.count ?: 1;
	_scroll.contentSize = CGSizeMake(size.width * count, size.height);
	for (NSInteger index = 0; index < (NSInteger)_pages.count; index++) {
		if (index == 0 && _zooming)
			continue;
		UIImageView *page = _pages[index];
		page.frame = CGRectMake(size.width * index, 0, size.width, size.height);
	}
	CGFloat current = _zooming ? 0 : (CGFloat)[self currentIndex];
	[_scroll setContentOffset:CGPointMake(size.width * current, 0) animated:NO];
	_pager.frame = CGRectMake(0, size.height - kUGOverlayPagerBottom, size.width, kUGOverlayPagerHeight);
}

- (void)applyImages {
	NSArray *photos = _data.photos ?: @[];
	for (NSInteger index = 0; index < (NSInteger)_pages.count; index++) {
		if (index >= (NSInteger)photos.count)
			break;
		UIImageView *page = _pages[index];
		UGPhotoItem *photo = photos[index];
		if (page.image == photo.image)
			continue;
		if (page.image && photo.image) {
			CATransition *fade = [CATransition animation];
			fade.duration = 0.2;
			fade.type = kCATransitionFade;
			[page.layer addAnimation:fade forKey:@"photoFade"];
		}
		page.image = photo.image;
	}
}

- (void)requestPages {
	NSArray *photos = _data.photos ?: @[];
	NSInteger current = [self currentIndex];
	for (NSInteger index = 0; index < (NSInteger)photos.count; index++) {
		if (index >= current - 1 && index <= current + 1)
			continue;
		[_requested removeObject:@(index)];
	}
	for (NSInteger index = current - 1; index <= current + 1; index++) {
		if (index < 0 || index >= (NSInteger)photos.count)
			continue;
		UGPhotoItem *photo = photos[index];
		if (photo.image || !photo.needsDownload)
			continue;
		if ([_requested containsObject:@(index)])
			continue;
		[_requested addObject:@(index)];
		if (_data.photoRequested)
			_data.photoRequested(index);
	}
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	if (scrollView != _scroll || !_presented)
		return;
	CGFloat width = scrollView.bounds.size.width;
	if (width < 1)
		return;
	NSInteger page = (NSInteger)floor((scrollView.contentOffset.x + width / 2) / width);
	page = [self clampedIndex:page];
	if (page == _pager.currentPage)
		return;
	_pager.currentPage = page;
	[self requestPages];
	if (!_zooming && _data.pageChanged)
		_data.pageChanged(page);
}

- (void)closeTapped {
	[self dismiss];
}

- (void)longPressed:(UILongPressGestureRecognizer *)recognizer {
	if (recognizer.state != UIGestureRecognizerStateBegan || !_presented)
		return;
	if (_data.longPressed)
		_data.longPressed([self currentIndex], [recognizer locationInView:_overlay]);
}

- (void)dismiss {
	if (!_presented || _closing)
		return;
	_closing = YES;
	UIView *overlay = _overlay;
	NSInteger current = [self currentIndex];
	UIImageView *page = current < (NSInteger)_pages.count ? _pages[current] : [_pages firstObject];
	CGRect target = _sourceView ? [_sourceView convertRect:_sourceView.bounds toView:_host] : CGRectZero;
	__weak typeof(self) weakSelf = self;
	[UIView animateWithDuration:kUGOverlayCloseDuration animations:^{
		if (!CGRectIsEmpty(target) && page)
			page.frame = target;
		overlay.alpha = 0;
	} completion:^(__unused BOOL done) {
		typeof(self) strongSelf = weakSelf;
		[overlay removeFromSuperview];
		strongSelf->_overlay = nil;
		strongSelf->_scroll.delegate = nil;
		strongSelf->_scroll = nil;
		strongSelf->_pager = nil;
		strongSelf->_pages = nil;
		strongSelf->_requested = nil;
		strongSelf->_sourceView = nil;
		strongSelf->_host = nil;
		strongSelf->_presented = NO;
		strongSelf->_closing = NO;
	}];
}

@end
