# VCloud Flutter SDK V4 Design

## Goal

Replace the package's V3-only client with a V4 SDK that exposes every endpoint audited from the V4 REST API and separates Organization credentials from Project credentials.

## Public client model

`VCloudClient` owns two optional credential scopes:

- `organizationCredentials`, used exclusively by `client.projects`.
- `projectCredentials`, used exclusively by `client.rooms`, `client.recordings`, `client.analytics`, `client.branding`, and `client.webhooks`.

Each credential object contains an API key and a signature provider. The SDK does not persist a raw secret in source, tests, logs, or documentation.

## Authentication

Every outgoing V4 operation applies the scope-specific API key to `key` and gets `hash-signature` from a `VCloudSignatureProvider` callback. The callback receives the HTTP method, V4 route, query parameters, and JSON body.

This keeps the SDK compatible with the V4 docs while avoiding an undocumented assumption about the backend's canonical HMAC payload. The caller may implement the backend-required signing rule without mixing Organization and Project credentials.

Calling a resource without its required credential scope throws a specific SDK configuration error before sending a request.

## Resource boundaries

- `ProjectsResource`: V4 project create, retrieve, list, update, and status operations; Organization scope only.
- `RoomsResource`: all 12 documented V4 room operations; Project scope only.
- `RecordingsResource`: record, recording-link, and project-recordings operations; Project scope only.
- `AnalyticsResource`: analytics retrieval; Project scope only.
- `BrandingResource`: create and update branding; Project scope only.
- `WebhooksResource`: both documented room-event operations; Project scope only.

Each resource constructs its V4 route and delegates request execution to a shared scoped transport. No resource can select another resource's credential scope.

## Endpoint and model coverage

The SDK will cover the 25 endpoint pages in the audited V4 API Reference. Request models use the documented required and optional fields. Response models use documented response examples; endpoints with no response schema expose a JSON map rather than inventing a rigid type.

`ProjectsResource.createProject` requires and sends `organizationId`, even with Organization credentials. `ProjectsResource.listProjects` requires and sends `organizationId`.

## Error handling

- Missing Organization credentials and missing Project credentials have distinct, actionable SDK errors.
- HTTP failures preserve status code and response payload in `VCloudException`.
- The SDK does not reinterpret backend authentication failures as a different credential scope; it reports the backend response.

## Testing

Tests use an injected Dio adapter or interceptor to assert method, V4 route, scope-specific `key`, emitted `hash-signature`, request body/query serialization, and missing-scope failures. They do not make network calls or contain real credentials.

## Usage documentation

The final package documentation will show:

1. Constructing Organization and Project credentials.
2. Providing a signature provider without publishing a secret.
3. Calling Organization-scoped project management methods.
4. Calling Project-scoped room, recording, analytics, branding, and webhook methods.
5. The documented scope separation and expected missing-scope errors.

## Explicit limits

The V4 docs do not consistently define the bytes used to calculate `hash-signature`. The SDK provides the signature-provider extension point but does not guess an HMAC serialization convention.
