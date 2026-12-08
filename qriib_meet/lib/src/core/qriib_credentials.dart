/// Credentials for signing project-scoped Qriib requests, including room and
/// recording requests.
///
/// The SDK retains these strings for signing; construction does not validate
/// them, and this object does not encrypt, persist, or provision credentials.
/// Provision secrets through a trusted workflow and avoid logging or committing
/// them. Secrets embedded in distributed apps can be extracted.
class QriibProjectCredentials {
  /// Stores the project's API key and request-signing secret unchanged.
  const QriibProjectCredentials({
    required this.apiKey,
    required this.secretKey,
  });

  /// Project API key sent in the request's `key` header.
  final String apiKey;

  /// Project secret used locally to compute request signatures.
  final String secretKey;
}

/// Credentials for signing requests through organization-scoped API transport.
///
/// These do not substitute for project credentials required by room APIs or
/// the client's recording service. This facade does not expose organization
/// management methods. Keep the secret confidential; this object provides
/// storage, not secure persistence.
class QriibOrganizationCredentials {
  /// Stores the organization's API key and signing secret without validation.
  const QriibOrganizationCredentials({
    required this.apiKey,
    required this.secretKey,
  });

  /// Organization API key sent in the request's `key` header.
  final String apiKey;

  /// Organization secret used locally to compute request signatures.
  final String secretKey;
}
