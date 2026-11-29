/// The screens of a share from another app, in their own router.
abstract final class ShareRoutes {
  static const saveTo = '/';
  static const welcome = '/welcome';
  static const newBook = '/new-book';

  /// The editor with what was shared, in the Book [bookId].
  static String newEntry(String bookId) =>
      '/books/${Uri.encodeComponent(bookId)}/entries/new';
}
