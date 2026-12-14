import Toybox.Activity;
import Toybox.Application.Storage;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.System;
import Toybox.WatchUi;

class PureLapsDataFieldView extends WatchUi.DataField {
    hidden var markLocation as Position.Location? = null;
    hidden var lastLocation as Position.Location? = null;
    hidden var distanceAtMark as Lang.Float = 0.0;
    hidden var timeAtMark as Lang.Number = 0;
    hidden var lapCounter as Lang.Number = 0;
    hidden var lastLapTime as Lang.Float = 0.0;
    hidden var totalLapDistance as Lang.Float = 0.0;
    hidden var savedAvgLapDistance as Lang.Float = 0.0;
    hidden var isUsingSavedTrack as Lang.Boolean = false;
    hidden var matchedTrackIndex as Lang.Number = -1;
    hidden var workoutStepDurationTime as Lang.Float = 0.0;
    hidden var workoutStepDurationDistance as Lang.Float = 0.0;
    hidden var workoutStepStartDistance as Lang.Float = 0.0;
    hidden var workoutStepStartTime as Lang.Number = 0;
    hidden var workoutStepLapCounter as Lang.Number = 0;
    hidden var workoutStepLapsLeft as Lang.Float = 0.0;
    hidden var isMultiStepWorkout as Lang.Boolean = false;
    hidden var workoutStepInitialized as Lang.Boolean = false;
    hidden var layoutState as Lang.Dictionary<Lang.Symbol, Lang.Object>? = null;
    hidden var layoutDirty as Lang.Boolean = true;
    hidden var wasDemoMode as Lang.Boolean = false;

    function initialize() {
        DataField.initialize();
    }

    function compute(info as Activity.Info) as Void {
        var config = getApp().getConfig();
        if (config.getDemoMode()) {
            wasDemoMode = true;
            var demoStep = (System.getTimer() / 4000) % 5;
            var demoValues = [5.0, 4.0, 2.0, 1.0, 0.7] as Lang.Array<Lang.Float>;
            lapCounter = 14 + demoStep;
            workoutStepLapCounter = 3 + demoStep;
            workoutStepLapsLeft = demoValues[demoStep];
            isMultiStepWorkout = true;
            return;
        } else if (wasDemoMode) {
            wasDemoMode = false;
            resetState();
        }

        var currentLocation = info.currentLocation;
        var timerTime = info.timerTime;
        var elapsedDistance = info.elapsedDistance;
        var accuracy = info.currentLocationAccuracy;

        updateWorkoutStep(timerTime, elapsedDistance);

        if (timerTime != null && elapsedDistance != null) {
            var timer = timerTime as Lang.Number;
            var elapsed = elapsedDistance as Lang.Float;
            updateGpsLapTracking(currentLocation, elapsed, timer, accuracy, config);
            updateRemainingLaps(timer, elapsed, info.currentSpeed);
        } else {
            workoutStepLapsLeft = 0.0;
        }
    }

    function updateWorkoutStep(
        timerTime as Lang.Number?,
        elapsedDistance as Lang.Float?
    ) as Void {
        try {
            var currentStepInfo = Activity.getCurrentWorkoutStep();
            if (currentStepInfo != null) {
                isMultiStepWorkout = true;

                var workoutStep = currentStepInfo.step;
                if (workoutStep instanceof Activity.WorkoutIntervalStep) {
                    var intervalStep = workoutStep as Activity.WorkoutIntervalStep;
                    if (currentStepInfo.intensity == Activity.WORKOUT_INTENSITY_REST
                            || currentStepInfo.intensity == Activity.WORKOUT_INTENSITY_RECOVERY) {
                        workoutStep = intervalStep.restStep;
                    } else {
                        workoutStep = intervalStep.activeStep;
                    }
                }

                var durationType = workoutStep.durationType;
                var durationValue = workoutStep.durationValue;
                if (!workoutStepInitialized) {
                    workoutStepStartTime = timerTime == null
                        ? 0
                        : timerTime as Lang.Number;
                    workoutStepStartDistance = elapsedDistance == null
                        ? 0.0
                        : elapsedDistance as Lang.Float;
                    workoutStepInitialized = true;
                }

                workoutStepDurationTime = 0.0;
                workoutStepDurationDistance = 0.0;
                if (durationValue != null) {
                    if (durationType == Activity.WORKOUT_STEP_DURATION_TIME) {
                        workoutStepDurationTime = durationValue.toFloat();
                    } else if (durationType == Activity.WORKOUT_STEP_DURATION_DISTANCE) {
                        workoutStepDurationDistance = durationValue.toFloat();
                    }
                }
            } else {
                isMultiStepWorkout = false;
                workoutStepInitialized = false;
                workoutStepDurationTime = 0.0;
                workoutStepDurationDistance = 0.0;
            }
        } catch (ex instanceof Lang.OperationNotAllowedException) {

        }
    }

    function updateGpsLapTracking(
        currentLocation as Position.Location?,
        elapsed as Lang.Float,
        timer as Lang.Number,
        accuracy as Lang.Number?,
        config as PureLapsConfig
    ) as Void {
        if (currentLocation != null) {
            lastLocation = currentLocation;
        }
        if (currentLocation != null && accuracy != null) {
            var locationAccuracy = accuracy as Lang.Number;
            if (locationAccuracy >= Position.QUALITY_USABLE
                    && markLocation == null) {
                markLocation = currentLocation;
                distanceAtMark = elapsed;
                timeAtMark = timer;
                matchSavedTrack(currentLocation, config.getTrackSearchRadius());
            } else if (locationAccuracy >= Position.QUALITY_POOR
                    && markLocation != null
                    && elapsed - distanceAtMark >= config.getMinLapDistance()) {
                var mark = markLocation as Position.Location;
                if (distanceBetween(mark, currentLocation) <= config.getMarkAccuracy()) {
                    var lapDistance = elapsed - distanceAtMark;
                    lapCounter += 1;
                    workoutStepLapCounter += 1;
                    totalLapDistance += lapDistance;
                    distanceAtMark = elapsed;
                    lastLapTime = (timer - timeAtMark).toFloat() / 1000.0;
                    timeAtMark = timer;
                } else if (elapsed - distanceAtMark >= config.getMaxLapDistance()) {
                    markLocation = null;
                }
            }
        }
    }

    function updateRemainingLaps(
        timer as Lang.Number,
        elapsed as Lang.Float,
        currentSpeed as Lang.Float?
    ) as Void {
        var effectiveLapDist = 0.0;
        if (lapCounter >= 1 && totalLapDistance > 0.0) {
            effectiveLapDist = totalLapDistance / lapCounter.toFloat();
        } else if (isUsingSavedTrack && savedAvgLapDistance > 0.0) {
            effectiveLapDist = savedAvgLapDistance;
        }

        if (workoutStepDurationTime <= 0.0
                && workoutStepDurationDistance <= 0.0) {
            workoutStepLapsLeft = -1.0;
            return;
        }

        var rawLaps = 0.0;
        var hasLapEstimate = false;

        if (workoutStepDurationTime > 0.0) {
            var elapsedStepSec = (timer - workoutStepStartTime).toFloat() / 1000.0;
            var remainingStepTime = workoutStepDurationTime - elapsedStepSec;
            if (remainingStepTime < 0.0) {
                remainingStepTime = 0.0;
            }

            if (workoutStepLapCounter >= 1 && lastLapTime > 0.0) {
                rawLaps = remainingStepTime / lastLapTime;
                hasLapEstimate = true;
            } else if (effectiveLapDist > 0.0) {
                var stepSpeed = 0.0;
                if (elapsedStepSec >= 5.0) {
                    stepSpeed = (elapsed - workoutStepStartDistance) / elapsedStepSec;
                } else if (currentSpeed != null
                        && (currentSpeed as Lang.Float) > 0.5) {
                    stepSpeed = currentSpeed as Lang.Float;
                }
                if (stepSpeed > 0.0) {
                    rawLaps = (stepSpeed * remainingStepTime) / effectiveLapDist;
                    hasLapEstimate = true;
                }
            }
        } else if (workoutStepDurationDistance > 0.0
                && effectiveLapDist > 0.0) {
            var remainingStepDistance = workoutStepDurationDistance
                - (elapsed - workoutStepStartDistance);
            if (remainingStepDistance < 0.0) {
                remainingStepDistance = 0.0;
            }
            rawLaps = remainingStepDistance / effectiveLapDist;
            hasLapEstimate = true;
        }

        if (!hasLapEstimate) {
            workoutStepLapsLeft = -1.0;
            return;
        }

        if (rawLaps <= 0.0) {
            workoutStepLapsLeft = 0.0;
        } else if (rawLaps < 1.0) {
            workoutStepLapsLeft = Math.round(rawLaps * 10.0).toFloat() / 10.0;
        } else {
            var roundedCeil = Math.ceil(rawLaps).toFloat();
            if (workoutStepDurationDistance > 0.0) {
                workoutStepLapsLeft = roundedCeil;
            } else if (workoutStepDurationTime > 0.0) {
                if (timer == timeAtMark
                        || workoutStepLapsLeft <= 0.0
                        || workoutStepLapsLeft < 2.0) {
                    workoutStepLapsLeft = roundedCeil;
                }
            }
        }
    }

    function matchSavedTrack(currentLocation as Position.Location, searchRadius as Lang.Number) as Void {
        matchedTrackIndex = -1;
        savedAvgLapDistance = 0.0;
        isUsingSavedTrack = false;
        if (searchRadius <= 0) {
            return;
        }

        var storedTracks = Storage.getValue("SavedTracks");
        if (!(storedTracks instanceof Lang.Array)) {
            return;
        }

        var tracks = storedTracks as Lang.Array;
        var nearestDistance = searchRadius + 1;
        for (var i = 0; i < tracks.size(); i += 1) {
            var item = tracks[i];
            if (!(item instanceof Lang.Dictionary)) {
                continue;
            }

            var track = item as Lang.Dictionary;
            var latitudeValue = track.get("lat");
            var longitudeValue = track.get("lon");
            var distanceValue = track.get("dist");
            if (!(latitudeValue instanceof Lang.Float
                    || latitudeValue instanceof Lang.Double)
                    || !(longitudeValue instanceof Lang.Float
                        || longitudeValue instanceof Lang.Double)
                    || !(distanceValue instanceof Lang.Float)) {
                continue;
            }

            var trackLocation = new Position.Location({
                :latitude => latitudeValue.toFloat(),
                :longitude => longitudeValue.toFloat(),
                :format => :degrees
            });
            var distanceToTrack = distanceBetween(currentLocation, trackLocation);
            if (distanceToTrack <= searchRadius && distanceToTrack < nearestDistance) {
                nearestDistance = distanceToTrack;
                matchedTrackIndex = i;
                savedAvgLapDistance = distanceValue as Lang.Float;
                isUsingSavedTrack = true;
            }
        }
    }

    function onWorkoutStepComplete() as Void {
        isMultiStepWorkout = true;
        workoutStepInitialized = false;
        workoutStepDurationTime = 0.0;
        workoutStepDurationDistance = 0.0;
        workoutStepLapCounter = 0;
        workoutStepLapsLeft = 0.0;
    }

    function onTimerStop() as Void {
        if (getApp().getConfig().getFieldReset()) {
            resetState();
        }
    }

    function saveCurrentTrack() as Void {
        if (lapCounter >= 1
                && markLocation != null
                && lastLocation != null
                && totalLapDistance > 0.0) {
            var searchRadius = getApp().getConfig().getTrackSearchRadius();
            if (searchRadius > 0
                    && distanceBetween(
                        markLocation as Position.Location,
                        lastLocation as Position.Location
                    ) > searchRadius) {
                return;
            }
            var avgLapDist = totalLapDistance / lapCounter.toFloat();
            var deg = (markLocation as Position.Location).toDegrees();
            var storedTracks = Storage.getValue("SavedTracks");
            var tracks = [] as Lang.Array<Storage.ValueType>;
            if (storedTracks instanceof Lang.Array) {
                tracks = storedTracks as Lang.Array<Storage.ValueType>;
            }

            if (matchedTrackIndex >= 0 && matchedTrackIndex < tracks.size()) {
                tracks.remove(tracks[matchedTrackIndex]);
            }
            var newTrack = {
                "lat" => deg[0],
                "lon" => deg[1],
                "dist" => avgLapDist
            } as Lang.Dictionary<Storage.KeyType, Storage.ValueType>;
            var updatedTracks = [] as Lang.Array<Storage.ValueType>;
            updatedTracks.add(newTrack);
            updatedTracks.addAll(tracks);
            if (updatedTracks.size() > 10) {
                updatedTracks = updatedTracks.slice(0, 10);
            }
            Storage.setValue("SavedTracks", updatedTracks);
        }
    }

    function onTimerReset() as Void {
        saveCurrentTrack();
        resetState();
    }

    function resetState() as Void {
        lapCounter = 0;
        markLocation = null;
        lastLocation = null;
        distanceAtMark = 0.0;
        timeAtMark = 0;
        lastLapTime = 0.0;
        totalLapDistance = 0.0;
        savedAvgLapDistance = 0.0;
        isUsingSavedTrack = false;
        matchedTrackIndex = -1;
        workoutStepLapCounter = 0;
        workoutStepLapsLeft = 0.0;
        workoutStepDurationTime = 0.0;
        workoutStepDurationDistance = 0.0;
        workoutStepStartDistance = 0.0;
        workoutStepStartTime = 0;
        isMultiStepWorkout = false;
        workoutStepInitialized = false;
    }

    function onLayout(dc as Graphics.Dc) as Void {
        layoutState = PureLapsRenderer.computeLayout(
            dc,
            getObscurityFlags(),
            getApp().getConfig()
        );
        layoutDirty = false;
    }

    function invalidateLayout() as Void {
        layoutDirty = true;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        if (layoutState == null || layoutDirty) {
            layoutState = PureLapsRenderer.computeLayout(
                dc,
                getObscurityFlags(),
                getApp().getConfig()
            );
            layoutDirty = false;
        }
        PureLapsRenderer.render(
            dc,
            getBackgroundColor(),
            getApp().getConfig(),
            lapCounter,
            workoutStepLapCounter,
            workoutStepLapsLeft,
            isMultiStepWorkout,
            layoutState as Lang.Dictionary<Lang.Symbol, Lang.Object>
        );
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