import React from 'react';

/** Non-clickable sponsored inventory placeholder. Advertisers/creatives are not opened from this slot. */
export default function AdPlacement({ placement, compact = false }: { placement: string; compact?: boolean }) {
  return <aside className={`circle-panda-ad-slot${compact ? ' compact' : ''}`} aria-label={`Sponsored placement: ${placement}`} data-ad-placement={placement}>
    <span className="circle-panda-ad-label">SPONSORED</span>
    <div className="circle-panda-ad-inner"><span className="circle-panda-ad-icon">▧</span><div><strong>Ad space</strong><small>{placement.replace(/[-_]/g, ' ')}</small></div></div>
  </aside>;
}
