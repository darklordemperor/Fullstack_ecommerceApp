import { HttpClient } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable, map } from 'rxjs';

import { API_BASE_URL } from '../../../core/config/api-base-url';
import type { ApiEnvelope } from '../../../core/http/api-envelope';
import type { LoginResult } from '../domain/login-result.model';

@Injectable({ providedIn: 'root' })
export class AuthApiService {
  private readonly http = inject(HttpClient);
  private readonly baseUrl = inject(API_BASE_URL);

  login(email: string, password: string, code = ''): Observable<LoginResult> {
    return this.http
      .post<ApiEnvelope<LoginResult>>(`${this.baseUrl}/auth/login`, {
        email,
        password,
        ...(code && { two_factor_code: code }),
      })
      .pipe(map((response) => response.data));
  }
}
