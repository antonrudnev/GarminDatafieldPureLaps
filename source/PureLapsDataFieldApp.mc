import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class PureLapsConfig {
    hidden var defaultTag as Lang.String = "LAPS";
    hidden var doneTag as Lang.String = "DONE";
    hidden var leftTag as Lang.String = "LEFT";
    hidden var separatorTag as Lang.String = "/";
    hidden var frameColor as Graphics.ColorType = Graphics.COLOR_RED;
    hidden var minLapDistance as Lang.Number = 150;
    hidden var markAccuracy as Lang.Number = 10;
    hidden var maxLapDistance as Lang.Number = 800;
    hidden var trackSearchRadius as Lang.Number = 500;
    hidden var displayMode as Lang.Number = 0;
    hidden var rotationIntervalSec as Lang.Number = 3;
    hidden var demoMode as Lang.Boolean = false;
    hidden var fieldReset as Lang.Boolean = false;

    function initialize() {
        load();
    }

    function load() as Void {
        var value = Application.Properties.getValue("DefaultTag");
        if (value instanceof Lang.String && (value as Lang.String) != "") {
            defaultTag = value as Lang.String;
        }

        value = Application.Properties.getValue("DoneTag");
        if (value instanceof Lang.String && (value as Lang.String) != "") {
            doneTag = value as Lang.String;
        }

        value = Application.Properties.getValue("LeftTag");
        if (value instanceof Lang.String && (value as Lang.String) != "") {
            leftTag = value as Lang.String;
        }

        value = Application.Properties.getValue("SeparatorTag");
        if (value instanceof Lang.String) {
            separatorTag = value as Lang.String;
        }

        value = Application.Properties.getValue("FrameColor");
        if (value instanceof Lang.Number) {
            var colorValue = value as Lang.Number;
            if (colorValue == 0xFF0000) {
                frameColor = Graphics.COLOR_RED;
            } else if (colorValue == 0xFF5500) {
                frameColor = Graphics.COLOR_ORANGE;
            } else if (colorValue == 0xFFFF00) {
                frameColor = Graphics.COLOR_YELLOW;
            } else if (colorValue == 0x00FF00) {
                frameColor = Graphics.COLOR_GREEN;
            } else if (colorValue == 0x00AAFF) {
                frameColor = Graphics.COLOR_BLUE;
            } else if (colorValue == 0xAA00FF) {
                frameColor = Graphics.COLOR_PURPLE;
            } else if (colorValue == 0xFFFFFF) {
                frameColor = Graphics.COLOR_WHITE;
            }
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
            if (markAccuracy < 10) {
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

        value = Application.Properties.getValue("TrackSearchRadius");
        if (value instanceof Lang.Number && (value as Lang.Number) >= 0) {
            trackSearchRadius = value as Lang.Number;
        }

        value = Application.Properties.getValue("DisplayMode");
        if (value instanceof Lang.Number) {
            displayMode = value as Lang.Number;
            if (displayMode < 0 || displayMode > 2) {
                displayMode = 0;
            }
        }

        value = Application.Properties.getValue("RotationIntervalSec");
        if (value instanceof Lang.Number) {
            rotationIntervalSec = value as Lang.Number;
            if (rotationIntervalSec < 1) {
                rotationIntervalSec = 1;
            } else if (rotationIntervalSec > 60) {
                rotationIntervalSec = 60;
            }
        }

        value = Application.Properties.getValue("DemoMode");
        if (value instanceof Lang.Boolean) {
            demoMode = value as Lang.Boolean;
        }

        value = Application.Properties.getValue("FieldReset");
        if (value instanceof Lang.Boolean) {
            fieldReset = value as Lang.Boolean;
        }
    }

    function getDefaultTag() as Lang.String {
        return defaultTag;
    }

    function getDoneTag() as Lang.String {
        return doneTag;
    }

    function getLeftTag() as Lang.String {
        return leftTag;
    }

    function getSeparatorTag() as Lang.String {
        return separatorTag;
    }

    function getFrameColor() as Graphics.ColorType {
        return frameColor;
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

    function getTrackSearchRadius() as Lang.Number {
        return trackSearchRadius;
    }

    function getDisplayMode() as Lang.Number {
        return displayMode;
    }

    function getRotationIntervalSec() as Lang.Number {
        return rotationIntervalSec;
    }

    function getDemoMode() as Lang.Boolean {
        return demoMode;
    }

    function getFieldReset() as Lang.Boolean {
        return fieldReset;
    }
}

class PureLapsDataFieldApp extends Application.AppBase {
    hidden var config as PureLapsConfig;
    hidden var viewRef as Lang.WeakReference? = null;

    function initialize() {
        AppBase.initialize();
        config = new PureLapsConfig();
    }

    // onStart() is called on application start up
    function onStart(state as Lang.Dictionary?) as Void {
    }

    // onStop() is called when your application is exiting
    function onStop(state as Lang.Dictionary?) as Void {
    }

    function onSettingsChanged() as Void {
        config.load();
        if (viewRef != null
                && (viewRef as Lang.WeakReference).stillAlive()) {
            var targetView = (viewRef as Lang.WeakReference).get()
                as PureLapsDataFieldView?;
            if (targetView != null) {
                (targetView as PureLapsDataFieldView).invalidateLayout();
            }
        }
    }

    // Return the initial view of your application here
    function getInitialView() as [Views] or [Views, InputDelegates] {
        var initialView = new PureLapsDataFieldView();
        viewRef = initialView.weak();
        return [ initialView ];
    }

    function getConfig() as PureLapsConfig {
        return config;
    }
}

function getApp() as PureLapsDataFieldApp {
    return Application.getApp() as PureLapsDataFieldApp;
}