/// Runs one store's writes in order, even when a previous write failed.
class WriteQueue {
  Future<void> _pending = Future<void>.value();

  Future<T> enqueue<T>(Future<T> Function() change) {
    final write = _pending.then((_) => change());
    // Only the caller of this write should receive its error.
    _pending = write.then<void>((_) {}, onError: (Object _) {});
    return write;
  }
}
