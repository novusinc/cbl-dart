import '../bindings/web_bindings.dart';

/// Couchbase Lite edition.
///
/// Mirrors the `Edition` enum from the native `cbl` package's
/// `edition.dart`.
enum Edition { community, enterprise }

/// The currently active edition, determined by which JS library was loaded.
Edition get activeEdition => WebBindings.instance.enterpriseEdition
    ? Edition.enterprise
    : Edition.community;

/// Throws [StateError] if the active edition is not enterprise.
///
/// Mirrors the native `requireEnterprise()` pattern.
void requireEnterprise(String capability) {
  if (activeEdition != Edition.enterprise) {
    throw StateError(
      '$capability is only available in the Enterprise Edition.',
    );
  }
}
