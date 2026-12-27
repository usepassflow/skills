import '@passflow/react/dist/style.css';
import { LoginButton, PassflowProvider } from '@passflow/react';
import type { ReactNode } from 'react';

// Both values are public: Vite puts every VITE_ variable into the browser bundle. Nothing secret goes in VITE_.
const passflowUrl: string | undefined = import.meta.env.VITE_PASSFLOW_URL;
const passflowAppId: string | undefined = import.meta.env.VITE_PASSFLOW_APP_ID;
if (!passflowUrl || !passflowAppId) {
  throw new Error('VITE_PASSFLOW_URL and VITE_PASSFLOW_APP_ID must be set in .env.local');
}

// Shows its children only to a signed-in user. Anybody else goes to the hosted sign-in and comes back to the page
// they asked for. It hides pages; the API's token check is what protects data. Mount one per page.
// `redirectUrl` is where the hosted sign-in comes back: a registered redirect URL of the app, on a page inside
// PassflowRoot, because the provider there finishes the sign-in.
// `offline` asks for a refresh token, which an app with offline on gets, so a reload keeps the user signed in.
// `openid` turns on the ID token, and `email` releases the user's email into it, for AccountButton to show.
export function PassflowRoot({ children, redirectUrl = '/' }: { children: ReactNode; redirectUrl?: string }) {
  return (
    <PassflowProvider
      url={passflowUrl}
      appId={passflowAppId}
      scopes={['offline', 'openid', 'email']}
      signInPage="hosted"
      redirectUrl={redirectUrl}
    >
      {children}
    </PassflowProvider>
  );
}

// Shows who is signed in, by email when the user has one; a click signs out. Only inside PassflowRoot, so there is
// always a user. After the sign-out the browser comes back to the app's root, a registered redirect URL.
export function AccountButton() {
  return <LoginButton postLogoutRedirectUri={`${window.location.origin}/`} />;
}
