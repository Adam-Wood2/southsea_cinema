import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/repositories/movie_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final MovieRepository repository = MovieRepository.instance;
  late FakeFirebaseFirestore firestore;

  setUpAll(() async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
  });

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository.setFirestore(firestore);
    repository.clearCache();
  });

  tearDown(() {
    repository.setFirestore(null);
    repository.clearCache();
  });

  group("Movie Repository unit tests", () {
    test("getMovies returns two movies", () {
      final List<Movie> movies = repository.getMovies();

      expect(movies.length, 2);
    });

    test("getMovies contains valid movies", () {
      final List<Movie> movies = repository.getMovies();

      final Movie eeaao = movies[0];
      expect(eeaao.id, "everything-everywhere");
      expect(eeaao.name, "Everything Everywhere All At Once");
      expect(eeaao.releaseYear, 2022);
      expect(eeaao.ageRating, "PG15");
      expect(
          eeaao.description,
          "A middle-aged Chinese immigrant is swept up into an insane adventure"
          " in which she alone can save existence by exploring other universes and connecting"
          " with the lives she could have led.");
      expect(eeaao.price, 5.99);
      expect(eeaao.date, "Thursday 22 Oct");
      expect(eeaao.time, "18:00 - 20:19");
      expect(eeaao.imagePath, isNotEmpty);

      final Movie dracula = movies[1];
      expect(dracula.id, "dracula");
      expect(dracula.name, "Dracula");
      expect(dracula.releaseYear, 1931);
      expect(dracula.ageRating, "PG");
      expect(
          dracula.description,
          "Transylvanian vampire Count Dracula bends a naive real estate agent"
          " to his will, then takes up residence at a London estate where he sleeps in his"
          " coffin by day and searches for potential victims by night.");
      expect(dracula.price, 7.99);
      expect(dracula.date, "Friday 23 Oct");
      expect(dracula.time, "20:00 - 21:15");
      expect(dracula.imagePath, isNotEmpty);
    });

    test("getMovieByID returns matching movie when id exists", () {
      final Movie? movie = repository.getMovieById("everything-everywhere");

      expect(movie, isNotNull);
      expect(movie?.name, "Everything Everywhere All At Once");
    });

    test("getMovieById returns null when id does not exist", () {
      final Movie? movie = repository.getMovieById("terminator");

      expect(movie, isNull);
    });

    test("loadMoviesFromAsset reads the bundled JSON list", () async {
      final List<Movie> movies = await repository.loadMoviesFromAsset();

      expect(movies.length, 3);
      expect(movies[0].id, "everything-everywhere");
      expect(movies[1].id, "dracula");
      expect(repository.getMovies(), movies);

      expect(movies[2].id, "bullet-train");
      expect(movies[2].price, 10.0);
      expect(movies[2].imagePath, "assets/images/bullet_train_poster.jpg");
    });

    test("firestore falls back to the default Firebase instance", () {
      repository.setFirestore(null);

      expect(repository.firestore, same(FirebaseFirestore.instance));
    });

    test("loadMoviesFromFirestore seeds an empty collection", () async {
      final List<Movie> movies = await repository.loadMoviesFromFirestore();
      final QuerySnapshot<Map<String, dynamic>> snapshot =
          await firestore.collection("movies").get();

      expect(movies, hasLength(3));
      expect(snapshot.docs, hasLength(3));
      expect(
          snapshot.docs.map((document) => document.id),
          containsAll(
              <String>["everything-everywhere", "dracula", "bullet-train"]));
    });

    test("loadMoviesFromFirestore reads existing documents", () async {
      await firestore.collection("movies").doc("existing-movie").set(
        <String, dynamic>{
          "id": "existing-movie",
          "name": "Existing Movie",
          "releaseYear": 2024,
          "ageRating": "PG",
          "description": "Already stored in Firestore.",
          "price": 8.5,
          "date": "Saturday 24 Oct",
          "time": "19:00 - 21:00",
          "imagePath": "assets/images/existing_movie.jpg",
        },
      );

      final List<Movie> movies = await repository.loadMoviesFromFirestore();

      expect(movies, hasLength(1));
      expect(movies.single.id, "existing-movie");
      expect(movies.single.name, "Existing Movie");
      expect(movies.single.price, 8.5);
    });
  });
}
