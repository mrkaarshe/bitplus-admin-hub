import ApkDownload from '@/components/ApkDownload';
import Calculator from '@/components/Calculator';
import Nav from '@/components/Nav';
import { loadRates } from '@/lib/rates';
import { settings } from '@/lib/settings';

// The settings come from the environment at run time, not at build time.
export const dynamic = 'force-dynamic';

const QUESTIONS = [
  ['Which network do you use for USDT?', 'TRC20. Check the address twice: USDT sent to a wrong address or network cannot be recovered.'],
  ['How much is the fee?', 'A percentage of the amount you send. The calculator above and the app both show it before you exchange.'],
  ['When do I receive my money?', 'After our team confirms that your payment has arrived. You can follow the status of your exchange in the app.'],
  ['Can I cancel an exchange?', 'If you have not sent the money yet, do not send it and do not confirm. If you have already sent it, contact support right away.'],
  ['How do I keep my account safe?', 'Never share your PIN. BitPlus staff will not ask for your app PIN or your EVC PIN.'],
];

export default async function Home() {
  const { backendUrl, appUrl, apkUrl, phone, email } = settings();
  const rates = await loadRates(backendUrl);
  const tel = 'tel:' + phone.replace(/[^+\d]/g, '');

  return (
    <>
      <a className="skip" href="#main">Skip to content</a>
      <Nav appUrl={appUrl} />

      <main id="main">
        <section className="hero" id="top">
          <div className="sun" aria-hidden="true" />
          <div className="words">
            <h1>Dollars and USDT, exchanged from your phone</h1>
            <p>Pay with EVC Plus or eDahab and receive USDT in your wallet. Or send USDT and receive dollars.</p>
            <ApkDownload url={apkUrl} appUrl={appUrl} />
          </div>
          <div className="stage">
            <div className="chip" aria-hidden="true"><i className="usdt">₮</i><span>Sent to your wallet<b>98.00 USDT</b></span></div>
            <div className="phone"><Calculator rates={rates} appUrl={appUrl} /></div>
          </div>
        </section>

        <section className="band" id="services">
          <div className="head"><h2>Everything an exchange needs, in one app</h2></div>
          <div className="bento">
            <article className="wide orange-card">
              <div><h3>Exchange in both directions</h3>
                <p>Turn dollars into USDT, or USDT into dollars. The steps are the same either way.</p></div>
              <div className="orbit" aria-hidden="true">
                <i className="usd">$</i>
                <svg viewBox="0 0 120 80"><path d="M8 28h96M88 12l18 16-18 16" /><path d="M112 58H16M32 42 14 58l18 16" /></svg>
                <i className="usdt">₮</i>
              </div>
            </article>
            <article className="dark-card">
              <h3>Pay the way you already do</h3>
              <p>The app prepares the code. You only enter your PIN.</p>
              <div className="ways" aria-hidden="true">
                <span>EVC Plus<code>*712*…*100#</code></span><span>eDahab<code>*110*…*100#</code></span><span>USDT<code>TRC20</code></span>
              </div>
            </article>
            <article className="plain-card">
              <h3>See the fee first</h3>
              <p>You know what you send and what you receive before you confirm.</p>
              <div className="split" aria-hidden="true"><i /><span>You</span><span>Fee</span></div>
            </article>
            <article className="wide plain-card">
              <div><h3>Follow every step</h3>
                <p>A person on the BitPlus team checks each payment, and the app shows you where your exchange is.</p></div>
              <ul className="track" aria-hidden="true">
                <li className="ok">You paid</li><li className="ok">We verified it</li><li className="now">We are sending yours</li><li>Completed</li>
              </ul>
            </article>
          </div>
        </section>

        <section className="band how" id="how">
          <div className="head"><h2>Four steps, from sign-up to money received</h2></div>
          <ol>
            <li><h3>Register</h3><p>Enter your name, phone number and a PIN. Then add where you want to receive your money.</p>
              <div className="mini" aria-hidden="true"><span>+252 61 •••••••</span><span>PIN ••••</span><span className="go">Register</span></div></li>
            <li><h3>Enter the amount</h3><p>Type how much to exchange, choose how you will pay, and create the transaction.</p>
              <div className="mini" aria-hidden="true"><span className="big">100 <em>USD</em></span><span className="pick">EVC Plus <em>✓</em></span><span>eDahab</span></div></li>
            <li><h3>Send and confirm</h3><p>Tap the payment method to send the money. Once it has left your account, tap <b>Confirm &amp; Pay</b>.</p>
              <div className="mini" aria-hidden="true"><span className="code">*712*…*100#</span><span>Enter your PIN</span><span className="go green">Confirm &amp; Pay</span></div></li>
            <li><h3>Receive your money</h3><p>We verify the payment and send your money. The app notifies you at each step.</p>
              <div className="mini done" aria-hidden="true">
                <svg viewBox="0 0 64 64"><circle cx="32" cy="32" r="30" /><path d="m19 33 9 9 18-20" /></svg><strong>98.00 USDT</strong><span>Completed</span>
              </div></li>
          </ol>
        </section>

        <section className="band faq" id="questions">
          <div className="side">
            <h2>Common questions</h2>
            <p>Need something else? Talk to our team.</p>
            {phone && <a className="btn ink" href={tel}>{phone}</a>}
          </div>
          <div className="list">
            {QUESTIONS.map(([question, answer], i) => (
              <details key={question} open={i === 0}><summary>{question}</summary><p>{answer}</p></details>
            ))}
          </div>
        </section>

        <section className="cta">
          <div className="sun" aria-hidden="true" />
          <h2>Make your first exchange</h2>
          <div className="actions">
            {apkUrl && <a className="btn white" href={apkUrl} download>Download for Android</a>}
            <a className={apkUrl ? 'btn glass' : 'btn white'} href={appUrl}>Open the app</a>
          </div>
        </section>
      </main>

      <footer id="contact">
        <div className="brand">
          <img src="/img/logo_icon.png" alt="BitPlus" width={800} height={310} />
          <p>Dollar and USDT exchange in Somalia.</p>
        </div>
        <div><h2>Page</h2><a href="#services">Services</a><a href="#how">How it works</a><a href="#questions">Questions</a></div>
        <div><h2>Contact</h2>
          {phone && <a href={tel}>{phone}</a>}
          {email && <a href={`mailto:${email}`}>{email}</a>}
          <span>Mogadishu, Somalia</span></div>
        <p className="copy">© {new Date().getFullYear()} Jaycon. All rights reserved.</p>
      </footer>
    </>
  );
}
