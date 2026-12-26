import { CommonModule } from '@angular/common';
import { ChangeDetectionStrategy, Component, inject, input, output, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';

import type { UserModel } from '../../../shared/domain/user.model';
import { ADMIN_SEARCH_MAX_LENGTH, AdminDashboardStore } from '../application/admin-dashboard.store';
import { formatSatang } from './admin-view';
import { AdminOperationsTabComponent } from './tabs/admin-operations-tab.component';
import { AdminOrdersTabComponent } from './tabs/admin-orders-tab.component';
import { AdminProductsTabComponent } from './tabs/admin-products-tab.component';
import { AdminSalesTabComponent } from './tabs/admin-sales-tab.component';
import { AdminUsersTabComponent } from './tabs/admin-users-tab.component';

type DashboardTab = 'users' | 'products' | 'orders' | 'sales' | 'operations';

@Component({
  selector: 'app-admin-dashboard',
  imports: [
    CommonModule,
    FormsModule,
    AdminUsersTabComponent,
    AdminProductsTabComponent,
    AdminOrdersTabComponent,
    AdminSalesTabComponent,
    AdminOperationsTabComponent,
  ],
  providers: [AdminDashboardStore],
  templateUrl: './admin-dashboard.component.html',
  styleUrl: './admin-dashboard.component.css',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminDashboardComponent {
  readonly store = inject(AdminDashboardStore);
  readonly searchMaxLength = ADMIN_SEARCH_MAX_LENGTH;
  readonly admin = input.required<UserModel>();
  readonly logoutRequested = output<void>();
  readonly activeTab = signal<DashboardTab>('users');
  readonly formatSatang = formatSatang;

  constructor() {
    this.store.loadDashboard();
  }

  show(tab: DashboardTab): void {
    this.activeTab.set(tab);
    this.store.openTab(tab);
  }

  logout(): void {
    this.store.reset();
    this.activeTab.set('users');
    this.logoutRequested.emit();
  }
}
