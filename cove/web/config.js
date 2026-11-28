// Public configuration, loaded by the browser.
//
// ONLY publishable values belong in this file. It is downloaded by every
// visitor, so anything in it is public, and minification is not protection.
//
// SAFE here:
//   - the Supabase project URL
//   - the Supabase publishable (anon) key, because row-level security decides
//     what it can actually read
//
// NEVER here:
//   - the Supabase service_role key, which bypasses row-level security
//   - the RentCast API key, which is a billing credential
//   - a database connection string
//   - a Google Apps Script URL you do not want strangers posting to
//
// Copy this file to config.local.js for your own project while you work, and
// keep the real values out of commits.

window.COVE_CONFIG = {
  // From Supabase: Project Settings, then API.
  supabaseUrl: "https://YOUR-PROJECT.supabase.co",
  supabasePublishableKey: "YOUR-ANON-KEY",

  // How many homes a neighborhood needs before a median is quoted. Week 2
  // day 2 decided this: below 8 a median moves hundreds of dollars when one
  // listing changes.
  minHomesForMedian: 8,
};
