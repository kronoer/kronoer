import 'package:kronoer/src/books/book.dart';
import 'package:kronoer/src/books/book_cover.dart';
import 'package:kronoer/src/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// The width of the Cover on a page that picks a Book; [BookChoiceTile]'s
/// other rows line up with it.
const bookChoiceCoverWidth = 30.0;

/// A row on a page that picks a Book, such as "Move to" and "Save to": the
/// Cover and the name, or another [leading] and [title] for a row that is no
/// Book.
class BookChoiceTile extends StatelessWidget {
  const BookChoiceTile({
    required this.leading,
    required this.title,
    required this.onTap,
    this.trailing,
    this.enabled = true,
    super.key,
  });

  /// A Book's own row.
  BookChoiceTile.book(
    Book book, {
    required VoidCallback onTap,
    Widget? trailing,
    bool enabled = true,
    Key? key,
  }) : this(
         leading: CoverThumbnail(book, width: bookChoiceCoverWidth, radius: 5),
         title: book.name,
         onTap: onTap,
         trailing: trailing,
         enabled: enabled,
         key: key,
       );

  final Widget leading;
  final String title;
  final Widget? trailing;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    enabled: enabled,
    minTileHeight: 64,
    contentPadding: const EdgeInsets.symmetric(horizontal: Space.xl),
    horizontalTitleGap: Space.l,
    leading: leading,
    title: Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.titleMedium,
    ),
    trailing: trailing,
    onTap: onTap,
  );
}
