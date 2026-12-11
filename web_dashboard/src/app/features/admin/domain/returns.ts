import type { ReturnRequestModel, ReturnStatus } from './admin.models';

const STATUS_LABELS: Record<ReturnStatus, string> = {
  requested: 'Waiting for the shop',
  approved: 'Approved, waiting for the parcel',
  rejected: 'Declined by the shop',
  cancelled: 'Cancelled by the customer',
  shipped_back: 'On its way back',
  received: 'Received by the shop',
  refund_requested: 'Refund request opened',
  replacement_shipped: 'Replacement shipped',
};

const REASON_LABELS: Record<string, string> = {
  damaged: 'Arrived damaged',
  wrong_item: 'Wrong item',
  not_as_described: 'Not as described',
  changed_mind: 'Changed mind',
  other: 'Other',
};

/** "2 × Lamp, 1 × Shirt (M)" */
export function returnItemsLabel(item: ReturnRequestModel): string {
  return (item.items ?? [])
    .map(
      (line) =>
        `${line.quantity} × ${line.name}${line.variant_name ? ` (${line.variant_name})` : ''}`,
    )
    .join(', ');
}

export function returnStatusLabel(status: ReturnStatus): string {
  return STATUS_LABELS[status] ?? status;
}

/** "Refund · Arrived damaged" */
export function returnSummary(item: ReturnRequestModel): string {
  const kind = item.kind === 'exchange' ? 'Exchange' : 'Refund';
  return `${kind} · ${REASON_LABELS[item.reason] ?? item.reason}`;
}

const OPEN: readonly ReturnStatus[] = ['requested', 'approved', 'shipped_back', 'received'];

export function returnIsOpen(status: ReturnStatus): boolean {
  return OPEN.includes(status);
}

/** Whole days since the return last moved, for open returns that may be stuck. */
export function daysWaiting(item: ReturnRequestModel, now: Date = new Date()): number {
  const since = Date.parse(item.updated_at);
  if (Number.isNaN(since)) return 0;
  return Math.max(0, Math.floor((now.getTime() - since) / 86_400_000));
}
