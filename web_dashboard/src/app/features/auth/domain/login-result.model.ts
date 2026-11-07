import type { UserModel } from '../../../shared/domain/user.model';

export interface LoginResult {
  readonly token: string;
  readonly refresh_token: string;
  readonly user: UserModel;
}
