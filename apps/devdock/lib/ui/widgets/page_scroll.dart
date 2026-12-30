import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/ui/format.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Scrolling body of a page with the shared padding. Pull down to refresh.
class PageScroll extends ConsumerStatefulWidget {
  const PageScroll({
    required this.slivers,
    this.memory,
    this.onRefresh,
    super.key,
  });

  /// For pages that are short enough to build at once.
  PageScroll.children({
    required List<Widget> children,
    this.memory,
    this.onRefresh,
    super.key,
  }) : slivers = [SliverList.list(children: children)];

  final List<Widget> slivers;

  /// Name of the place. The offset is kept under it while the app runs.
  final String? memory;
  final Future<void> Function()? onRefresh;

  @override
  ConsumerState<PageScroll> createState() => _PageScrollState();
}

class _PageScrollState extends ConsumerState<PageScroll> {
  late final Map<String, double> _offsets = ref.read(scrollMemoryProvider);
  late final _controller = ScrollController(
    initialScrollOffset: _offsets[widget.memory] ?? 0,
  );

  @override
  void initState() {
    super.initState();
    if (widget.memory case final memory?) {
      _controller.addListener(() => _offsets[memory] = _controller.offset);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final padding = isCompact(context) ? AppSpacing.lg : AppSpacing.xxxl;
    final view = Scrollbar(
      controller: _controller,
      child: CustomScrollView(
        controller: _controller,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.all(padding),
            sliver: SliverMainAxisGroup(slivers: widget.slivers),
          ),
        ],
      ),
    );
    final onRefresh = widget.onRefresh;
    if (onRefresh == null) return view;
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: context.colors.primary,
      backgroundColor: context.colors.elevated,
      child: view,
    );
  }
}

/// [gap] between boxes, for sliver lists.
class SliverGap extends StatelessWidget {
  const SliverGap(this.gap, {super.key});

  final double gap;

  @override
  Widget build(BuildContext context) =>
      SliverToBoxAdapter(child: SizedBox(height: gap));
}
