import type { Metadata, Viewport } from 'next';
import localFont from 'next/font/local';
import type { ReactNode } from 'react';
import './globals.css';

const poppins = localFont({
  variable: '--font',
  src: [
    { path: './fonts/Poppins-Regular.ttf', weight: '400' },
    { path: './fonts/Poppins-Medium.ttf', weight: '500' },
    { path: './fonts/Poppins-SemiBold.ttf', weight: '600' },
  ],
});

export const metadata: Metadata = {
  title: 'BitPlus: exchange dollars and USDT',
  description:
    'Exchange dollars and USDT from your phone. Pay with EVC Plus or eDahab and receive your money where you want it.',
};

export const viewport: Viewport = { themeColor: '#070b1a' };

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="en" className={poppins.variable}>
      <body>{children}</body>
    </html>
  );
}
