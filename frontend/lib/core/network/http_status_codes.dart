/// The HTTP status codes the app decides on.
abstract final class HttpStatusCodes {
  /// How the app counts a request that got no answer.
  static const none = 0;
  static const ok = 200;
  static const multipleChoices = 300;
  static const notModified = 304;
  static const badRequest = 400;
  static const unauthorized = 401;
  static const notFound = 404;
  static const conflict = 409;
  static const tooManyRequests = 429;
  static const internalServerError = 500;

  static bool isSuccess(int code) => code >= ok && code < badRequest;

  static bool isServerError(int code) => code >= internalServerError;
}
