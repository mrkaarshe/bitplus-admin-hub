/** Page settings, read from the environment on every request (see .env.example). */
export function settings() {
  const env = process.env;
  return {
    backendUrl: env.BACKEND_URL || 'http://localhost:8080',
    appUrl: env.APP_URL || 'http://localhost:8090',
    apkUrl: env.APK_URL || '',
    phone: env.CONTACT_PHONE || '',
    email: env.CONTACT_EMAIL || '',
  };
}
