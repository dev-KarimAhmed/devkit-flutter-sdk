/// Credentials authorized to create projects for an organization.
class QriibOrganizationCredentials {
  const QriibOrganizationCredentials({
    required this.apiKey,
    required this.secretKey,
  });

  final String apiKey;
  final String secretKey;
}

/// Credentials authorized to manage rooms and projects.
class QriibProjectCredentials {
  const QriibProjectCredentials({
    required this.apiKey,
    required this.secretKey,
  });

  final String apiKey;
  final String secretKey;
}
