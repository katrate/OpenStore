import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'network_image_view.dart';

/// Swipeable screenshot gallery with page indicator dots.
class ScreenshotCarousel extends StatefulWidget {
  const ScreenshotCarousel({
    super.key,
    required this.screenshots,
    this.onOpen,
    this.height = 200,
  });

  final List<String> screenshots;
  final ValueChanged<int>? onOpen;
  final double height;

  @override
  State<ScreenshotCarousel> createState() => _ScreenshotCarouselState();
}

class _ScreenshotCarouselState extends State<ScreenshotCarousel> {
  late final PageController _controller = PageController(viewportFraction: 0.92);
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    if (widget.screenshots.isEmpty) return const SizedBox.shrink();

    return Column(
      children: <Widget>[
        SizedBox(
          height: widget.height,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.screenshots.length,
            onPageChanged: (int page) => setState(() => _page = page),
            itemBuilder: (BuildContext context, int index) {
              return GestureDetector(
                onTap: widget.onOpen == null
                    ? null
                    : () => widget.onOpen!(index),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: NetworkImageView(
                    url: widget.screenshots[index],
                    height: widget.height,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    icon: Icons.photo_rounded,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        if (widget.screenshots.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              for (int i = 0; i < widget.screenshots.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == _page
                        ? theme.colorScheme.primary
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// Full-screen viewer for a single screenshot.
class ScreenshotViewer extends StatefulWidget {
  const ScreenshotViewer({
    super.key,
    required this.screenshots,
    required this.initialIndex,
  });

  final List<String> screenshots;
  final int initialIndex;

  static Future<void> open(
    BuildContext context, {
    required List<String> screenshots,
    required int index,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            ScreenshotViewer(screenshots: screenshots, initialIndex: index),
      ),
    );
  }

  @override
  State<ScreenshotViewer> createState() => _ScreenshotViewerState();
}

class _ScreenshotViewerState extends State<ScreenshotViewer> {
  late final PageController _controller =
      PageController(initialPage: widget.initialIndex);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.screenshots.length,
        itemBuilder: (BuildContext context, int index) {
          return InteractiveViewer(
            maxScale: 4,
            child: Center(
              child: Image.network(
                widget.screenshots[index],
                errorBuilder: (_, _, _) => const Icon(
                  Icons.broken_image_rounded,
                  color: Colors.white54,
                  size: 48,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
