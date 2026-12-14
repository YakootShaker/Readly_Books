import 'package:flutter_test/flutter_test.dart';
import 'package:readly/models/book_models.dart';
import 'package:readly/models/work_id.dart';

void main() {
  group('WorkId.normalize', () {
    test('strips /works/ prefix and trims whitespace', () {
      expect(WorkId.normalize('/works/OL45804W'), 'OL45804W');
      expect(WorkId.normalize('  works/OL123W  '), 'OL123W');
      expect(WorkId.normalize('OL999999W'), 'OL999999W');
    });

    test('rejects malformed or slash-containing IDs', () {
      expect(() => WorkId.normalize(''), throwsFormatException);
      expect(() => WorkId.normalize('/authors/OL123A'), throwsFormatException);
      expect(() => WorkId.normalize('OL45804W/extra'), throwsFormatException);
      expect(WorkId.tryNormalize('/books/OL123M'), isNull);
    });
  });

  group('BookSummary parsing', () {
    test('fromSubjectJson handles missing authors and invalid cover_id', () {
      final book = BookSummary.fromSubjectJson(<String, dynamic>{
        'key': '/works/OL45804W',
        'title': 'Dune',
        'authors': <dynamic>[],
        'cover_id': -1,
        'first_publish_year': 1965,
      });

      expect(book.workId, 'OL45804W');
      expect(book.title, 'Dune');
      expect(book.displayAuthors, 'Unknown Author');
      expect(book.coverId, isNull);
      expect(book.coverUrl, isNull);
      expect(book.firstPublishYear, 1965);
    });

    test('fromSearchJson coerces int/double ratings and appends ?default=false', () {
      final book = BookSummary.fromSearchJson(<String, dynamic>{
        'key': '/works/OL102749W',
        'title': 'Neuromancer',
        'author_name': <String>['William Gibson'],
        'cover_i': 8231991,
        'first_publish_year': 1984,
        'ratings_average': 4,
        'edition_count': 42,
      });

      expect(book.workId, 'OL102749W');
      expect(book.displayAuthors, 'William Gibson');
      expect(book.openLibraryRating, 4.0);
      expect(
        book.coverUrl,
        'https://covers.openlibrary.org/b/id/8231991-M.jpg?default=false',
      );
    });
  });

  group('BookDetail.fromWorkJson', () {
    const fallback = BookSummary(
      workId: 'OL45804W',
      title: 'Dune',
      authors: <String>['Frank Herbert'],
      coverId: 12345,
      firstPublishYear: 1965,
    );

    test('parses String, Map{value}, and null descriptions safely', () {
      final fromString = BookDetail.fromWorkJson(
        <String, dynamic>{'description': 'Arrakis desert epic.'},
        fallback,
      );
      expect(fromString.displayDescription, 'Arrakis desert epic.');

      final fromMap = BookDetail.fromWorkJson(
        <String, dynamic>{
          'description': <String, dynamic>{
            'type': '/type/text',
            'value': 'Structured synopsis.',
          },
        },
        fallback,
      );
      expect(fromMap.displayDescription, 'Structured synopsis.');

      final fromNull = BookDetail.fromWorkJson(<String, dynamic>{}, fallback);
      expect(fromNull.displayDescription, 'No description available.');
      expect(fromNull.authors, <String>['Frank Herbert']);
      expect(fromNull.coverId, 12345);
    });
  });
}
