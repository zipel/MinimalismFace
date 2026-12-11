// KiezelPay's Garmin library 2.0.0 (2023-03-06) for watch faces: content/source/clock-kpay.mc from
// barrels/kpay/kpay-clock.barrel (KiezelPay's watch-face download for Minimalism Face Pro, 2026-12-07),
// copied here because the barrel doesn't pass -l 3, as Dog Clicker, MicMemo Pro and Sauna Loop did with
// the app library. Changes, each marked "Minimalism Face": typed for -l 3, the background also reading the
// "Buy Pro now" setting (startedPurchase), and drawDialog removed with its strings (the face draws its own padlock and code, see source-pro/Pro.mc). To update, diff a new
// barrel's clock-kpay.mc against the old one and reapply the marked changes.
using Toybox.System;
using Toybox.Time;
using Toybox.Application.Storage;
using Toybox.Background;
using Toybox.Math;
using Toybox.Communications;
using Toybox.WatchUi;
using Toybox.Lang;
using Toybox.Timer;
import Toybox.Graphics;
import Toybox.Application;
import Toybox.Lang;

module KPayClock {
  (:background) var backroundOpenDurationInSeconds as Number = 30;
  (:background) var isBackground as Boolean = false;

  (:background) enum {
    KPAY_CONFIG = 0,
    KPAY_STARTED_PURCHASE = 1,
    KPAY_TRIAL_LENGTH = 2,
    KPAY_INSTALL_MOMENT = 3,
    KPAY_VALIDITYPERIOD_IN_DAYS = 4,
    KPAY_LAST_FETCH_STATUS = 5,
    KPAY_LAST_EXTRA_BACKGROUND = 6,
    KPAY_IS_LICENSED = 7,
    KPAY_ACCOUNTTOKEN = 8,
    KPAY_PAYMENTCODE = 9,
    KPAY_PAYMENTCODE_MOMENT = 10,
    KPAY_FAILED_REQUEST_DETECTION_MOMENT = 11,
    KPAY_LAST_REQUEST_RESPONSE_CODE = 12,
  }

  module KPay {

    (:background :typecheck(false)) // having a custom class as extraTasks is impossible to typecheck currently.
    class KPayBackgroundServiceDelegate extends Toybox.System.ServiceDelegate {

      var now as Number = 0;
      var kpayStorage as Array? = null;

      var extraTasks = null;
      var extraTasksUpdateFrequencyInMinutes as Number? = 5;

      var kpayResponse as Dictionary or String or Null = null;
      var kpayResponseCode as Number = 0;

      var url as String = "https://api.kiezelpay.com/api/v2/status";

      function initialize(ExtraTasksClass, ExtraTasksUpdateFrequencyInMinutes as Number?) {
        System.ServiceDelegate.initialize();
        //System.println("kpay - init background");

        isBackground = true;

        kpayStorage = Storage.getValue("kpay_storage") as Array?;

        extraTasksUpdateFrequencyInMinutes = ExtraTasksUpdateFrequencyInMinutes;
        if (ExtraTasksClass != null) {
          extraTasks = new ExtraTasksClass(method(:extraTasksCallback));
        }
      }

      function onTemporalEvent() as Void {
        //System.println("kpay - background event");
        if (kpayStorage != null && kpayStorage[KPAY_CONFIG] != null) {
          try {
            //System.println("kpay - attemptFetch");
            now = new Time.Moment(Time.now().value()).value();
            if (startedPurchase()) {
              fetchStatus();
            } else {
              if ((kpayStorage[KPAY_CONFIG] as Dictionary)["TRIAL_ENABLED"]) {
                if (kpayStorage[KPAY_TRIAL_LENGTH] == null) {
                  //System.println("kpay - initialize trial");
                  fetchStatus();
                } else {
                  if (kpayStorage[KPAY_INSTALL_MOMENT] + kpayStorage[KPAY_TRIAL_LENGTH] <= now) {
                    //System.println("kpay - trial over");
                    fetchStatus();
                  } else {
                    //System.println("kpay - trial in progress");
                    completeBackground(null, 200);
                  }
                }
              } else {
                //System.println("kpay - no trial & didn't start purchase");
                completeBackground(null, 200);
              }
            }
          } catch(e) {
            //System.println("kpay - temporal event error");
          }
        }
      }

      // Minimalism Face (2026-12-11): whether "Buy Pro now" started the purchase. On a real watch the background
      // can read Storage as it was when the face last started (forum; a fēnix 8 and a Venu 3 showed no code for
      // hours until the face restarted), so it also reads the setting itself (docs/buy-pro-now-stale-storage.md).
      function startedPurchase() as Boolean {
        if (kpayStorage[KPAY_STARTED_PURCHASE] == true) {
          return true;
        }
        try {
          return Application.Properties.getValue("BuyPro") == true;
        } catch (e) {
          return false;
        }
      }

      function fetchStatus() as Void {
        try {
          if (kpayStorage[KPAY_IS_LICENSED] != true || now - kpayStorage[KPAY_LAST_FETCH_STATUS] > kpayStorage[KPAY_VALIDITYPERIOD_IN_DAYS] * 24 * 60 * 60) {
            var deviceSettings = System.getDeviceSettings();
            var params = {
              "appid" => (kpayStorage[KPAY_CONFIG] as Dictionary)["APP_ID"],
              "accounttoken" => kpayStorage[KPAY_ACCOUNTTOKEN],
              "platform" => "garmin",
              "device" => deviceSettings.partNumber,
              "test" => (kpayStorage[KPAY_CONFIG] as Dictionary)["TEST_MODE"],
              // Minimalism Face: "Buy Pro now" (startPurchase) during the trial asks for a purchase code at once.
              // KiezelPay's test server then answered "unlicensed" with a code, and kept to that (2026-12-08).
              "skiptrial" => !(kpayStorage[KPAY_CONFIG] as Dictionary)["TRIAL_ENABLED"] || startedPurchase(),
              "nocache" => now,
              "libv" => "ga_c_1.3.3",
              "partnumber" => deviceSettings.partNumber
            };

            //System.println("kpay - params");
            //System.println(params);
            //System.println("kpay - api url");
            //System.println(url);

            var options = {
               :method => Communications.HTTP_REQUEST_METHOD_GET,
               :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
            };

            Communications.makeWebRequest(url, params, options, method(:responseCallback));
          } else {
            //System.println("kpay - dont fetch status");
            completeBackground(null, 200);
          }
        } catch(e) {
          //System.println("kpay - fetch status error");
        }
      }

      function responseCallback(responseCode as Number, data as Dictionary or String or Null) as Void {
        try {
          //System.println("kpay - responseCode");
          //System.println(responseCode);
          //System.println("kpay - response");
          //System.println(data);
          completeBackground(data, responseCode);
        } catch(e) {
          //System.println("kpay - response error");
        }
      }

      function completeBackground(data as Dictionary or String or Null, responseCode as Number) as Void {
        try {
          var exit = {
            "kpay_event" => data,
            "kpay_responseCode" => responseCode,
            "kpay_extraResponse" => null
          };
          if (extraTasks == null) {
            Background.exit(exit as Dictionary<PropertyKeyType,PropertyValueType>);
          } else {
            if (now - kpayStorage[KPAY_LAST_EXTRA_BACKGROUND] > (extraTasksUpdateFrequencyInMinutes as Number) * 60 - backroundOpenDurationInSeconds) {
              kpayResponse = data;
              kpayResponseCode = responseCode;
              extraTasks.onTemporalEvent();
            } else {
              Background.exit(exit as Dictionary<PropertyKeyType,PropertyValueType>);
            }
          }
        } catch(e) {
          //System.println("kpay - complete background error");
        }
      }

      function extraTasksCallback(data as String or Number or Dictionary or Array or Null) as Void {
        try {
          Background.exit({
            "kpay_event" => kpayResponse,
            "kpay_responseCode" => kpayResponseCode,
            "kpay_extraResponse" => data,
          } as Dictionary<PropertyKeyType,PropertyValueType>);
        } catch(e) {
          //System.println("kpay - exit background with extra error");
        }
      }
    }

    class Core {
      var kpayStorage as Array = [];
      var deviceSettings as System.DeviceSettings? = null;
      var refreshRateInMinutes as Number = 5;
      var updateFrequency as Time.Duration = new Time.Duration(refreshRateInMinutes * 60);
      var extraResponseKey as String = "kpay_extraResponse";

      function initialize (clockConfig as Dictionary) {
        //System.println("kpay - init");

        deviceSettings = System.getDeviceSettings();

        var tmpStorage = Storage.getValue("kpay_storage") as Array?;
        if (tmpStorage == null) {
          kpayStorage = [
            clockConfig,
            false,
            null,
            new Time.Moment(Time.now().value()).value(),
            1,
            0,
            0,
            false,
            getAccountToken(),
            null,
            null,
            null,
            null,
          ];
          Storage.setValue("kpay_storage", kpayStorage as Array<Storage.ValueType>); // Minimalism Face: typed for -l 3
        } else {
          kpayStorage = tmpStorage;
        }
      }

      function getAccountToken() as String or Number or Null {
        var accounttoken = null;
        // Minimalism Face: typed for -l 3, and the deprecated getProperty() fallback dropped, as MicMemo Pro did
        var settings = deviceSettings as System.DeviceSettings;
        if (settings has :uniqueIdentifier) {
          accounttoken = settings.uniqueIdentifier;
        } else {
          if (accounttoken == null) {
            Math.srand(System.getTimer());
            accounttoken = Math.rand();
          }
        }
        return accounttoken;
      }

      function startPurchase() as Void {
        //System.println("kpay - startPurchase");
        try {
          if (kpayStorage[KPAY_STARTED_PURCHASE] == false) {
            kpayStorage[KPAY_STARTED_PURCHASE] = true;
            Storage.setValue("kpay_storage", kpayStorage as Array<Storage.ValueType>); // Minimalism Face: typed for -l 3
          }
        } catch(e){
          //
        }
      }

      function onStop() as Void {
        //System.println("kpay - onStop");
        if (!isBackground && Toybox.System has :ServiceDelegate) {
          Background.deleteTemporalEvent();
        }
      }

      function shouldShowDialog() as Boolean {
        var result = !isLicensed() && hasPaymentCode();
        if (result) {
          var now = new Time.Moment(Time.now().value()).value();
          if (now - kpayStorage[KPAY_PAYMENTCODE_MOMENT] > 5 * 60 * 60) {    //new codes are valid for 5 hours
            result = false;
            try {
              kpayStorage[KPAY_PAYMENTCODE] = null;
              Storage.setValue("kpay_storage", kpayStorage as Array<Storage.ValueType>); // Minimalism Face: typed for -l 3
            } catch(e){
              //
            }
          }

          if (result) {
            var lastTemporalEventTime = Background.getLastTemporalEventTime();
            if (lastTemporalEventTime != null) {
              var lastBackgroundCheck = lastTemporalEventTime.value();
              if (now > lastBackgroundCheck + (60 * refreshRateInMinutes) + backroundOpenDurationInSeconds) {
                //background thread stopped running for some reason, show error message telling the user to restart after paying or unlocking
                if (kpayStorage[KPAY_FAILED_REQUEST_DETECTION_MOMENT] == null) {
                  kpayStorage[KPAY_FAILED_REQUEST_DETECTION_MOMENT] = now;
                  Storage.setValue("kpay_storage", kpayStorage as Array<Storage.ValueType>); // Minimalism Face: typed for -l 3
                }
              }
            }
          }
        }

        return result;
      }

      function isLicensed() as Boolean{
        return kpayStorage[KPAY_IS_LICENSED] as Boolean == true;
      }

      function hasPaymentCode() as Boolean{
        return kpayStorage[KPAY_PAYMENTCODE] as String? != null;
      }

      function getPaymentCode() as String{
        return kpayStorage[KPAY_PAYMENTCODE] as String;
      }

      function onBackgroundData(response as Dictionary) as Void{
        try {
          var saveKPayStorage = false;
          //System.println("kpay - set response");
          var now = new Time.Moment(Time.now().value()).value();
          if (response["kpay_responseCode"] == 200 && response["kpay_event"] != null) {
            saveKPayStorage = true;
            kpayStorage[KPAY_FAILED_REQUEST_DETECTION_MOMENT] = null;

            var data = response["kpay_event"] as Dictionary;
            if (data["status"] != null) {
              kpayStorage[KPAY_LAST_FETCH_STATUS] = now;
              kpayStorage[KPAY_IS_LICENSED] = (data["status"] as String).equals("licensed");
              if (kpayStorage[KPAY_IS_LICENSED]) {
                kpayStorage[KPAY_PAYMENTCODE] = null;
                kpayStorage[KPAY_VALIDITYPERIOD_IN_DAYS] = (data["validityPeriodInDays"] as String).toNumber();
              } else {
                if ((data["status"] as String).equals("trial")) {
                  if (kpayStorage[KPAY_TRIAL_LENGTH] == null) {
                    kpayStorage[KPAY_TRIAL_LENGTH] = data["trialDurationInSeconds"];
                  }
                } else {
                  if (data["paymentCode"] != kpayStorage[KPAY_PAYMENTCODE]) {
                    kpayStorage[KPAY_PAYMENTCODE_MOMENT] = now;
                    kpayStorage[KPAY_PAYMENTCODE] = data["paymentCode"];
                  }
                }
              }
            }
          } else {
            // no valid response, show error message!
            if (kpayStorage[KPAY_FAILED_REQUEST_DETECTION_MOMENT] == null) {
              saveKPayStorage = true;
              kpayStorage[KPAY_FAILED_REQUEST_DETECTION_MOMENT] = now;
            }
          }
          if (response["kpay_responseCode"] != null) {
            saveKPayStorage = true;
            kpayStorage[KPAY_LAST_REQUEST_RESPONSE_CODE] = response["kpay_responseCode"];
          }
          if (response[extraResponseKey] != null) {
            saveKPayStorage = true;
            kpayStorage[KPAY_LAST_EXTRA_BACKGROUND] = now;
          }
          if (saveKPayStorage) {
            Storage.setValue("kpay_storage", kpayStorage as Array<Storage.ValueType>); // Minimalism Face: typed for -l 3
          }
        } catch (e) {
          //System.println("kpay - error bg response");
        }
      }

      // Minimalism Face: drawDialog removed
    }
  }
}
