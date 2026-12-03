import Toybox.Activity;
import Toybox.Application;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

class PureLapsDataFieldView extends WatchUi.SimpleDataField {
    hidden var markLocation as Position.Location? = null;
    hidden var distanceAtMark as Lang.Float = 0.0;
    hidden var timeAtMark as Lang.Number = 0;
    hidden var lapCounter as Lang.Number = 0;
    hidden var lastLapTime as Lang.Number = 0;
    hidden var workoutPrevStepCompleteTime as Lang.Number = 0;
    hidden var workoutStepDurationTime as Lang.Float = 0.0;
    hidden var workoutStepLapCounter as Lang.Number = 0;
    hidden var workoutStepLapsLeft as Lang.Number = 0;

    // Set the label of the data field here.
    function initialize() {
        SimpleDataField.initialize();
        updateLabel();
    }

    function updateLabel() as Void {
        label = getApp().getConfig().getDefaultTag();
    }

    // The given info object contains all the current workout
    // information. Calculate a value and return it in this method.
    // Note that compute() and onUpdate() are asynchronous, and there is no
    // guarantee that compute() will be called before onUpdate().
    function compute(info as Activity.Info) as Lang.Numeric or Time.Duration or Lang.String or Null {
        var config = getApp().getConfig();
        var currentLocation = info.currentLocation;
        var timerTime = info.timerTime;
        var elapsedDistance = info.elapsedDistance;
        var accuracy = info.currentLocationAccuracy;

        if (elapsedDistance != null && currentLocation != null && timerTime != null
                && accuracy != null) {
            var elapsed = elapsedDistance as Lang.Float;
            var timer = timerTime as Lang.Number;
            var locationAccuracy = accuracy as Lang.Number;

            System.println("Elapsed: " + elapsed + "; distanceAtMark: " + distanceAtMark);

            if (locationAccuracy >= Position.QUALITY_POOR 
                    && markLocation == null) {
                markLocation = currentLocation;
                distanceAtMark = elapsed;
                timeAtMark = timer;
            } else if (locationAccuracy >= Position.QUALITY_POOR
                    && markLocation != null
                    && elapsed - distanceAtMark >= config.getMinLapDistance()) {
                var mark = markLocation as Position.Location;
                try {
                    var workoutStepInfo = Activity.getCurrentWorkoutStep();
                    if (workoutStepInfo != null) {
                        var workoutStep = workoutStepInfo.step;
                        if (workoutStep instanceof Activity.WorkoutIntervalStep) {
                            workoutStep = workoutStep.activeStep;
                        }
                        if (workoutStep.durationType == Activity.WORKOUT_STEP_DURATION_TIME
                                && workoutStep.durationValue != null) {
                            workoutStepDurationTime = workoutStep.durationValue.toFloat();
                        }
                    }
                } catch (ex instanceof Lang.OperationNotAllowedException) {
                }

                System.println("distanceBetween: " + distanceBetween(mark, currentLocation) + "; laps: "+lapCounter+"; lastLapTime: "+lastLapTime);

                if (distanceBetween(mark, currentLocation) <= config.getMarkAccuracy()) {
                    lapCounter += 1;
                    distanceAtMark = elapsed;
                    lastLapTime = (((timer - timeAtMark).toFloat()) / 1000.0).toNumber();
                    timeAtMark = timer;

                    if (workoutStepDurationTime > 0) {
                        workoutStepLapCounter += 1;
                        if (workoutStepLapCounter > 1 && lastLapTime > 0) {
                            var remainingStepTime = workoutStepDurationTime
                                - (timer - workoutPrevStepCompleteTime).toFloat() / 1000.0;
                            if (remainingStepTime < 0.0) {
                                remainingStepTime = 0.0;
                            }
                            var lapsLeft = Math.ceil(
                                remainingStepTime.toFloat() / lastLapTime.toFloat()
                            ).toNumber();
                            workoutStepLapsLeft = lapsLeft < 0 ? 0 : lapsLeft;
                        }
                    }
                } else if (elapsed - distanceAtMark >= config.getMaxLapDistance()) {
                    markLocation = null;
                    workoutStepLapCounter = 0;
                    workoutStepLapsLeft = 0;
                }
            }
        }

        if (config.getLapsLeft() && workoutStepLapsLeft > 0 && System.getClockTime().sec % 5 <= 2) {
            return new Time.Duration(workoutStepLapCounter * 60 + workoutStepLapsLeft);
        }
        return lapCounter;
    }

    function onWorkoutStepComplete() as Void {
        var activityInfo = Activity.getActivityInfo();
        if (activityInfo != null && activityInfo.timerTime != null) {
            workoutPrevStepCompleteTime = activityInfo.timerTime as Lang.Number;
            workoutStepDurationTime = 0.0;
            workoutStepLapCounter = 0;
            workoutStepLapsLeft = 0;
        }
    }

    function onTimerStop() as Void {
        if (getApp().getConfig().getFieldReset()) {
            lapCounter = 0;
            markLocation = null;
            distanceAtMark = 0.0;
            timeAtMark = 0;
            lastLapTime = 0;
            workoutStepLapCounter = 0;
            workoutStepLapsLeft = 0;
            workoutStepDurationTime = 0.0;
            workoutPrevStepCompleteTime = 0;
        }
    }

    function distanceBetween(pos1 as Position.Location, pos2 as Position.Location) as Lang.Number {
        var p1 = pos1.toRadians();
        var p2 = pos2.toRadians();
        var dLat = (p2[0]-p1[0]);
        var dLon = (p2[1]-p1[1]);
        var sinLat = Math.sin(dLat / 2);
        var sinLon = Math.sin(dLon / 2);
        var a = sinLat * sinLat
            + sinLon * sinLon * Math.cos(p1[0]) * Math.cos(p2[0]);
        a = a > 1.0 ? 1.0 : a;
        var c = 6371000 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1.0 - a));
        return c.toNumber();
    }
}