Supabase + Google Sign-In Authentication Plan

Current State





lib/auth/login.dart: Username/password form with a button that navigates to /home without real auth



lib/home.dart: Home screen with BottomNavigationBar including "Deconnexion" that has no onTap handler



lib/main.dart: MaterialApp with routes; no Supabase initialization



pubspec.yaml: No supabase_flutter or google_sign_in dependencies

Architecture

flowchart TD
    subgraph init [App Startup]
        main[main.dart]
        supabase[Supabase.initialize]
        authListener[onAuthStateChange]
    end

    subgraph login [Login Flow]
        loginScreen[LoginScreen]
        googleSignIn[GoogleSignIn.signIn]
        signInWithIdToken[Supabase.signInWithIdToken]
        home[Home]
    end

    subgraph homeFlow [Home Flow]
        homeScreen[Home]
        signOut[Supabase.signOut]
        loginScreen
    end

    main --> supabase
    supabase --> authListener
    authListener -->|"session exists"| home
    authListener -->|"no session"| loginScreen

    loginScreen --> googleSignIn
    googleSignIn --> signInWithIdToken
    signInWithIdToken --> home

    homeScreen --> signOut
    signOut --> loginScreen

Implementation Steps

1. Add Dependencies

In pubspec.yaml:

dependencies:
  supabase_flutter: ^2.0.0
  google_sign_in: ^6.2.0

2. Supabase Initialization and Auth State

In lib/main.dart:





Make main() async and call WidgetsFlutterBinding.ensureInitialized() before Supabase.initialize()



Initialize Supabase with url and anonKey (from env or constants; user must provide these)



Use Supabase.instance.client.auth.onAuthStateChange to listen for session changes and route accordingly:





Session exists → show Home



No session → show Login (or Onboarding if first launch)



Wrap the app in MaterialApp.router or use a root widget that switches based on Supabase.instance.client.auth.currentSession

3. Environment / Config for Supabase Credentials

Create a config file (e.g. lib/config/supabase_config.dart) or use --dart-define / flutter_dotenv to store:





SUPABASE_URL



SUPABASE_ANON_KEY

The user-supabase MCP can provide these via get_project_url and get_publishable_keys.

4. Rewrite Login Screen

In lib/auth/login.dart:





Remove username/password fields



Add a Google Sign In button



On tap:





Call GoogleSignIn(clientId: iosClientId, serverClientId: webClientId).signIn()



Get idToken and accessToken from googleUser.authentication



Call Supabase.instance.client.auth.signInWithIdToken(provider: OAuthProvider.google, idToken: idToken, accessToken: accessToken)



On success, navigate to Home (or rely on auth state listener to auto-redirect)



Handle errors (user cancelled, network, etc.) with SnackBar or dialog



Fix existing bug: EdgeInsetsGeometry.all(8) → EdgeInsets.all(8)

Google Client IDs (user must configure in Google Cloud Console):





webClientId (serverClientId): Web OAuth client ID



iosClientId: iOS OAuth client ID (only needed for iOS; use null or omit on Android)

5. Platform-Specific Configuration

Android (android/app/src/main/AndroidManifest.xml):





Add android:usesCleartextTraffic="true" for local dev if needed



No extra config required for google_sign_in if using default SHA-1

iOS (ios/Runner/Info.plist):





Add CFBundleURLTypes for custom URL scheme if using OAuth redirect (not needed for signInWithIdToken flow)



Add io.flutter.embedded_views_preview if using webview (not needed for native Google Sign-In)

6. Home Screen – Disconnect

In lib/home.dart:





Add onTap to BottomNavigationBar; when "Deconnexion" (index 2) is tapped:





Call Supabase.instance.client.auth.signOut()



Optionally call GoogleSignIn().signOut() to revoke local Google session



Auth state listener will redirect back to Login



Use currentIndex state if you want to track the selected tab

7. Supabase Dashboard Setup (Manual)

User must:





Enable Google provider in Supabase Dashboard → Authentication → Providers



Add Google Client ID and Client Secret from Google Cloud Console



Configure OAuth scopes: userinfo.profile, userinfo.email, openid



Add redirect URIs in Google Console for Supabase callback (e.g. https://<project>.supabase.co/auth/v1/callback)

8. Optional: Auth Guard

To prevent manual navigation to /home when logged out, ensure the route logic respects Supabase.instance.client.auth.currentSession. The auth state listener in main.dart should be the single source of truth for which screen is shown.



Files to Create/Modify







File



Action





pubspec.yaml



Add supabase_flutter, google_sign_in





lib/main.dart



Initialize Supabase, auth state listener, conditional routing





lib/auth/login.dart



Replace form with Google Sign-In button, signInWithIdToken flow





lib/home.dart



Wire "Deconnexion" to signOut()





lib/config/supabase_config.dart



New file for URL/anon key (or use dart-define)

Notes





signInWithIdToken (with google_sign_in) is preferred over signInWithOAuth for native iOS/Android because it uses the native Google Sign-In UI and avoids browser redirects.



Supabase URL and anon key must not be committed if sensitive; use --dart-define or flutter_dotenv with .env in .gitignore.



The onboarding flow (OnboardingScreen) currently goes to /login on skip; the auth flow should integrate so that after onboarding, the user lands on Login, and after successful Google sign-in, on Home.

