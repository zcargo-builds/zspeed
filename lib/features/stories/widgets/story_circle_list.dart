import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:z_speed/core/enums/user_enums.dart';
import 'package:z_speed/core/widgets/app_staggered_animator.dart';
import 'package:z_speed/features/stories/cubit/customer_stories_cubit.dart';
import 'package:z_speed/features/stories/cubit/customer_stories_state.dart';
import 'package:z_speed/features/stories/view/story_viewer_screen.dart';

class StoryCircleList extends StatelessWidget {
  final VendorType? vendorTypeFilter;

  const StoryCircleList({
    super.key,
    this.vendorTypeFilter,
  });

  @override
  Widget build(BuildContext context) {
    const orangeColor = Color(0xFFF35535);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocBuilder<CustomerStoriesCubit, CustomerStoriesState>(
      builder: (context, state) {
        if (state.isLoading) {
          return const _StoriesSkeleton();
        }

        final allGroups = state.groupedStories;
        
        // Filter groups by vendor type if a filter is specified
        final filteredGroups = vendorTypeFilter == null
            ? allGroups
            : allGroups.where((group) {
                return group.isNotEmpty && group.first.vendorType == vendorTypeFilter;
              }).toList();

        if (filteredGroups.isEmpty) {
          return const SizedBox.shrink();
        }

        return Container(
          height: 105,
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: filteredGroups.length,
            itemBuilder: (context, index) {
              final group = filteredGroups[index];
              final firstStory = group.first;
              
              // Check if any story in this group is unseen
              final hasUnseen = group.any((s) => !state.seenStoryIds.contains(s.id));

              return AppStaggeredItemAnimator(
                index: index,
                direction: SlideEntranceDirection.startToEnd,
                staggerDelay: const Duration(milliseconds: 35),
                slideOffset: 16.0,
                child: Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: GestureDetector(
                    onTap: () {
                      // Open Story Viewer Screen
                      Navigator.of(context, rootNavigator: true).push(
                        MaterialPageRoute(
                          builder: (_) => BlocProvider.value(
                            value: context.read<CustomerStoriesCubit>(),
                            child: StoryViewerScreen(
                              storyGroups: filteredGroups,
                              initialGroupIndex: index,
                            ),
                          ),
                        ),
                      );
                    },
                    child: Column(
                      children: [
                        // Story Circle Avatar with animated gradient ring
                        _AnimatedStoryRing(
                          hasUnseen: hasUnseen,
                          isDark: isDark,
                          child: CachedNetworkImage(
                            imageUrl: firstStory.thumbnailUrl ?? firstStory.mediaUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: isDark ? const Color(0xFF222636) : Colors.grey[200],
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(orangeColor),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: isDark ? const Color(0xFF222636) : Colors.grey[100],
                              child: Icon(
                                firstStory.mediaType == 'video'
                                    ? Icons.play_circle_fill
                                    : Icons.image,
                                color: Colors.grey,
                                size: 28,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        // Vendor Name text
                        SizedBox(
                          width: 72,
                          child: Text(
                            firstStory.vendorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: hasUnseen ? FontWeight.bold : FontWeight.w500,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _StoriesSkeleton extends StatelessWidget {
  const _StoriesSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 105,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 5,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Column(
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: Colors.grey[200]!,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 50,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.grey[200]!,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AnimatedStoryRing extends StatefulWidget {
  final bool hasUnseen;
  final bool isDark;
  final Widget child;

  const _AnimatedStoryRing({
    required this.hasUnseen,
    required this.isDark,
    required this.child,
  });

  @override
  State<_AnimatedStoryRing> createState() => _AnimatedStoryRingState();
}

class _AnimatedStoryRingState extends State<_AnimatedStoryRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );
    if (widget.hasUnseen) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedStoryRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hasUnseen != oldWidget.hasUnseen) {
      if (widget.hasUnseen) {
        _controller.repeat();
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.hasUnseen) {
      return Container(
        width: 70,
        height: 70,
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.isDark ? Colors.white.withValues(alpha: 0.12) : Colors.grey[300],
        ),
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: widget.isDark ? const Color(0xFF0F1117) : Colors.white,
            shape: BoxShape.circle,
          ),
          child: Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
            ),
            clipBehavior: Clip.antiAlias,
            child: widget.child,
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Container(
          width: 70,
          height: 70,
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: SweepGradient(
              transform: GradientRotation(_controller.value * 2 * 3.1415926535),
              colors: const [
                Color(0xFFFFA726),
                Color(0xFFF35535),
                Color(0xFFE91E63),
                Color(0xFF9C27B0),
                Color(0xFFFFA726),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFF35535).withValues(alpha: 0.28),
                blurRadius: 10,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: widget.isDark ? const Color(0xFF0F1117) : Colors.white,
              shape: BoxShape.circle,
            ),
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
              ),
              clipBehavior: Clip.antiAlias,
              child: widget.child,
            ),
          ),
        );
      },
    );
  }
}
