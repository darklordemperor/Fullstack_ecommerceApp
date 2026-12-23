import { NgClass } from '@angular/common';
import { ChangeDetectionStrategy, Component, computed, inject, input } from '@angular/core';
import { FormsModule } from '@angular/forms';

import type { UserModel } from '../../../../shared/domain/user.model';
import { AdminDashboardStore } from '../../application/admin-dashboard.store';
import type { AdminAccessLevel } from '../../domain/admin.models';
import { userInitials } from '../admin-view';
import { AdminTwoFactorPanelComponent } from './admin-two-factor-panel.component';

@Component({
  selector: 'app-admin-users-tab',
  imports: [AdminTwoFactorPanelComponent, FormsModule, NgClass],
  templateUrl: './admin-users-tab.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminUsersTabComponent {
  readonly store = inject(AdminDashboardStore);
  readonly admin = input.required<UserModel>();
  readonly canManageAdmins = computed(() => this.admin().role.includes('admin_manager'));
  readonly initials = userInitials;
  readonly accessOptions: readonly { value: AdminAccessLevel; label: string; help: string }[] = [
    {
      value: 'admin',
      label: 'Admin',
      help: 'Moderation and operations, without account management.',
    },
    {
      value: 'admin_manager',
      label: 'Admin manager',
      help: 'Can also create admins and change their access.',
    },
    {
      value: 'none',
      label: 'No admin access',
      help: 'Signs them out everywhere; the account stays as a customer.',
    },
  ];
}
