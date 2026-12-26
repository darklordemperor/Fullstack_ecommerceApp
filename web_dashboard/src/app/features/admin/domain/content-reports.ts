import type {
  ContentReportReason,
  ContentReportTarget,
  ReportedContentModel,
} from './admin.models';

/** Reasons in display order, with their admin wording. */
export const REPORT_REASONS: readonly {
  readonly value: ContentReportReason;
  readonly label: string;
}[] = [
  { value: 'spam', label: 'Spam' },
  { value: 'offensive', label: 'Offensive' },
  { value: 'off_topic', label: 'Off-topic' },
  { value: 'personal_info', label: 'Personal information' },
  { value: 'other', label: 'Other' },
];

/** How the admin UI names a reported item's type, in lower case. */
export function reportTargetLabel(target: ContentReportTarget): string {
  switch (target) {
    case 'review':
      return 'review';
    case 'question':
      return 'question';
    case 'chat_message':
      return 'chat message';
    case 'shop_news':
      return 'shop news';
  }
}

/** The type as a row heading: 'Review', 'Question' or 'Chat message'. */
export function reportTargetTitle(target: ContentReportTarget): string {
  const label = reportTargetLabel(target);
  return label.charAt(0).toUpperCase() + label.slice(1);
}

export function reportReasonLabel(reason: string): string {
  return REPORT_REASONS.find((item) => item.value === reason)?.label ?? reason;
}

/** "2 × Spam · 1 × Personal information", most reported first. */
export function reasonSummary(reasons: ReportedContentModel['reasons']): string {
  return Object.entries(reasons)
    .filter(([, count]) => (count ?? 0) > 0)
    .sort(([a, x], [b, y]) => (y ?? 0) - (x ?? 0) || a.localeCompare(b))
    .map(([reason, count]) => `${count} × ${reportReasonLabel(reason)}`)
    .join(' · ');
}

/** The most reported reason, the default removal reason for the item. */
export function topReason(reasons: ReportedContentModel['reasons']): ContentReportReason {
  let best: ContentReportReason = 'other';
  let bestCount = 0;
  for (const { value } of REPORT_REASONS) {
    const count = reasons[value] ?? 0;
    if (count > bestCount) {
      best = value;
      bestCount = count;
    }
  }
  return best;
}
