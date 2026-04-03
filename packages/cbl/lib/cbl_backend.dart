/// API for implementing custom database backends (e.g., web).
///
/// This library exports the internal types needed to create platform-specific
/// [DocumentDelegate] implementations and register them via [CblBackend].
///
/// Not intended for end-user application code.
library;

export 'src/document/array.dart' show ArrayInterfaceMixin;
export 'src/document/common.dart' show CblConversions, coerceObject;
export 'src/document/dictionary.dart'
    show DictionaryInterfaceMixin, MutableDictionaryInterfaceMixin;
export 'src/document/document.dart'
    show DelegateDocument, DocumentDelegate, MutableDelegateDocument;
export 'src/document/fragment.dart'
    show DocumentFragmentImpl, FragmentImpl, MutableFragmentImpl;
export 'src/document/new_document_delegate.dart'
    show DocumentMContext, NewDocumentDelegate;
export 'src/query/result.dart' show ResultInterfaceMixin;
export 'src/replication/configuration.dart'
    show InternalReplicatorConfiguration;
export 'src/support/backend.dart'
    show AsyncDatabaseBackend, AsyncReplicatorBackend, CblBackend;
export 'src/typed_data/adapter.dart' show TypedDataAdapter;
