// FB-INV-014 weekly summary e-mail (DATA spec B3, SEC S2) – the `node -e` program of a one-off worker container,
// started ONLY by bin/landing-events-weekly.sh (`dc run --rm --no-deps -T --entrypoint node worker --input-type=module
// -e "<this file>"`). Same SMTP path as the worker and bin/mail-test.sh (mail-test.mjs): Google Workspace relay by
// the VPS IP, same nodemailer options, same credential lookup.
// Recipient: the shared OTTIMO mailbox = EMAIL_FROM of the stack's .env (the address the worker already sends from).
// It is read here from the container environment and never printed; no address comes from argv or stdin.
// stdin: one JSON object {subject, text, html} – numbers, Vietnam days and group names only.
// Prints ONE line: "weekly-mail: sent" | "weekly-mail: failed (<code>)". Exit 0 sent, 1 SMTP failure, 2 bad input.
import { createRequire } from 'node:module';
import { EnvCredentialProvider } from '@ottimo/integrations/common';
import {
  createSmtpTransport,
  isEmailAddress,
  mapSmtpError,
  smtpConfigFromCredentials,
} from '@ottimo/integrations/notification';

const out = (s, code) => {
  console.log(`weekly-mail: ${s}`);
  process.exit(code);
};

// SEC FB-R5-SEC-OPSW-S4: a setup error (config, credentials, transport) prints the one known line, never a stack.
let env;
try {
  const require = createRequire(`${process.cwd()}/`);
  const { resolveFileSecrets } = require('./dist/config.js');
  env = resolveFileSecrets(process.env);
} catch {
  out('failed (setup)', 1);
}
if ((env.EMAIL_PROVIDER ?? '').trim() !== 'smtp') out('failed (EMAIL_PROVIDER is not smtp)', 2);

let raw = '';
for await (const chunk of process.stdin) {
  raw += chunk.toString('utf8');
  if (raw.length > 65536) out('failed (input too large)', 2);
}
let msg;
try {
  msg = JSON.parse(raw);
} catch {
  out('failed (input is not JSON)', 2);
}
const isText = (v, max) => typeof v === 'string' && v.length > 0 && v.length <= max;
if (
  !isText(msg?.subject, 200) ||
  /[\r\n]/.test(msg.subject) ||
  !isText(msg?.text, 16384) ||
  !isText(msg?.html, 49152)
)
  out('failed (input shape)', 2);

const to = (env.EMAIL_FROM ?? '').trim();
if (!isEmailAddress(to)) out('failed (EMAIL_FROM missing or invalid)', 2);
let cfg;
let transport;
try {
  const hasSmtpVars = Object.entries(env).some(
    ([k, v]) => k.startsWith('EMAIL_SMTP_') && (v ?? '').trim() !== '',
  );
  const creds = hasSmtpVars ? await new EnvCredentialProvider(env).get('env:EMAIL_SMTP') : {};
  cfg = smtpConfigFromCredentials(creds, env.EMAIL_FROM ? { from: env.EMAIL_FROM } : {});
  transport = createSmtpTransport(cfg);
} catch {
  out('failed (setup)', 1);
}

try {
  await transport.sendMail({
    from: { name: cfg.fromName, address: cfg.from },
    to,
    subject: msg.subject,
    text: msg.text,
    html: msg.html,
    messageId: `<landing-weekly-${Date.now()}@${cfg.from.split('@')[1]}>`,
    headers: { 'Auto-Submitted': 'auto-generated' },
  });
  out('sent', 0);
} catch (err) {
  out(`failed (${mapSmtpError(err).code})`, 1);
} finally {
  transport.close?.();
}
