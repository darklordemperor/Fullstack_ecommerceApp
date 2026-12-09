import { HttpErrorResponse } from '@angular/common/http';
import { DestroyRef, Injectable, computed, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import type { Subscription } from 'rxjs';

import { apiErrorMessage } from '../../../core/http/api-error-message';
import { AdminApiService } from '../data-access/admin-api.service';
import {
  bahtToSatang,
  formatBahtExact as formatBaht,
  satangToBahtInput,
} from '../domain/admin-display';
import type {
  PageMeta,
  RecordPayoutDraft,
  SellerPayoutAccountModel,
  SellerPayoutBalanceModel,
  SellerPayoutModel,
} from '../domain/admin.models';

/** Shortest and longest transfer reference the API accepts. */
export const PAYOUT_REFERENCE_MIN_LENGTH = 3;
export const PAYOUT_REFERENCE_MAX_LENGTH = 100;
/** Longest note the API accepts. */
export const PAYOUT_NOTE_MAX_LENGTH = 500;

/** Where loading the selected seller's payout account stands. */
export type PayoutAccountState = 'idle' | 'loading' | 'loaded' | 'missing' | 'error';

/** Plain messages for the API's payout error codes. */
const PAYOUT_ERROR_MESSAGES: Record<string, string> = {
  payout_exceeds_balance:
    "The amount is more than the seller's available balance. The balance may have " +
    'changed (a refund or another payout): reload and record a smaller amount.',
  payout_account_missing:
    'This seller has not added a payout account, so no payout can be recorded yet.',
  invalid_payout:
    'Check the payout: the amount must be more than 0, the transfer reference ' +
    `${PAYOUT_REFERENCE_MIN_LENGTH}–${PAYOUT_REFERENCE_MAX_LENGTH} characters and ` +
    `the note at most ${PAYOUT_NOTE_MAX_LENGTH} characters.`,
};

/** The API's error code (`{ error, code }` body), if any. */
function apiErrorCode(error: HttpErrorResponse): string {
  const body: unknown = error.error;
  if (typeof body === 'object' && body !== null && 'code' in body) {
    const code = (body as Record<string, unknown>)['code'];
    if (typeof code === 'string') return code;
  }
  return '';
}

/**
 * Seller payout balances, the record-payout form and payout history. Payouts
 * are recorded, never executed: the admin transfers the money off-platform
 * first and enters the bank's transfer reference here.
 */
@Injectable()
export class AdminPayoutsStore {
  private readonly api = inject(AdminApiService);
  private readonly destroyRef = inject(DestroyRef);
  private balanceRequest?: Subscription;
  private historyRequest?: Subscription;
  private accountRequest?: Subscription;

  readonly error = signal('');
  readonly notice = signal('');
  readonly balancesLoading = signal(false);
  readonly historyLoading = signal(false);
  readonly recording = signal(false);

  readonly balances = signal<SellerPayoutBalanceModel[]>([]);
  readonly balanceMeta = signal<PageMeta>(emptyMeta());
  readonly payouts = signal<SellerPayoutModel[]>([]);
  readonly payoutMeta = signal<PageMeta>(emptyMeta());
  /** The seller whose history is shown; null shows every seller's payouts. */
  readonly historySeller = signal<SellerPayoutBalanceModel | null>(null);

  /** The seller the record-payout form is open for. */
  readonly selected = signal<SellerPayoutBalanceModel | null>(null);
  readonly account = signal<SellerPayoutAccountModel | null>(null);
  readonly accountState = signal<PayoutAccountState>('idle');
  readonly accountError = signal('');
  readonly amountBaht = signal('');
  readonly reference = signal('');
  readonly note = signal('');

  /** The typed amount in satang, or null when it is not a valid amount. */
  readonly amountSatang = computed(() => bahtToSatang(this.amountBaht()));
  readonly canRecord = computed(() => this.accountState() === 'loaded' && !this.recording());

  loadBalances(page = 1): void {
    this.balancesLoading.set(true);
    this.balanceRequest?.unsubscribe();
    this.balanceRequest = this.api
      .payoutBalances(page)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.balances.set(result.items);
          this.balanceMeta.set(result.meta);
          this.balancesLoading.set(false);
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to load payout balances.'));
          this.balancesLoading.set(false);
        },
      });
  }

  loadHistory(page = 1): void {
    this.historyLoading.set(true);
    this.historyRequest?.unsubscribe();
    this.historyRequest = this.api
      .payouts(page, this.historySeller()?.seller_id ?? '')
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.payouts.set(result.items);
          this.payoutMeta.set(result.meta);
          this.historyLoading.set(false);
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to load payout history.'));
          this.historyLoading.set(false);
        },
      });
  }

  /** Reloads the current balance page and the history. */
  refresh(): void {
    this.error.set('');
    this.loadBalances(this.balanceMeta().page);
    this.loadHistory(this.payoutMeta().page);
  }

  /** Shows one seller's payouts, or every seller's for null. */
  showHistoryFor(balance: SellerPayoutBalanceModel | null): void {
    this.historySeller.set(balance);
    this.loadHistory(1);
  }

  /**
   * Opens the form for a seller: loads the full payout account (an audited
   * read) and prefills the amount with the whole available balance.
   */
  openRecordForm(balance: SellerPayoutBalanceModel): void {
    this.selected.set(balance);
    this.amountBaht.set(satangToBahtInput(balance.available_satang));
    this.reference.set('');
    this.note.set('');
    this.error.set('');
    this.notice.set('');
    this.account.set(null);
    this.accountError.set('');
    this.accountState.set('loading');
    this.accountRequest?.unsubscribe();
    this.accountRequest = this.api
      .sellerPayoutAccount(balance.seller_id)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (account) => {
          this.account.set(account);
          this.accountState.set('loaded');
        },
        error: (error: HttpErrorResponse) => {
          if (error.status === 404) {
            this.accountState.set('missing');
            return;
          }
          this.accountError.set(apiErrorMessage(error, 'Unable to load the payout account.'));
          this.accountState.set('error');
        },
      });
  }

  closeRecordForm(): void {
    this.accountRequest?.unsubscribe();
    this.selected.set(null);
    this.account.set(null);
    this.accountState.set('idle');
    this.accountError.set('');
  }

  /** Checks the form, asks for confirmation and records the payout. */
  recordPayout(): void {
    const seller = this.selected();
    const account = this.account();
    if (!seller || !account) return;
    const amount = this.amountSatang();
    const reference = this.reference().trim();
    const note = this.note().trim();
    if (amount === null || amount <= 0) {
      this.error.set('Enter an amount in baht greater than 0, with at most two decimals.');
      return;
    }
    if (amount > seller.available_satang) {
      this.error.set(PAYOUT_ERROR_MESSAGES['payout_exceeds_balance']);
      return;
    }
    if (
      reference.length < PAYOUT_REFERENCE_MIN_LENGTH ||
      reference.length > PAYOUT_REFERENCE_MAX_LENGTH
    ) {
      this.error.set(
        `Enter the bank transfer reference (${PAYOUT_REFERENCE_MIN_LENGTH}–` +
          `${PAYOUT_REFERENCE_MAX_LENGTH} characters).`,
      );
      return;
    }
    if (note.length > PAYOUT_NOTE_MAX_LENGTH) {
      this.error.set(`Keep the note to ${PAYOUT_NOTE_MAX_LENGTH} characters.`);
      return;
    }
    const confirmed = window.confirm(
      `Record a payout of ${formatBaht(amount)} to ${seller.seller_name} ` +
        `(${account.bank_name} ${account.account_number}, reference ${reference})?\n\n` +
        'Only confirm after the bank transfer is done: this records the payout, it does not send money.',
    );
    if (!confirmed) return;

    const draft: RecordPayoutDraft = {
      seller_id: seller.seller_id,
      amount_satang: amount,
      reference,
      note,
    };
    this.error.set('');
    this.recording.set(true);
    this.api
      .recordPayout(draft)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (payout) => {
          this.recording.set(false);
          this.notice.set(
            `Recorded a payout of ${formatBaht(payout.amount_satang)} to ` +
              `${payout.seller_name} (reference ${payout.reference}).`,
          );
          this.closeRecordForm();
          this.loadBalances(this.balanceMeta().page);
          this.loadHistory(1);
        },
        error: (error: HttpErrorResponse) => {
          const code = apiErrorCode(error);
          this.error.set(
            PAYOUT_ERROR_MESSAGES[code] ?? apiErrorMessage(error, 'Unable to record the payout.'),
          );
          this.recording.set(false);
          if (code === 'payout_account_missing') this.accountState.set('missing');
        },
      });
  }
}

function emptyMeta(): PageMeta {
  return { page: 1, limit: 50, total: 0, total_pages: 0 };
}
