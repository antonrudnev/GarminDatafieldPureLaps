import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class PureLapsConfig {
    hidden var defaultTag as Lang.String = "LAPS";
    hidden var minLapDistance as Lang.Number = 150;
    hidden var markAccuracy as Lang.Number = 10;
    hidden var maxLapDistance as Lang.Number = 800;
    hidden var lapsLeft as Lang.Boolean = false;
    hidden var fieldReset as Lang.Boolean = false;

    function initialize() {
        load();
    }

    function load() as Void {
        var value = Application.Properties.getValue("DefaultTag");
        if (value instanceof Lang.String) {
            defaultTag = value as Lang.String;
        }

        value = Application.Properties.getValue("MinLapDistance");
        if (value instanceof Lang.Number) {
            minLapDistance = value as Lang.Number;
            if (minLapDistance < 50) {
                minLapDistance = 150;
            }
        }

        value = Application.Properties.getValue("MarkAccuracy");
        if (value instanceof Lang.Number) {
            markAccuracy = value as Lang.Number;
            if (markAccuracy < 1) {
                markAccuracy = 10;
            }
        }

        value = Application.Properties.getValue("MaxLapDistance");
        if (value instanceof Lang.Number) {
            maxLapDistance = value as Lang.Number;
            if (maxLapDistance < 150) {
                maxLapDistance = 800;
            }
        }
        if (maxLapDistance <= minLapDistance) {
            maxLapDistance = minLapDistance + 100;
        }

        value = Application.Properties.getValue("LapsLeft");
        if (value instanceof Lang.Boolean) {
            lapsLeft = value as Lang.Boolean;
        }

        value = Application.Properties.getValue("FieldReset");
        if (value instanceof Lang.Boolean) {
            fieldReset = value as Lang.Boolean;
        }
    }

    function getDefaultTag() as Lang.String {
        return defaultTag;
    }

    function getMinLapDistance() as Lang.Number {
        return minLapDistance;
    }

    function getMarkAccuracy() as Lang.Number {
        return markAccuracy;
    }

    function getMaxLapDistance() as Lang.Number {
        return maxLapDistance;
    }

    function getLapsLeft() as Lang.Boolean {
        return lapsLeft;
    }

    function getFieldReset() as Lang.Boolean {
        return fieldReset;
    }
}

class PureLapsDataFieldApp extends Application.AppBase {
    hidden var config as PureLapsConfig;
    hidden var initialView as PureLapsDataFieldView?;

    function initialize() {
        AppBase.initialize();
        config = new PureLapsConfig();
        initialView = null;
    }

    // onStart() is called on application start up
    function onStart(state as Lang.Dictionary?) as Void {
    }

    // onStop() is called when your application is exiting
    function onStop(state as Lang.Dictionary?) as Void {
    }

    function onSettingsChanged() as Void {
        config.load();
        if (initialView != null) {
            initialView.updateLabel();
        }
    }

    // Return the initial view of your application here
    function getInitialView() as [Views] or [Views, InputDelegates] {
        initialView = new PureLapsDataFieldView();
        return [ initialView ];
    }

    function getConfig() as PureLapsConfig {
        return config;
    }
}

function getApp() as PureLapsDataFieldApp {
    return Application.getApp() as PureLapsDataFieldApp;
}