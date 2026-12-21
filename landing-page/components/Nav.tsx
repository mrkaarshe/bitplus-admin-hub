'use client';

import { useEffect, useState } from 'react';

const LINKS = [
  ['#services', 'Services'],
  ['#how', 'How it works'],
  ['#questions', 'Questions'],
  ['#contact', 'Contact'],
];

export default function Nav({ appUrl }: { appUrl: string }) {
  const [open, setOpen] = useState(false);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && setOpen(false);
    document.addEventListener('keydown', onKey);
    return () => document.removeEventListener('keydown', onKey);
  }, []);

  return (
    <header className="nav">
      <a className="logo" href="#top" aria-label="BitPlus home">
        <img src="/img/logo_icon.png" alt="BitPlus" width={800} height={310} />
      </a>
      <nav id="menu" className={open ? 'open' : ''} aria-label="Page">
        {LINKS.map(([href, text]) => (
          <a key={href} href={href} onClick={() => setOpen(false)}>{text}</a>
        ))}
      </nav>
      <a className="btn white small" href={appUrl}>Open the app</a>
      <button
        className="burger" type="button" aria-label="Menu"
        aria-expanded={open} aria-controls="menu" onClick={() => setOpen(!open)}
      >
        <i /><i />
      </button>
    </header>
  );
}
