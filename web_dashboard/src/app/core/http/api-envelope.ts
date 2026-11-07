export interface ApiEnvelope<T> {
  readonly data: T;
  readonly message?: string;
  readonly error?: unknown;
}
