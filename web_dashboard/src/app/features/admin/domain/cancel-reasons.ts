const LABELS: Record<string, string> = {
  changed_mind: 'Changed mind',
  wrong_item: 'Picked the wrong item',
  wrong_address: 'Wrong address',
  found_cheaper: 'Found it cheaper',
  shipping_cost: 'Delivery costs too much',
  payment_problem: 'Could not pay',
  other: 'Other',
  expired: 'Not paid in time',
  payment_failed: 'Payment refused',
  not_given: 'No reason given',
};

/** What the API's reason for a cancelled order means. */
export function cancelReasonLabel(reason: string): string {
  return LABELS[reason] ?? reason;
}
