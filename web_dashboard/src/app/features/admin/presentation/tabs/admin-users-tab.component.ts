import { NgClass } from '@angular/common';
import { ChangeDetectionStrategy, Component, computed, inject, input } from '@angular/core';
import { FormsModule } from '@angular/forms';

import type { UserModel } from '../../../../shared/domain/user.model';
import { AdminDashboardStore } from '../../application/admin-dashboard.store';
import { userInitials } from '../admin-view';

@Component({
  selector: 'app-admin-users-tab',
  imports: [FormsModule, NgClass],
  templateUrl: './admin-users-tab.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminUsersTabComponent {
  readonly store = inject(AdminDashboardStore);
  readonly admin = input.required<UserModel>();
  readonly canManageAdmins = computed(() => this.admin().role.includes('admin_manager'));
  readonly initials = userInitials;
}
