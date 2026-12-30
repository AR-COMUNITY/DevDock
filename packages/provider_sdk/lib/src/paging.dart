import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/src/models.dart';

enum PagesEnd {
  complete,

  /// The provider returned a cursor again.
  cursorLoop,
  pageLimit,

  /// A later page failed; see [PagedItems.failure].
  failed,
}

final class PagedItems<T> {
  const PagedItems(this.items, this.end, {this.failure});

  /// One entry per ID. The latest one wins.
  final List<T> items;
  final PagesEnd end;
  final ProviderFailure? failure;

  /// Only a complete list proves that something no longer exists.
  bool get isComplete => end == PagesEnd.complete;
}

/// Reads all pages. A failure of the first page and a cancellation are thrown;
/// a later failure keeps what was read so far.
Future<PagedItems<T>> collectPages<T>(
  Future<Page<T>> Function(PageQuery query) fetch, {
  required Object Function(T item) idOf,
  int limit = 50,
  int maxPages = 40,
}) async {
  final items = <Object, T>{};
  final seen = <String>{};
  String? cursor;
  PagedItems<T> end(PagesEnd end, [ProviderFailure? failure]) =>
      PagedItems([...items.values], end, failure: failure);

  for (var page = 0; page < maxPages; page++) {
    final Page<T> result;
    try {
      result = await fetch(PageQuery(cursor: cursor, limit: limit));
    } on ProviderFailure catch (e) {
      if (page == 0 || e.kind == ProviderErrorKind.canceled) rethrow;
      return end(PagesEnd.failed, e);
    }
    for (final item in result.items) {
      items[idOf(item)] = item;
    }
    cursor = result.nextCursor;
    if (cursor == null) return end(PagesEnd.complete);
    if (!seen.add(cursor)) return end(PagesEnd.cursorLoop);
  }
  return end(PagesEnd.pageLimit);
}
