/// URL for Couchbase Lite JS query limitation documentation.
const cblJsQueryLimitationsUrl =
    'https://docs.couchbase.com/couchbase-lite-javascript/current/'
    'query-n1ql-mobile.html';

/// URL for Couchbase Lite JS general documentation.
const cblJsDocsUrl =
    'https://docs.couchbase.com/couchbase-lite-javascript/current/index.html';

/// Throws [UnsupportedError] for features not available on web.
///
/// Mirrors the pattern of `requireEnterprise()` for edition-gated features
/// in the native `cbl` package.
Never requireNative(String capability) => throw UnsupportedError(
  '$capability is not supported on web. '
  'See $cblJsDocsUrl',
);

/// Throws [UnsupportedError] for query features not available on web,
/// with a link to the query limitations documentation.
Never requireNativeQuery(String capability) => throw UnsupportedError(
  '$capability is not supported in Couchbase Lite for JavaScript. '
  'See $cblJsQueryLimitationsUrl',
);
