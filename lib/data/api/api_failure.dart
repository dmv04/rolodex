sealed class ApiFailure implements Exception {
  const ApiFailure(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

final class NetworkFailure extends ApiFailure {
  const NetworkFailure([super.message = 'Нет соединения с интернетом']);
}

final class TimeoutFailure extends ApiFailure {
  const TimeoutFailure([super.message = 'Сервер не ответил вовремя']);
}

final class ServerFailure extends ApiFailure {
  const ServerFailure(this.statusCode) : super('Сервер временно недоступен');
  final int statusCode;
}

final class RequestFailure extends ApiFailure {
  const RequestFailure(this.statusCode, super.message);
  final int statusCode;
}

final class ParseFailure extends ApiFailure {
  const ParseFailure([super.message = 'Сервер вернул неожиданный ответ']);
}
