/// Helper utilities for creating properly typed streams for web platform.
library;

import 'dart:async';

import 'package:cbl/cbl.dart';

/// Creates an AsyncListenStream from a regular stream.
///
/// This wraps a regular stream to provide the [AsyncListenStream] interface
/// that the cbl package expects.
class SimpleAsyncListenStream<T> extends AsyncListenStream<T> {
  SimpleAsyncListenStream(this._stream, this._onCancel);

  final Stream<T> _stream;
  final Future<void> Function() _onCancel;
  final _listeningCompleter = Completer<void>();

  @override
  Future<void> get listening => _listeningCompleter.future;

  @override
  StreamSubscription<T> listen(
    void Function(T event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    // Complete listening immediately for simple streams
    if (!_listeningCompleter.isCompleted) {
      _listeningCompleter.complete();
    }

    return _stream.listen(
      onData,
      onError: onError,
      onDone: () {
        _onCancel();
        onDone?.call();
      },
      cancelOnError: cancelOnError,
    );
  }
}
