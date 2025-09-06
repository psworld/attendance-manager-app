/// A placeholder model for a user, which will be stored in the cloud database.
class User {
  final String id;
  final String email;
  final String displayName;

  User({
    required this.id,
    required this.email,
    required this.displayName,
  });
}
