// KiezelPay's settings for the Minimalism Face Pro product (App id from KiezelPay's dashboard,
// 2026-12-07: free for 48 hours, then $0.99). TEST_MODE must be false in the build uploaded to
// the store: tools/export.sh --pro refuses to build otherwise. In test mode a new watch gets a
// 30-second trial, and a test purchase needs no payment.
var KPAY_CONFIG as Toybox.Lang.Dictionary = {
  "APP_ID" => 37055665,
  "TEST_MODE" => false,
  "TRIAL_ENABLED" => true
};
