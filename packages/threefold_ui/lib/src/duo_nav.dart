// Navigation that follows SOP R11.65: a bottom bar on every phone except
// the iPhone Duo, where it is a side rail, on the left by default and on
// the app's outer edge in split screen.
import 'package:material_ui/material_ui.dart';

import 'duo_window.dart';

/// One destination in a [DuoNavScaffold].
@immutable
class DuoNavDestination {
  const DuoNavDestination({
    required this.icon,
    required this.label,
    this.selectedIcon,
  });

  final Widget icon;
  final Widget? selectedIcon;
  final String label;
}

/// A scaffold whose navigation bar follows R11.65: a [NavigationBar] at the
/// bottom on every phone except the iPhone Duo, and a [NavigationRail] on
/// the side there, on both displays. The rail is on the left unless the app
/// is on the right side of split screen.
///
/// The body keeps its state when the rail moves sides or turns into a
/// bottom bar (R11.62). [placement] overrides [DuoScope] for tests.
class DuoNavScaffold extends StatefulWidget {
  const DuoNavScaffold({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.body,
    this.appBar,
    this.placement,
  });

  final List<DuoNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget body;
  final PreferredSizeWidget? appBar;
  final DuoPlacement? placement;

  /// Width of the side rail on the iPhone Duo (SOP R11.65): at most 68
  /// points, with a 1 point divider beside it.
  static const double railWidth = 68;

  @override
  State<DuoNavScaffold> createState() => _DuoNavScaffoldState();
}

class _DuoNavScaffoldState extends State<DuoNavScaffold> {
  final GlobalKey _bodyKey = GlobalKey(debugLabel: 'DuoNavScaffold body');

  @override
  Widget build(BuildContext context) {
    final placement = widget.placement ?? DuoScope.of(context);
    final body = KeyedSubtree(key: _bodyKey, child: widget.body);
    if (!placement.isDuo) {
      return Scaffold(
        appBar: widget.appBar,
        body: body,
        bottomNavigationBar: NavigationBar(
          selectedIndex: widget.selectedIndex,
          onDestinationSelected: widget.onDestinationSelected,
          destinations: [
            for (final d in widget.destinations)
              NavigationDestination(
                icon: d.icon,
                selectedIcon: d.selectedIcon,
                label: d.label,
              ),
          ],
        ),
      );
    }
    // R11.65 (SOP 1.121): at most 68 points plus a 1 point divider, so the
    // iPhone Duo's inner display held upright (669 points) leaves the page
    // 600 and its wide layout (R11.61).
    final rail = NavigationRail(
      minWidth: DuoNavScaffold.railWidth,
      selectedIndex: widget.selectedIndex,
      onDestinationSelected: widget.onDestinationSelected,
      labelType: NavigationRailLabelType.all,
      destinations: [
        for (final d in widget.destinations)
          NavigationRailDestination(
            icon: d.icon,
            selectedIcon: d.selectedIcon,
            label: Text(
              d.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
    final children = <Widget>[
      SizedBox(
        width: DuoNavScaffold.railWidth,
        child: ClipRect(child: rail),
      ),
      const VerticalDivider(width: 1),
      Expanded(child: body),
    ];
    // The side is a physical screen edge from iOS, so the row is laid out
    // left to right whatever the language; each child keeps the app's own
    // text direction.
    final textDirection = Directionality.of(context);
    return Scaffold(
      appBar: widget.appBar,
      body: SafeArea(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final child
                  in placement.railOnRight
                      ? children.reversed.toList()
                      : children)
                Directionality(textDirection: textDirection, child: child),
            ],
          ),
        ),
      ),
    );
  }
}
