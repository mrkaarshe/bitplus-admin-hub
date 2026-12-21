import QRCode from 'qrcode';

const Android = () => (
  <svg className="android" viewBox="0 0 48 48" aria-hidden="true">
    <path d="M7 35a17 17 0 0 1 34 0z" /><path className="line" d="m13 12 5 8M35 12l-5 8" />
    <circle cx="17" cy="28.5" r="2" /><circle cx="31" cy="28.5" r="2" />
  </svg>
);

/** Download button plus a QR code for people reading on a computer. */
export default async function ApkDownload({ url, appUrl }: { url: string; appUrl: string }) {
  if (!url) {
    return (
      <div className="actions">
        <a className="btn orange" href={appUrl}>Open the app</a>
        <span className="soon">The Android download is coming soon.</span>
      </div>
    );
  }
  const qr = await QRCode.toString(url, { type: 'svg', margin: 0, color: { dark: '#070b1a', light: '#ffffff' } });
  return (
    <div className="get">
      <div className="qr" role="img" aria-label="QR code for the Android app" dangerouslySetInnerHTML={{ __html: qr }} />
      <div>
        <p><span className="on-phone">Get BitPlus on your Android phone</span><span className="on-desk">Scan with your phone, or download it here</span></p>
        <a className="btn white" href={url} download><Android />Download for Android</a>
        <a className="alt" href={appUrl}>or use it in your browser</a>
      </div>
    </div>
  );
}
