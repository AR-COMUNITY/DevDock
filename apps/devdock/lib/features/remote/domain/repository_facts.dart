import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';

/// What the page of a project shows about its repository. Also the only part
/// that is stored for the time without a connection.
final class RepositoryFacts {
  const RepositoryFacts({
    required this.branch,
    required this.isPrivate,
    required this.isArchived,
    required this.isEmpty,
    required this.pullRequests,
    required this.denied,
    this.sha,
    this.message,
  });

  RepositoryFacts.of(RepositoryOverview overview)
    : this(
        branch: overview.defaultBranch,
        isPrivate: overview.isPrivate,
        isArchived: overview.isArchived,
        isEmpty: overview.isEmpty,
        sha: overview.head?.sha,
        message: overview.head?.message,
        pullRequests: [
          for (final pull in overview.openPullRequests)
            '#${pull.number} ${pull.title}',
        ],
        denied: overview.denied,
      );

  factory RepositoryFacts.fromJson(Map<String, Object?> json) =>
      RepositoryFacts(
        branch: json['branch']! as String,
        isPrivate: json['private']! as bool,
        isArchived: json['archived']! as bool,
        isEmpty: json['empty']! as bool,
        sha: json['sha'] as String?,
        message: json['message'] as String?,
        pullRequests: (json['pulls']! as List<Object?>).cast(),
        denied: {
          for (final name in json['denied']! as List<Object?>)
            ?RepositoryPart.values.asNameMap()[name],
        },
      );

  final String branch;
  final bool isPrivate;
  final bool isArchived;
  final bool isEmpty;

  /// Newest commit on [branch].
  final String? sha;
  final String? message;

  /// Open ones, newest first.
  final List<String> pullRequests;
  final Set<RepositoryPart> denied;

  Map<String, Object?> toJson() => {
    'branch': branch,
    'private': isPrivate,
    'archived': isArchived,
    'empty': isEmpty,
    'sha': sha,
    'message': message,
    'pulls': pullRequests,
    'denied': [for (final part in denied) part.name],
  };
}
