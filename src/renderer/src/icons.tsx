import type { ReactNode } from 'react';

// Own line icons on a 24 px grid.
const P = {
  files: <><path d="M4 6a2 2 0 0 1 2-2h4l2 2h6a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2z" /><path d="M8 12h8M8 16h5" /></>,
  search: <><circle cx="10.5" cy="10.5" r="6" /><path d="m15 15 5 5" /></>,
  boards: <><rect x="6" y="6" width="12" height="12" rx="1.5" /><path d="M10 10h4v4h-4zM9 6V3M15 6V3M9 21v-3M15 21v-3M6 9H3M6 15H3M21 9h-3M21 15h-3" /></>,
  libraries: <><path d="M5 4h3v16H5zM10 4h3v16h-3z" /><path d="m15.5 5 3-.8 3 15-3 .8z" /></>,
  memory: <><path d="M4 20V4M4 20h16" /><rect x="7" y="11" width="3" height="6" /><rect x="12" y="7" width="3" height="10" /><rect x="17" y="13" width="3" height="4" /></>,
  settings: <><circle cx="12" cy="12" r="3" /><path d="M12 3v3M12 18v3M3 12h3M18 12h3M5.6 5.6l2.1 2.1M16.3 16.3l2.1 2.1M18.4 5.6l-2.1 2.1M7.7 16.3l-2.1 2.1" /></>,
  lab: <><path d="M10 3h4M11 3v6l-5.500 9A2 2 0 0 0 7.300 21h9.400a2 2 0 0 0 1.800-3L13 9V3" /><path d="M8.500 15h7" /></>,
  pins: <><rect x="8" y="4" width="8" height="16" rx="1.500" /><path d="M8 8H4M8 12H4M8 16H4M16 8h4M16 12h4M16 16h4" /></>,
  hammer: <><path d="m13 8 3 3-8.500 8.500a2.100 2.100 0 0 1-3-3z" /><path d="M11 6l3-2.500 6.500 6.500L18 13z" /></>,
  chipin: <><rect x="7" y="12" width="10" height="8" rx="1.500" /><path d="M12 3v6M9.500 6.800 12 9.300l2.500-2.500M7 15H4M7 18H4M17 15h3M17 18h3" /></>,
  wave: <path d="M3 12h4l2.500-7 4.500 14 2.500-7H21" />,
  play: <path d="M8 5.500v13l10.500-6.500z" />, pause: <path d="M9 6v12M15 6v12" />,
  bug: <><rect x="8" y="8" width="8" height="11" rx="4" /><path d="M9.500 8a2.500 2.500 0 0 1 5 0M12 11v8M8 12H4M8 16l-3 2M16 12h4M16 16l3 2M8.500 9.500 6 7M15.500 9.500 18 7" /></>,
  over: <><path d="M4 12a8 8 0 0 1 14-4l2 3M20 6v5h-5" /><circle cx="12" cy="17" r="2" /></>, into: <><path d="M12 3v9M8 8.500l4 4 4-4" /><circle cx="12" cy="18" r="2" /></>, out: <><path d="M12 12V3M8 6.500l4-4 4 4" /><circle cx="12" cy="18" r="2" /></>,
  detach: <><path d="M13 5H5v14h14v-8" /><path d="M15 4h5v5M20 4l-8 8" /></>,
  check: <path d="m5 12.5 4.5 4.5L19 7.5" />,
  upload: <path d="M4 12h14M12.5 6l6 6-6 6" />,
  stop: <rect x="7" y="7" width="10" height="10" rx="1" />,
  usb: <><path d="M12 3v14M12 17a2 2 0 1 0 0 4 2 2 0 0 0 0-4M9.5 5.500 12 3l2.500 2.500M12 14l-5-3V8.500M12 11.500l5-3V6" /></>,
  file: <><path d="M7 3h7l4 4v14H7z" /><path d="M14 3v4h4" /></>,
  folder: <path d="M4 6a1.500 1.500 0 0 1 1.500-1.500H10l2 2h6.500A1.500 1.500 0 0 1 20 8v9.500a1.500 1.500 0 0 1-1.500 1.500h-13A1.500 1.500 0 0 1 4 17.500z" />,
  newFile: <><path d="M13 3H6v18h6M13 3l4 4v4M13 3v4h4M17 15v6M14 18h6" /></>,
  newFolder: <><path d="M20 12V8a1.500 1.500 0 0 0-1.500-1.500H12l-2-2H5.500A1.500 1.500 0 0 0 4 6v11.500A1.500 1.500 0 0 0 5.500 19H12M17 15v6M14 18h6" /></>,
  refresh: <><path d="M19 12a7 7 0 1 1-2-4.900L19 9" /><path d="M19 4.500V9h-4.500" /></>,
  close: <path d="m7 7 10 10M17 7 7 17" />,
  take: <><path d="M12 4v10m-4-4 4 4 4-4" /><path d="M5 19h14" /></>, right: <path d="m10 7 5 5-5 5" />, down: <path d="m7 10 5 5 5-5" />,
  pin: <path d="M9 4h6l-1 6 3 3H7l3-3zM12 13v7" />,
  warn: <><path d="M12 4 3 19h18z" /><path d="M12 10v4M12 16.500v.5" /></>,
  split: <><rect x="4" y="5" width="16" height="14" rx="1.500" /><path d="M12 5v14" /></>,
  undo: <><path d="M5 9h9a5 5 0 0 1 0 10H8" /><path d="M8.500 5.500 5 9l3.500 3.500" /></>,
  git: <><circle cx="7" cy="6" r="2" /><circle cx="7" cy="18" r="2" /><circle cx="17" cy="9" r="2" /><path d="M7 8v8M17 11c0 3.500-6 2.500-9.500 5.200" /></>,
  bulb: <><path d="M9 17h6M10 20h4M8.500 14.500a5.500 5.500 0 1 1 7 0c-.600.500-1 1.200-1 2.500h-5c0-1.300-.400-2-1-2.500z" /></>,
  more: <><circle cx="6" cy="12" r="1.200" /><circle cx="12" cy="12" r="1.200" /><circle cx="18" cy="12" r="1.200" /></>,
  learn: <><path d="m2.500 9.500 9.500-4.500 9.500 4.500-9.500 4.500z" /><path d="M6.500 11.500V16c1.500 1.500 3.300 2.200 5.500 2.200s4-.700 5.500-2.200v-4.500M21.500 9.500V15" /></>,
  help: <><circle cx="12" cy="12" r="8.5" /><path d="M9.700 9.600a2.400 2.400 0 1 1 3.400 2.200c-.800.400-1.100.900-1.100 1.700M12 16.600v.4" /></>,
  error: <><circle cx="12" cy="12" r="8" /><path d="m9 9 6 6M15 9l-6 6" /></>,
} satisfies Record<string, ReactNode>;
export type IconName = keyof typeof P;
export const Icon = ({ name, size = 18 }: { name: IconName; size?: number }) => (
  <svg className="icon" width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">{P[name]}</svg>
);
