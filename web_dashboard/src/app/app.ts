import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import { AdminDashboardComponent } from './features/admin/presentation/admin-dashboard.component';
import { AuthStore } from './features/auth/application/auth.store';
import { AdminLoginComponent } from './features/auth/presentation/admin-login.component';
import { SellerDashboardComponent } from './features/seller/presentation/seller-dashboard.component';

@Component({
  selector: 'app-root',
  imports: [AdminDashboardComponent, AdminLoginComponent, SellerDashboardComponent],
  templateUrl: './app.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class App {
  protected readonly auth = inject(AuthStore);
}
