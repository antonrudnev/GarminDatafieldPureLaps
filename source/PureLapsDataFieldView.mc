import Toybox.Activity;
import Toybox.Application.Storage;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

class PureLapsDataFieldView extends WatchUi.DataField {
    hidden const BOX_PADDING as Lang.Number = 3;
    hidden const BOX_EXTRA_SIZE as Lang.Number = BOX_PADDING * 2;
    hidden const HORIZONTAL_TEXT_PADDING as Lang.Number = 4;
    hidden const SEPARATOR_GAP as Lang.Number = 6;
    hidden const MIN_PAIR_GAP as Lang.Number = 8;
    hidden const MAX_PAIR_GAP as Lang.Number = 48;
    hidden const PAIR_GAP_HEIGHT_RATIO as Lang.Float = 0.70;
    hidden const NUMBER_FONT_HEIGHT_RATIO as Lang.Float = 0.68;
    hidden const TEXT_FONT_HEIGHT_RATIO as Lang.Float = 0.80;
    hidden const LABEL_VALUE_MAX_HEIGHT_RATIO as Lang.Float = 0.75;
    hidden const LABEL_BOTTOM_PADDING as Lang.Number = 2;
    hidden const OBSCURE_VERTICAL_RATIO as Lang.Float = 0.12;
    hidden const OBSCURE_MAX_VERTICAL_MARGIN as Lang.Number = 14;
    hidden const OBSCURE_HORIZONTAL_RATIO as Lang.Float = 0.16;

    hidden var markLocation as Position.Location? = null;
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
    hidden var workoutStepLapsLeft as Lang.Number = 0;
    hidden var isMultiStepWorkout as Lang.Boolean = false;
    hidden var completedWorkoutSteps as Lang.Number = 0;
    hidden var workoutStepInitialized as Lang.Boolean = false;
    hidden var workoutStepName as Lang.String = "";
    hidden var workoutStepDurationType as Lang.Number = -1;
    hidden var workoutStepDurationValue as Lang.Float = -1.0;

    function initialize() {
        DataField.initialize();
    }

    function compute(info as Activity.Info) as Void {
        var config = getApp().getConfig();
        if (config.getDemoMode()) {
            var demoStep = (System.getTimer() / 4000) % 5;
            lapCounter = 14 + demoStep;
            workoutStepLapCounter = 3 + demoStep;
            workoutStepLapsLeft = 5 - demoStep;
            isMultiStepWorkout = true;
            return;
        }

        var currentLocation = info.currentLocation;
        var timerTime = info.timerTime;
        var elapsedDistance = info.elapsedDistance;
        var accuracy = info.currentLocationAccuracy;

        try {
            var currentStepInfo = Activity.getCurrentWorkoutStep();
            if (currentStepInfo != null) {
                var hasInterval = currentStepInfo.step
                    instanceof Activity.WorkoutIntervalStep;

                var nextStepInfo = Activity.getNextWorkoutStep();
                var hasNextStep = nextStepInfo != null
                    && nextStepInfo != currentStepInfo;
                isMultiStepWorkout = hasInterval
                    || hasNextStep
                    || completedWorkoutSteps > 0;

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
                var durationValueForIdentity = -1.0;
                if (durationValue != null) {
                    durationValueForIdentity = durationValue.toFloat();
                }
                var stepName = currentStepInfo.name == null
                    ? ""
                    : currentStepInfo.name as Lang.String;
                var stepChanged = !workoutStepInitialized
                    || workoutStepName != stepName
                    || workoutStepDurationType != durationType
                    || workoutStepDurationValue != durationValueForIdentity;
                if (stepChanged) {
                    workoutStepLapCounter = 0;
                    workoutStepLapsLeft = 0;
                    workoutStepStartTime = timerTime == null
                        ? 0
                        : timerTime as Lang.Number;
                    workoutStepStartDistance = elapsedDistance == null
                        ? 0.0
                        : elapsedDistance as Lang.Float;
                    workoutStepDurationTime = 0.0;
                    workoutStepDurationDistance = 0.0;
                    workoutStepInitialized = true;
                    workoutStepName = stepName;
                    workoutStepDurationType = durationType;
                    workoutStepDurationValue = durationValueForIdentity;
                }

                if (durationValue != null
                        && durationType == Activity.WORKOUT_STEP_DURATION_TIME) {
                    workoutStepDurationTime = durationValue.toFloat();
                    workoutStepDurationDistance = 0.0;
                } else if (durationValue != null
                        && durationType == Activity.WORKOUT_STEP_DURATION_DISTANCE) {
                    workoutStepDurationDistance = durationValue.toFloat();
                    workoutStepDurationTime = 0.0;
                } else {
                    workoutStepDurationTime = 0.0;
                    workoutStepDurationDistance = 0.0;
                }
            } else {
                isMultiStepWorkout = false;
                workoutStepInitialized = false;
                workoutStepDurationTime = 0.0;
                workoutStepDurationDistance = 0.0;
            }
        } catch (ex instanceof Lang.OperationNotAllowedException) {
            isMultiStepWorkout = isMultiStepWorkout || completedWorkoutSteps > 0;
        }

        var elapsed = elapsedDistance == null
            ? 0.0
            : elapsedDistance as Lang.Float;
        var timer = timerTime == null
            ? 0
            : timerTime as Lang.Number;

        if (elapsedDistance != null && currentLocation != null && timerTime != null
                && accuracy != null) {
            var locationAccuracy = accuracy as Lang.Number;
            if (locationAccuracy >= Position.QUALITY_POOR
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
                    workoutStepLapsLeft = 0;
                }
            }
        }

        var effectiveLapDist = 0.0;
        if (lapCounter >= 1 && totalLapDistance > 0.0) {
            effectiveLapDist = totalLapDistance / lapCounter.toFloat();
        } else if (isUsingSavedTrack && savedAvgLapDistance > 0.0) {
            effectiveLapDist = savedAvgLapDistance;
        }

        workoutStepLapsLeft = 0;
        if (timerTime != null && elapsedDistance != null
                && workoutStepDurationTime > 0.0) {
            var elapsedStepSec = (timer - workoutStepStartTime).toFloat() / 1000.0;
            var remainingStepTime = workoutStepDurationTime - elapsedStepSec;
            if (remainingStepTime < 0.0) {
                remainingStepTime = 0.0;
            }

            if (workoutStepLapCounter >= 1 && lastLapTime > 0.0) {
                workoutStepLapsLeft = Math.ceil(
                    remainingStepTime / lastLapTime
                ).toNumber();
            } else if (effectiveLapDist > 0.0) {
                var stepSpeed = 0.0;
                if (elapsedStepSec >= 5.0) {
                    stepSpeed = (elapsed - workoutStepStartDistance) / elapsedStepSec;
                } else if (info.currentSpeed != null
                        && (info.currentSpeed as Lang.Float) > 0.5) {
                    stepSpeed = info.currentSpeed as Lang.Float;
                }
                if (stepSpeed > 0.0) {
                    workoutStepLapsLeft = Math.ceil(
                        (stepSpeed * remainingStepTime) / effectiveLapDist
                    ).toNumber();
                }
            }
        } else if (timerTime != null && elapsedDistance != null
                && workoutStepDurationDistance > 0.0
                && effectiveLapDist > 0.0) {
            var remainingStepDistance = workoutStepDurationDistance
                - (elapsed - workoutStepStartDistance);
            if (remainingStepDistance < 0.0) {
                remainingStepDistance = 0.0;
            }
            workoutStepLapsLeft = Math.ceil(
                remainingStepDistance / effectiveLapDist
            ).toNumber();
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
        completedWorkoutSteps += 1;
        isMultiStepWorkout = true;
        workoutStepInitialized = false;
        workoutStepDurationTime = 0.0;
        workoutStepDurationDistance = 0.0;
        workoutStepLapCounter = 0;
        workoutStepLapsLeft = 0;
    }

    function onTimerStop() as Void {
        if (lapCounter >= 1 && markLocation != null && totalLapDistance > 0.0) {
            var avgLapDist = totalLapDistance / lapCounter.toFloat();
            var nowTs = Time.now().value();
            var deg = (markLocation as Position.Location).toDegrees();
            var storedTracks = Storage.getValue("SavedTracks");
            var tracks = [] as Lang.Array<Storage.ValueType>;
            if (storedTracks instanceof Lang.Array) {
                tracks = storedTracks as Lang.Array<Storage.ValueType>;
            }

            var updatedTrack = false;
            if (matchedTrackIndex >= 0 && matchedTrackIndex < tracks.size()) {
                var matchedTrackValue = tracks[matchedTrackIndex];
                if (matchedTrackValue instanceof Lang.Dictionary) {
                    var matchedTrack = matchedTrackValue as Lang.Dictionary;
                    matchedTrack.put("lat", deg[0]);
                    matchedTrack.put("lon", deg[1]);
                    matchedTrack.put("dist", avgLapDist);
                    matchedTrack.put("ts", nowTs);
                    updatedTrack = true;
                }
            }
            if (!updatedTrack) {
                var newTrack = {
                    "lat" => deg[0],
                    "lon" => deg[1],
                    "dist" => avgLapDist,
                    "ts" => nowTs
                } as Lang.Dictionary<Storage.KeyType, Storage.ValueType>;
                tracks.add(newTrack);
            }

            var validTracks = [] as Lang.Array<Storage.ValueType>;
            for (var i = 0; i < tracks.size(); i += 1) {
                var item = tracks[i];
                if (item instanceof Lang.Dictionary) {
                    validTracks.add(
                        item as Lang.Dictionary<Storage.KeyType, Storage.ValueType>
                    );
                }
            }
            for (var i = 0; i < validTracks.size(); i += 1) {
                for (var j = i + 1; j < validTracks.size(); j += 1) {
                    var leftTrack = validTracks[i]
                        as Lang.Dictionary<Storage.KeyType, Storage.ValueType>;
                    var rightTrack = validTracks[j]
                        as Lang.Dictionary<Storage.KeyType, Storage.ValueType>;
                    var leftTimestamp = leftTrack.get("ts");
                    var rightTimestamp = rightTrack.get("ts");
                    var leftTs = leftTimestamp instanceof Lang.Number
                        ? leftTimestamp as Lang.Number
                        : 0;
                    var rightTs = rightTimestamp instanceof Lang.Number
                        ? rightTimestamp as Lang.Number
                        : 0;
                    if (rightTs > leftTs) {
                        validTracks[i] = rightTrack;
                        validTracks[j] = leftTrack;
                    }
                }
            }
            if (validTracks.size() > 10) {
                validTracks = validTracks.slice(0, 10);
            }
            Storage.setValue("SavedTracks", validTracks);
        }

        if (getApp().getConfig().getFieldReset()) {
            resetState();
        }
    }

    function onTimerReset() as Void {
        resetState();
    }

    function resetState() as Void {
        lapCounter = 0;
        markLocation = null;
        distanceAtMark = 0.0;
        timeAtMark = 0;
        lastLapTime = 0.0;
        totalLapDistance = 0.0;
        savedAvgLapDistance = 0.0;
        isUsingSavedTrack = false;
        matchedTrackIndex = -1;
        workoutStepLapCounter = 0;
        workoutStepLapsLeft = 0;
        workoutStepDurationTime = 0.0;
        workoutStepDurationDistance = 0.0;
        workoutStepStartDistance = 0.0;
        workoutStepStartTime = 0;
        completedWorkoutSteps = 0;
        isMultiStepWorkout = false;
        workoutStepInitialized = false;
        workoutStepName = "";
        workoutStepDurationType = -1;
        workoutStepDurationValue = -1.0;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var width = dc.getWidth();
        var height = dc.getHeight();
        var backgroundColor = getBackgroundColor();
        var foregroundColor = backgroundColor == Graphics.COLOR_BLACK
            ? Graphics.COLOR_WHITE
            : Graphics.COLOR_BLACK;
        var obscurityFlags = getObscurityFlags();
        var obscuresTop = (obscurityFlags & WatchUi.DataField.OBSCURE_TOP) != 0;
        var obscuresBottom = (obscurityFlags & WatchUi.DataField.OBSCURE_BOTTOM) != 0;
        var obscuresLeft = (obscurityFlags & WatchUi.DataField.OBSCURE_LEFT) != 0;
        var obscuresRight = (obscurityFlags & WatchUi.DataField.OBSCURE_RIGHT) != 0;
        var config = getApp().getConfig();
        var isWorkoutInterval = false;
        var displayMode = config.getDisplayMode();
        if (displayMode == 1 && isMultiStepWorkout) {
            isWorkoutInterval = true;
        } else if (displayMode == 2 && isMultiStepWorkout) {
            var rotationPeriodMs = config.getRotationIntervalSec() * 1000;
            isWorkoutInterval = (System.getTimer() / rotationPeriodMs) % 2 == 1;
        }
        var frameColor = config.getFrameColor();
        var title = config.getDefaultTag();

        if (isWorkoutInterval) {
            title = config.getDoneTag() + "/" + config.getLeftTag();
        }

        var topMargin = 0;
        var bottomMargin = 0;
        if (obscuresTop) {
            topMargin = (height * OBSCURE_VERTICAL_RATIO).toNumber();
            if (topMargin > OBSCURE_MAX_VERTICAL_MARGIN) {
                topMargin = OBSCURE_MAX_VERTICAL_MARGIN;
            }
        }
        if (obscuresBottom) {
            bottomMargin = (height * OBSCURE_VERTICAL_RATIO).toNumber();
            if (bottomMargin > OBSCURE_MAX_VERTICAL_MARGIN) {
                bottomMargin = OBSCURE_MAX_VERTICAL_MARGIN;
            }
        }
        var usableHeight = height - topMargin - bottomMargin;

        var leftMargin = 2;
        var rightMargin = 2;
        if ((obscuresTop || obscuresBottom) && !obscuresLeft && !obscuresRight) {
            leftMargin = (width * OBSCURE_HORIZONTAL_RATIO).toNumber();
            rightMargin = (width * OBSCURE_HORIZONTAL_RATIO).toNumber();
        } else {
            if (obscuresLeft) {
                leftMargin = width / 8;
            }
            if (obscuresRight) {
                rightMargin = width / 8;
            }
        }
        var contentWidth = width - leftMargin - rightMargin;
        var leftInset = leftMargin;
        var contentCenterX = leftInset + contentWidth / 2;

        dc.setColor(backgroundColor, backgroundColor);
        dc.clear();
        dc.setColor(foregroundColor, backgroundColor);

        var intervalLayout = isWorkoutInterval;
        var firstValue = intervalLayout ? workoutStepLapCounter : lapCounter;
        var secondValue = workoutStepLapsLeft;
        var separatorText = intervalLayout ? config.getSeparatorTag() : "";
        var firstValueWidth = intervalLayout
            ? contentWidth
            : contentWidth - HORIZONTAL_TEXT_PADDING;
        var effectiveLabelFont = resolveLabelFont(
            dc,
            title,
            firstValue.toString(),
            secondValue.toString(),
            separatorText,
            contentWidth,
            usableHeight,
            intervalLayout
        );
        if (displayMode == 2 && isMultiStepWorkout) {
            var totalLabelFont = resolveLabelFont(
                dc,
                config.getDefaultTag(),
                lapCounter.toString(),
                "",
                "",
                contentWidth,
                usableHeight,
                false
            );
            var intervalLabelFont = resolveLabelFont(
                dc,
                config.getDoneTag() + "/" + config.getLeftTag(),
                workoutStepLapCounter.toString(),
                workoutStepLapsLeft.toString(),
                config.getSeparatorTag(),
                contentWidth,
                usableHeight,
                true
            );
            if (totalLabelFont == null || intervalLabelFont == null) {
                effectiveLabelFont = null;
            } else {
                effectiveLabelFont = getSmallerLabelFont(
                    totalLabelFont as Graphics.FontType,
                    intervalLabelFont as Graphics.FontType
                );
            }
        }

        var showLabel = effectiveLabelFont != null;
        var labelFont = Graphics.FONT_XTINY;
        var reservedLabelHeight = 0;
        if (showLabel) {
            labelFont = effectiveLabelFont as Graphics.FontType;
            reservedLabelHeight = getEffectiveFontHeight(dc, labelFont)
                + LABEL_BOTTOM_PADDING;
        }
        var valueAreaTop = topMargin + reservedLabelHeight;
        var valueAreaHeight = usableHeight - reservedLabelHeight;
        var firstFont = getDisplayValueFont(
            dc,
            firstValue.toString(),
            secondValue.toString(),
            separatorText,
            firstValueWidth,
            valueAreaHeight,
            intervalLayout,
            false
        );

        if (showLabel) {
            dc.drawText(
                contentCenterX,
                topMargin,
                labelFont,
                title,
                Graphics.TEXT_JUSTIFY_CENTER
            );
        }
        var valueCenterY = valueAreaTop + valueAreaHeight / 2;

        if (intervalLayout) {
            drawIntervalValues(
                dc,
                firstValue,
                config.getSeparatorTag(),
                secondValue,
                contentWidth,
                contentCenterX,
                valueCenterY,
                firstFont,
                frameColor
            );
        } else {
            drawLapValue(
                dc,
                firstValue,
                contentCenterX,
                valueCenterY,
                firstFont,
                false,
                frameColor
            );
        }
    }

    function resolveLabelFont(
        dc as Graphics.Dc,
        title as Lang.String,
        firstText as Lang.String,
        secondText as Lang.String,
        separatorText as Lang.String,
        contentWidth as Lang.Number,
        usableHeight as Lang.Number,
        intervalLayout as Lang.Boolean
    ) as Graphics.FontType? {
        var labelCandidates = [
            Graphics.FONT_SMALL,
            Graphics.FONT_TINY,
            Graphics.FONT_XTINY
        ];
        var firstValueWidth = intervalLayout
            ? contentWidth
            : contentWidth - HORIZONTAL_TEXT_PADDING;
        for (var i = 0; i < labelCandidates.size(); i += 1) {
            var candidateLabel = labelCandidates[i] as Graphics.FontType;
            if (dc.getTextWidthInPixels(title, candidateLabel)
                    > contentWidth - HORIZONTAL_TEXT_PADDING) {
                continue;
            }
            var labelEffectiveHeight = getEffectiveFontHeight(dc, candidateLabel);
            var reservedLabelHeight = labelEffectiveHeight + LABEL_BOTTOM_PADDING;
            var candidateValueFont = getDisplayValueFont(
                dc,
                firstText,
                secondText,
                separatorText,
                firstValueWidth,
                usableHeight - reservedLabelHeight,
                intervalLayout,
                false
            );
            if (candidateValueFont != Graphics.FONT_MEDIUM
                    && labelEffectiveHeight
                        <= (getEffectiveFontHeight(dc, candidateValueFont)
                            * LABEL_VALUE_MAX_HEIGHT_RATIO).toNumber()) {
                return candidateLabel;
            }
        }
        return null;
    }

    function getSmallerLabelFont(
        firstFont as Graphics.FontType,
        otherLabelFont as Graphics.FontType
    ) as Graphics.FontType {
        var labelCandidates = [
            Graphics.FONT_SMALL,
            Graphics.FONT_TINY,
            Graphics.FONT_XTINY
        ];
        var smallerFont = Graphics.FONT_SMALL;
        for (var i = 0; i < labelCandidates.size(); i += 1) {
            var candidateLabel = labelCandidates[i] as Graphics.FontType;
            if (candidateLabel == firstFont || candidateLabel == otherLabelFont) {
                smallerFont = candidateLabel;
            }
        }
        return smallerFont;
    }

    function getDisplayValueFont(
        dc as Graphics.Dc,
        firstText as Lang.String,
        secondText as Lang.String,
        separatorText as Lang.String,
        maxWidth as Lang.Number,
        maxHeight as Lang.Number,
        intervalLayout as Lang.Boolean,
        firstBoxed as Lang.Boolean
    ) as Graphics.FontType {
        if (intervalLayout) {
            return getIntervalValueFont(
                dc,
                firstText,
                separatorText,
                secondText,
                maxWidth,
                maxHeight
            );
        }

        return getValueFont(dc, firstText, maxWidth, maxHeight, firstBoxed);
    }

    function getValueFont(
        dc as Graphics.Dc,
        text as Lang.String,
        maxWidth as Lang.Number,
        maxHeight as Lang.Number,
        boxed as Lang.Boolean
    ) as Graphics.FontType {
        var frameSize = boxed ? BOX_EXTRA_SIZE : 0;
        var fontCandidates = [
            Graphics.FONT_NUMBER_THAI_HOT,
            Graphics.FONT_NUMBER_HOT,
            Graphics.FONT_NUMBER_MEDIUM,
            Graphics.FONT_NUMBER_MILD,
            Graphics.FONT_LARGE,
            Graphics.FONT_MEDIUM
        ];
        for (var i = 0; i < fontCandidates.size(); i += 1) {
            var candidateFont = fontCandidates[i] as Graphics.FontType;
            if (dc.getTextWidthInPixels(text, candidateFont)
                        + frameSize + HORIZONTAL_TEXT_PADDING <= maxWidth
                    && getEffectiveFontHeight(dc, candidateFont) + frameSize <= maxHeight) {
                return candidateFont;
            }
        }
        return Graphics.FONT_MEDIUM;
    }

    function getIntervalValueFont(
        dc as Graphics.Dc,
        doneText as Lang.String,
        separatorText as Lang.String,
        leftText as Lang.String,
        maxWidth as Lang.Number,
        maxHeight as Lang.Number
    ) as Graphics.FontType {
        var fontCandidates = [
            Graphics.FONT_NUMBER_THAI_HOT,
            Graphics.FONT_NUMBER_HOT,
            Graphics.FONT_NUMBER_MEDIUM,
            Graphics.FONT_NUMBER_MILD,
            Graphics.FONT_LARGE,
            Graphics.FONT_MEDIUM
        ];
        for (var i = 0; i < fontCandidates.size(); i += 1) {
            var candidateFont = fontCandidates[i] as Graphics.FontType;
            if (intervalLayoutFits(
                    dc,
                    doneText,
                    separatorText,
                    leftText,
                    candidateFont,
                    maxWidth,
                    maxHeight
                )) {
                return candidateFont;
            }
        }
        return Graphics.FONT_MEDIUM;
    }

    function intervalLayoutFits(
        dc as Graphics.Dc,
        doneText as Lang.String,
        separatorText as Lang.String,
        leftText as Lang.String,
        valueFont as Graphics.FontType,
        maxWidth as Lang.Number,
        maxHeight as Lang.Number
    ) as Lang.Boolean {
        var hasSeparator = separatorText.length() > 0;
        var frameSize = BOX_EXTRA_SIZE;
        var valueHeight = getEffectiveFontHeight(dc, valueFont) + frameSize;
        if (!hasSeparator) {
            var totalPairWidth = dc.getTextWidthInPixels(doneText, valueFont)
                + MIN_PAIR_GAP
                + dc.getTextWidthInPixels(leftText, valueFont)
                + frameSize + HORIZONTAL_TEXT_PADDING;
            return totalPairWidth <= maxWidth && valueHeight <= maxHeight;
        }

        var gap = SEPARATOR_GAP;
        var separatorWidth = 0;
        var separatorHeight = 0;
        var separatorFont = getSeparatorFont(valueFont);
        separatorWidth = dc.getTextWidthInPixels(separatorText, separatorFont);
        separatorHeight = getEffectiveFontHeight(dc, separatorFont);
        var widthBetweenValues = gap + separatorWidth + gap;
        var totalWidth = dc.getTextWidthInPixels(doneText, valueFont)
            + widthBetweenValues
            + dc.getTextWidthInPixels(leftText, valueFont)
            + frameSize
            + HORIZONTAL_TEXT_PADDING;
        return totalWidth <= maxWidth
            && valueHeight <= maxHeight
            && separatorHeight <= maxHeight;
    }

    function getEffectiveFontHeight(
        dc as Graphics.Dc,
        font as Graphics.FontType
    ) as Lang.Number {
        var fontHeight = dc.getFontHeight(font);
        if (font == Graphics.FONT_NUMBER_THAI_HOT
                || font == Graphics.FONT_NUMBER_HOT
                || font == Graphics.FONT_NUMBER_MEDIUM
                || font == Graphics.FONT_NUMBER_MILD) {
            return (fontHeight * NUMBER_FONT_HEIGHT_RATIO).toNumber();
        }
        if (font == Graphics.FONT_LARGE
                || font == Graphics.FONT_MEDIUM
                || font == Graphics.FONT_SMALL
                || font == Graphics.FONT_TINY
                || font == Graphics.FONT_XTINY) {
            return (fontHeight * TEXT_FONT_HEIGHT_RATIO).toNumber();
        }
        return fontHeight;
    }

    function getSeparatorFont(font as Graphics.FontType) as Graphics.FontType {
        if (font == Graphics.FONT_NUMBER_THAI_HOT
                || font == Graphics.FONT_NUMBER_HOT) {
            return Graphics.FONT_LARGE;
        }
        if (font == Graphics.FONT_NUMBER_MEDIUM
                || font == Graphics.FONT_LARGE) {
            return Graphics.FONT_MEDIUM;
        }
        return Graphics.FONT_SMALL;
    }

    function drawIntervalValues(
        dc as Graphics.Dc,
        doneValue as Lang.Number,
        separatorText as Lang.String,
        leftValue as Lang.Number,
        contentWidth as Lang.Number,
        centerX as Lang.Number,
        centerY as Lang.Number,
        valueFont as Graphics.FontType,
        frameColor as Graphics.ColorType
    ) as Void {
        var doneText = doneValue.toString();
        var leftText = leftValue.toString();
        var hasSeparator = separatorText.length() > 0;
        if (!hasSeparator) {
            var pairDoneWidth = dc.getTextWidthInPixels(doneText, valueFont);
            var pairFrameWidth = dc.getTextWidthInPixels(leftText, valueFont)
                + BOX_EXTRA_SIZE;
            var pairGap = ((contentWidth - pairDoneWidth - pairFrameWidth) / 3).toNumber();
            var maxPairGap = (dc.getFontHeight(valueFont)
                * PAIR_GAP_HEIGHT_RATIO).toNumber();
            if (maxPairGap > MAX_PAIR_GAP) {
                maxPairGap = MAX_PAIR_GAP;
            }
            if (pairGap > maxPairGap) {
                pairGap = maxPairGap;
            }
            if (pairGap < MIN_PAIR_GAP) {
                pairGap = MIN_PAIR_GAP;
            }
            var pairWidth = pairDoneWidth + pairGap + pairFrameWidth;
            var pairLeft = centerX - pairWidth / 2;
            var pairDoneCenterX = pairLeft + pairDoneWidth / 2;
            var pairLeftCenterX = pairLeft + pairDoneWidth + pairGap
                + pairFrameWidth / 2;

            drawLapValue(
                dc,
                doneValue,
                pairDoneCenterX,
                centerY,
                valueFont,
                false,
                frameColor
            );
            drawLapValue(
                dc,
                leftValue,
                pairLeftCenterX,
                centerY,
                valueFont,
                true,
                frameColor
            );
            return;
        }

        var doneWidth = dc.getTextWidthInPixels(doneText, valueFont);
        var separatorFont = getSeparatorFont(valueFont);
        var separatorWidth = dc.getTextWidthInPixels(separatorText, separatorFont);
        var leftWidth = dc.getTextWidthInPixels(leftText, valueFont);
        var frameWidth = leftWidth + BOX_EXTRA_SIZE;
        var gap = SEPARATOR_GAP;
        var totalWidth = doneWidth + gap + separatorWidth + gap + frameWidth;
        var groupLeft = centerX - totalWidth / 2;
        var doneCenterX = groupLeft + doneWidth / 2;
        var separatorCenterX = groupLeft + doneWidth + gap + separatorWidth / 2;
        var leftCenterX = groupLeft + doneWidth + gap + separatorWidth
            + gap + frameWidth / 2;
        var textBackgroundColor = getBackgroundColor();
        var textColor = textBackgroundColor == Graphics.COLOR_BLACK
            ? Graphics.COLOR_WHITE
            : Graphics.COLOR_BLACK;

        drawLapValue(
            dc,
            doneValue,
            doneCenterX,
            centerY,
            valueFont,
            false,
            frameColor
        );
        dc.setColor(textColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            separatorCenterX,
            centerY,
            separatorFont,
            separatorText,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
        drawLapValue(
            dc,
            leftValue,
            leftCenterX,
            centerY,
            valueFont,
            true,
            frameColor
        );
    }

    function drawLapValue(
        dc as Graphics.Dc,
        value as Lang.Number,
        centerX as Lang.Number,
        centerY as Lang.Number,
        font as Graphics.FontType,
        boxed as Lang.Boolean,
        frameColor as Graphics.ColorType
    ) as Void {
        var text = value.toString();
        var padding = boxed ? BOX_PADDING : 0;
        var boxExtraSize = boxed ? BOX_EXTRA_SIZE : 0;
        var textWidth = dc.getTextWidthInPixels(text, font);
        var textHeight = getEffectiveFontHeight(dc, font);
        var textBackgroundColor = getBackgroundColor();
        var textColor = textBackgroundColor == Graphics.COLOR_BLACK
            ? Graphics.COLOR_WHITE
            : Graphics.COLOR_BLACK;
        if (boxed) {
            dc.setColor(frameColor, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            dc.drawRectangle(
                centerX - textWidth / 2 - padding,
                centerY - textHeight / 2 - padding,
                textWidth + boxExtraSize,
                textHeight + boxExtraSize
            );
        }

        dc.setColor(textColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            centerX,
            centerY,
            font,
            text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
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